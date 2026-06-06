import os
import requests
from flask import Flask, render_template, jsonify, request

app = Flask(__name__)

# Base URLs for the services inside the Docker network
VULN_DIRECT = "http://coldbox-vulnerable:8888"
HARD_DIRECT = "http://coldbox-hardened:8888"
VULN_WAF = "http://waf-proxy:80"
HARD_WAF = "http://waf-proxy:81"

# Base paths (try Docker volume first, fall back to relative path for host development)
APP_PATH = "/app" if os.path.exists("/app") else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "app"))


def get_service_status():
    services = {
        "vulnerable_direct": {"name": "Vulnerable App (Direct)", "url": VULN_DIRECT, "port": 8888},
        "hardened_direct": {"name": "Hardened App (Direct)", "url": HARD_DIRECT, "port": 8888},
        "vulnerable_waf": {"name": "Vulnerable App (Via WAF)", "url": VULN_WAF, "port": 80},
        "hardened_waf": {"name": "Hardened App (Via WAF)", "url": HARD_WAF, "port": 81}
    }
    
    status_results = {}
    for key, info in services.items():
        try:
            # We fetch index.cfm to test connectivity
            r = requests.get(f"{info['url']}/index.cfm", timeout=2)
            status_results[key] = {
                "status": "online",
                "code": r.status_code,
                "label": "Online",
                "badge": "success"
            }
        except Exception as e:
            status_results[key] = {
                "status": "offline",
                "code": None,
                "label": "Offline",
                "badge": "danger"
            }
    return status_results

def read_code_file(relative_path):
    full_path = os.path.join(APP_PATH, relative_path)
    if not os.path.exists(full_path):
        return f"File not found: {relative_path}"
    try:
        with open(full_path, "r", encoding="utf-8") as f:
            return f.read()
    except Exception as e:
        return f"Error reading file: {str(e)}"

@app.route("/")
def index():
    status = get_service_status()
    
    # Read files for side-by-side display
    vuln_login = read_code_file("vulnerable/login.cfm")
    hard_login = read_code_file("hardened/login.cfm")
    vuln_search = read_code_file("vulnerable/search.cfm")
    hard_search = read_code_file("hardened/search.cfm")
    vuln_app_cfc = read_code_file("vulnerable/Application.cfc")
    hard_app_cfc = read_code_file("hardened/Application.cfc")
    
    return render_template(
        "dashboard.html",
        status=status,
        code={
            "vuln_login": vuln_login,
            "hard_login": hard_login,
            "vuln_search": vuln_search,
            "hard_search": hard_search,
            "vuln_app_cfc": vuln_app_cfc,
            "hard_app_cfc": hard_app_cfc
        }
    )

@app.route("/api/status")
def api_status():
    return jsonify(get_service_status())

@app.route("/api/test/sqli", methods=["POST"])
def test_sqli():
    payload = request.json.get("payload", "admin' OR '1'='1")
    
    results = {}
    endpoints = {
        "vulnerable_direct": f"{VULN_DIRECT}/login.cfm?format=json",
        "hardened_direct": f"{HARD_DIRECT}/login.cfm?format=json",
        "vulnerable_waf": f"{VULN_WAF}/login.cfm?format=json",
        "hardened_waf": f"{HARD_WAF}/login.cfm?format=json"
    }

    for key, url in endpoints.items():
        try:
            # Send standard application form POST
            r = requests.post(url, data={"username": payload, "password": "any"}, timeout=3)
            
            # ModSecurity WAF returns 403 Forbidden for dynamic SQL injections
            if r.status_code == 403:
                results[key] = {
                    "status_code": 403,
                    "result": "Blocked (WAF Level)",
                    "badge": "success",
                    "success": False,
                    "response": "HTTP 403 Forbidden - ModSecurity blocked the request."
                }
            elif r.status_code == 200:
                try:
                    res_json = r.json()
                    if res_json.get("success") == True:
                        results[key] = {
                            "status_code": 200,
                            "result": "Vulnerable (Bypassed)",
                            "badge": "danger",
                            "success": True,
                            "response": f"Logged in as: {res_json.get('username')}"
                        }
                    else:
                        results[key] = {
                            "status_code": 200,
                            "result": "Mitigated (App Level)",
                            "badge": "success",
                            "success": False,
                            "response": f"Login Failed (Safe Validation). Error: {res_json.get('error')}"
                        }
                except Exception:
                    # Raw response check fallback
                    if "Welcome, admin" in r.text or "success" in r.text.lower():
                        results[key] = {
                            "status_code": 200,
                            "result": "Vulnerable (Bypassed)",
                            "badge": "danger",
                            "success": True,
                            "response": "Bypassed Authentication (Found signature in HTML response)"
                        }
                    else:
                        results[key] = {
                            "status_code": 200,
                            "result": "Mitigated / Failed",
                            "badge": "success",
                            "success": False,
                            "response": "Authentication Failed."
                        }
            else:
                results[key] = {
                    "status_code": r.status_code,
                    "result": "Error / Offline",
                    "badge": "secondary",
                    "success": False,
                    "response": f"HTTP {r.status_code} returned."
                }
        except Exception as e:
            results[key] = {
                "status_code": None,
                "result": "Offline / Network Error",
                "badge": "secondary",
                "success": False,
                "response": str(e)
            }
            
    return jsonify(results)

@app.route("/api/test/xss", methods=["POST"])
def test_xss():
    payload = request.json.get("payload", "<script>alert(1)</script>")
    
    results = {}
    endpoints = {
        "vulnerable_direct": f"{VULN_DIRECT}/search.cfm",
        "hardened_direct": f"{HARD_DIRECT}/search.cfm",
        "vulnerable_waf": f"{VULN_WAF}/search.cfm",
        "hardened_waf": f"{HARD_WAF}/search.cfm"
    }

    for key, url in endpoints.items():
        try:
            # Send search text via GET
            r = requests.get(url, params={"q": payload}, timeout=3)
            
            if r.status_code == 403:
                results[key] = {
                    "status_code": 403,
                    "result": "Blocked (WAF Level)",
                    "badge": "success",
                    "response": "HTTP 403 Forbidden - ModSecurity blocked the request."
                }
            elif r.status_code == 200:
                # Check for reflection
                body = r.text
                encoded_payload = "&lt;script&gt;alert(1)&lt;/script&gt;"
                
                # Check if payload returned verbatim
                if payload in body:
                    results[key] = {
                        "status_code": 200,
                        "result": "Vulnerable (Reflected Raw)",
                        "badge": "danger",
                        "response": f"VULNERABLE: The raw payload '{payload}' was found unescaped in the document body."
                    }
                elif "encodeForHTML" in body or "&lt;" in body or "escaped" in body or payload not in body:
                    results[key] = {
                        "status_code": 200,
                        "result": "Mitigated (Escaped / Safe)",
                        "badge": "success",
                        "response": "SAFE: The script payload was either escaped/encoded or stripped safely."
                    }
                else:
                    results[key] = {
                        "status_code": 200,
                        "result": "Uncertain Response",
                        "badge": "warning",
                        "response": "Payload text not found in response, unable to confidently assess."
                    }
            else:
                results[key] = {
                    "status_code": r.status_code,
                    "result": "Error / Offline",
                    "badge": "secondary",
                    "response": f"HTTP {r.status_code} returned."
                }
        except Exception as e:
            results[key] = {
                "status_code": None,
                "result": "Offline / Network Error",
                "badge": "secondary",
                "response": str(e)
            }
            
    return jsonify(results)

@app.route("/api/test/cookies", methods=["POST"])
def test_cookies():
    results = {}
    endpoints = {
        "vulnerable_direct": f"{VULN_DIRECT}/index.cfm",
        "hardened_direct": f"{HARD_DIRECT}/index.cfm"
    }

    for key, url in endpoints.items():
        try:
            r = requests.get(url, timeout=3)
            cookies = r.headers.get("Set-Cookie", "")
            
            # Check for standard Lucee cookies (cfid, cftoken)
            # or default session cookies
            has_cookie = "cfid" in cookies.lower() or "cftoken" in cookies.lower() or "jsessionid" in cookies.lower()
            
            httponly = "httponly" in cookies.lower()
            samesite_strict = "samesite=strict" in cookies.lower()
            samesite_lax = "samesite=lax" in cookies.lower()
            secure = "secure" in cookies.lower()

            results[key] = {
                "set_cookie_header": cookies if cookies else "None (No Set-Cookie header returned)",
                "has_cookie": has_cookie,
                "httponly": httponly,
                "samesite_strict": samesite_strict,
                "samesite_lax": samesite_lax,
                "secure": secure,
                "result": "Mitigated (Secure Flags)" if (httponly and (samesite_strict or samesite_lax)) else "Vulnerable (Flags Missing)",
                "badge": "success" if (httponly and (samesite_strict or samesite_lax)) else "danger"
            }
        except Exception as e:
            results[key] = {
                "set_cookie_header": "Error connecting to container.",
                "has_cookie": False,
                "httponly": False,
                "samesite_strict": False,
                "samesite_lax": False,
                "secure": False,
                "result": "Offline",
                "badge": "secondary"
            }
    return jsonify(results)

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
