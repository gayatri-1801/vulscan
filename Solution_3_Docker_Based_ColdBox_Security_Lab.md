# Solution 3 — Docker-Based ColdBox Security Lab Environment

> **Project Context:** Cyber Security Minor Project — Pentesting on ColdBox
> **Solution Type:** Infrastructure / Controlled Lab / Full Lifecycle Security Testing
> **Approach:** Build a fully containerized, multi-service Docker environment that simultaneously hosts a vulnerable ColdBox target, runs automated scans, and enforces hardening — all orchestrated through a single `docker-compose` setup.

---

## 1. Title

**Containerized ColdBox Security Lab: A Docker-Orchestrated Environment for Vulnerability Testing, Hardening, and Evidence Collection**

---

## 2. Core Concept

This solution builds a **multi-container Docker lab** using `docker-compose` that provisions the entire security testing ecosystem in one command. The lab contains:

- A **vulnerable ColdBox application container** (the intentional target)
- A **hardened ColdBox application container** (the fixed version, running side by side)
- An **OWASP ZAP container** (automated DAST scanner)
- A **SonarQube container** (SAST code analysis server)
- A **ModSecurity WAF container** (sits in front of both ColdBox instances as a reverse proxy)
- A **reporting container** (aggregates scan results into a single HTML/PDF report)

All containers communicate over an isolated internal Docker network. The entire lab starts, runs all scans, and produces a final vulnerability report with a single command:

```bash
docker-compose up --build
```

This approach demonstrates not just security knowledge, but also modern DevSecOps infrastructure skills — a combination that is increasingly expected in real-world security engineering roles.

---

## 3. How It Works

The solution is organized into four layers, each corresponding to a Docker service.

---

### Layer 1 — Target Application Containers

Two ColdBox application instances are deployed from a custom `Dockerfile`:

**Vulnerable instance** — runs on port `8080`, deliberately insecure:
- SQL queries use raw string concatenation
- User input is reflected without output encoding
- Session IDs are not rotated after login

**Hardened instance** — runs on port `8081`, fully patched:
- Parameterized queries via `<cfqueryparam>`
- Output encoding via `encodeForHTML()`
- Session rotation via `sessionRotate()` on login
- Cookie flags: `HTTPOnly`, `Secure`, `SameSite=Strict`

```dockerfile
# Dockerfile — ColdBox Target (Vulnerable)
FROM lucee/lucee:5.3-SNAPSHOT

COPY ./app/vulnerable/ /var/www/
EXPOSE 8080

CMD ["catalina.sh", "run"]
```

```dockerfile
# Dockerfile — ColdBox Target (Hardened)
FROM lucee/lucee:5.3-SNAPSHOT

COPY ./app/hardened/ /var/www/
EXPOSE 8081

CMD ["catalina.sh", "run"]
```

---

### Layer 2 — WAF Reverse Proxy Container (ModSecurity + Nginx)

A **ModSecurity + Nginx** container acts as the reverse proxy in front of both ColdBox instances. It applies the **OWASP Core Rule Set (CRS)** to both targets, but the results differ:

- Against the **vulnerable** app: WAF blocks many payloads, but some bypass it (demonstrating that WAF alone is not sufficient without application-level fixes).
- Against the **hardened** app: WAF adds a redundant layer of defense over already-sanitized code.

```nginx
# nginx.conf — Routes traffic through ModSecurity WAF
server {
    listen 80;
    server_name vulnerable.lab;

    modsecurity on;
    modsecurity_rules_file /etc/nginx/modsec/main.conf;

    location / {
        proxy_pass http://coldbox-vulnerable:8080;
    }
}

server {
    listen 81;
    server_name hardened.lab;

    modsecurity on;
    modsecurity_rules_file /etc/nginx/modsec/main.conf;

    location / {
        proxy_pass http://coldbox-hardened:8081;
    }
}
```

---

### Layer 3 — Scanning Service Containers

#### ZAP Scanner Container

The ZAP container is configured to run in **daemon mode** and scan both the vulnerable and hardened targets sequentially:

```bash
# ZAP scans vulnerable target
zap-full-scan.py -t http://coldbox-vulnerable:8080 \
  -r /reports/zap_vulnerable.html \
  -J /reports/zap_vulnerable.json

# ZAP scans hardened target
zap-full-scan.py -t http://coldbox-hardened:8081 \
  -r /reports/zap_hardened.html \
  -J /reports/zap_hardened.json
```

The comparison between the two ZAP reports is the most powerful evidence the project produces: identical scans, dramatically different results.

#### SonarQube Container

SonarQube runs as a persistent service accessible at `http://localhost:9000`. A `sonar-scanner` sidecar container automatically analyzes both the vulnerable and hardened source directories on startup.

```yaml
sonarqube:
  image: sonarqube:community
  ports:
    - "9000:9000"
  volumes:
    - sonar_data:/opt/sonarqube/data

sonar-scanner:
  image: sonarsource/sonar-scanner-cli
  depends_on:
    - sonarqube
  volumes:
    - ./app:/app
  command: >
    sonar-scanner
      -Dsonar.projectKey=coldbox-vulnerable
      -Dsonar.sources=/app/vulnerable
      -Dsonar.host.url=http://sonarqube:9000
```

---

### Layer 4 — Report Aggregation Container

A lightweight Python container waits for all scans to finish (via Docker health checks), then reads both ZAP JSON reports and generates a **side-by-side comparison report** in HTML and PDF.

```python
# report_generator.py
import json, datetime
from pathlib import Path

def load_zap(path):
    with open(path) as f:
        return json.load(f)

vuln_data  = load_zap("/reports/zap_vulnerable.json")
harden_data = load_zap("/reports/zap_hardened.json")

def count_by_risk(data, risk):
    return sum(1 for a in data.get("alerts", [])
               if a["riskdesc"].startswith(risk))

print("=== VULNERABILITY COMPARISON REPORT ===")
print(f"Generated: {datetime.datetime.now()}")
print()
print(f"{'Risk Level':<15} {'Vulnerable App':>20} {'Hardened App':>20}")
print("-" * 58)
for risk in ["High", "Medium", "Low", "Informational"]:
    v = count_by_risk(vuln_data, risk)
    h = count_by_risk(harden_data, risk)
    print(f"{risk:<15} {v:>20} {h:>20}")

print()
print("[*] Full reports saved to /reports/")
```

**Sample output:**

```
=== VULNERABILITY COMPARISON REPORT ===
Generated: 2025-06-01 14:32:01

Risk Level          Vulnerable App         Hardened App
----------------------------------------------------------
High                            4                      0
Medium                          6                      1
Low                             9                      4
Informational                  12                     11
```

This table alone is a powerful academic deliverable — it quantifies the improvement achieved by the hardening phase.

---

### Full `docker-compose.yml`

```yaml
version: "3.9"

services:

  coldbox-vulnerable:
    build:
      context: .
      dockerfile: Dockerfile.vulnerable
    container_name: coldbox-vulnerable
    networks:
      - lab-net
    expose:
      - "8080"

  coldbox-hardened:
    build:
      context: .
      dockerfile: Dockerfile.hardened
    container_name: coldbox-hardened
    networks:
      - lab-net
    expose:
      - "8081"

  waf-proxy:
    image: owasp/modsecurity-crs:nginx
    container_name: waf-proxy
    ports:
      - "80:80"
      - "81:81"
    volumes:
      - ./waf/nginx.conf:/etc/nginx/nginx.conf:ro
      - ./waf/modsec/main.conf:/etc/nginx/modsec/main.conf:ro
    depends_on:
      - coldbox-vulnerable
      - coldbox-hardened
    networks:
      - lab-net

  zap-scanner:
    image: owasp/zap2docker-stable
    container_name: zap-scanner
    volumes:
      - ./reports:/reports
    depends_on:
      - coldbox-vulnerable
      - coldbox-hardened
    entrypoint: >
      sh -c "
        zap-full-scan.py -t http://coldbox-vulnerable:8080 -r /reports/zap_vulnerable.html -J /reports/zap_vulnerable.json &&
        zap-full-scan.py -t http://coldbox-hardened:8081   -r /reports/zap_hardened.html   -J /reports/zap_hardened.json
      "
    networks:
      - lab-net

  sonarqube:
    image: sonarqube:community
    container_name: sonarqube
    ports:
      - "9000:9000"
    volumes:
      - sonar_data:/opt/sonarqube/data
    networks:
      - lab-net

  report-generator:
    build:
      context: ./reporting
    container_name: report-generator
    volumes:
      - ./reports:/reports
    depends_on:
      - zap-scanner
    networks:
      - lab-net

networks:
  lab-net:
    driver: bridge

volumes:
  sonar_data:
```

---

## 4. Tools and Technology

| Tool / Technology | Role in the Lab | Container Image | Cost |
|---|---|---|---|
| Docker + Docker Compose | Orchestration and environment isolation | — | Free |
| Lucee Server (CFML) | ColdBox runtime engine | `lucee/lucee` | Free |
| OWASP ZAP | DAST — automated active scanner | `owasp/zap2docker-stable` | Free |
| ModSecurity + OWASP CRS | WAF reverse proxy | `owasp/modsecurity-crs:nginx` | Free |
| SonarQube Community | SAST — source code analysis | `sonarqube:community` | Free |
| Python 3 | Report aggregation and comparison | `python:3.11-slim` | Free |
| ColdBox Framework | Web application under test | Installed via CommandBox | Free |

**Total infrastructure cost: $0.** Everything runs locally from Docker Hub public images.

---

## 5. Advantages

- **One-command reproducibility.** `docker-compose up --build` brings up the entire lab — no manual tool installation, no path conflicts, no version mismatches. Any evaluator can reproduce the results on any machine with Docker installed.
- **Side-by-side comparison is built in.** Running ZAP against both the vulnerable and hardened containers simultaneously produces a natural before/after evidence trail without any extra effort.
- **Demonstrates DevSecOps literacy.** Containerized security pipelines are industry standard. Presenting this project shows awareness of real-world CI/CD security integration, which sets it apart from traditional report-only submissions.
- **Isolated and ethical.** All testing occurs within the private Docker network (`lab-net`). No external systems are touched. Legal and ethical compliance is structural, not procedural.
- **Evidence is self-documenting.** ZAP HTML reports, SonarQube dashboards, WAF block logs, and the Python comparison table are all automatically generated artifacts — no manual documentation effort needed after setup.
- **Scales to additional vulnerability classes.** Adding new vulnerable endpoints or new scan tools is as simple as adding a new service to `docker-compose.yml`.
- **Addresses all three original project weaknesses simultaneously:** methodology vagueness, absence of tooling specifics, and absence of real evidence.

---

## 6. Limitations

- **Docker must be installed on the demo machine.** If the evaluation environment does not have Docker, the lab cannot run. A pre-recorded demo video is a necessary backup.
- **Initial image pull time.** First run requires downloading several container images (ZAP, SonarQube, Lucee) totalling several gigabytes. Subsequent runs use cached images.
- **SonarQube startup delay.** SonarQube takes 2–3 minutes to fully initialize before accepting scanner connections. The pipeline must include a `wait-for-it` or health-check delay.
- **Resource consumption.** Running five simultaneous containers (ZAP, SonarQube, two ColdBox instances, WAF) may be demanding on machines with less than 8 GB RAM.
- **CFML-specific SAST coverage.** SonarQube Community has limited native CFML rule support. Custom quality profiles or plugin extensions may be needed for comprehensive static analysis.
- **ZAP active scan duration.** Full active scans can take 15–30 minutes per target depending on application size and network speed within Docker.

---

## 7. Why It Is Suitable for This Project

The original "Pentesting on ColdBox" document suffers from three compounding academic weaknesses:

1. **No tool specificity** — "automated tools were used" with no names given.
2. **No real evidence** — findings are asserted without scan output, logs, or screenshots.
3. **No working implementation** — recommendations like "use parameterized queries" are stated but never demonstrated.

Solution 3 resolves all three weaknesses simultaneously and does so at the infrastructure level — meaning the evidence is generated, not written. The Docker lab produces ZAP HTML reports, SonarQube dashboards, WAF block logs, and a quantitative comparison table automatically. These are exactly the deliverables a real-world penetration testing engagement or a DevSecOps pipeline would produce.

For a minor academic project, this solution is particularly strong because it demonstrates competence across multiple domains: application security (SQLi, XSS, session fixation), tooling (ZAP, SonarQube, ModSecurity), and infrastructure (Docker, Docker Compose, networking). No other single-solution approach covers this breadth at the same practical depth.

---

## 8. Project Structure

```
coldbox-docker-lab/
│
├── app/
│   ├── vulnerable/                  # Insecure ColdBox application source
│   │   ├── Application.cfc          # No cookie security flags
│   │   ├── login.cfm                # SQL injection entry point
│   │   └── search.cfm               # XSS entry point
│   │
│   └── hardened/                    # Patched ColdBox application source
│       ├── Application.cfc          # HTTPOnly, Secure, SameSite=Strict
│       ├── login.cfm                # cfqueryparam + sessionRotate()
│       └── search.cfm               # encodeForHTML() applied
│
├── waf/
│   ├── nginx.conf                   # Reverse proxy routing config
│   └── modsec/
│       └── main.conf                # OWASP CRS rule inclusion
│
├── reporting/
│   ├── Dockerfile                   # Python reporting container
│   └── report_generator.py          # ZAP JSON → comparison table
│
├── reports/                         # Auto-populated by ZAP scanner
│   ├── zap_vulnerable.html
│   ├── zap_vulnerable.json
│   ├── zap_hardened.html
│   └── zap_hardened.json
│
├── Dockerfile.vulnerable            # Lucee + vulnerable app
├── Dockerfile.hardened              # Lucee + hardened app
├── docker-compose.yml               # Full lab orchestration
└── README.md                        # Setup, usage, and architecture notes
```

---

## 9. Expected Evidence Artifacts

| Artifact | Generated By | Content |
|---|---|---|
| `zap_vulnerable.html` | OWASP ZAP | Full DAST report: High/Medium/Low findings with URLs and payloads |
| `zap_hardened.html` | OWASP ZAP | Same scan against hardened app — dramatically fewer findings |
| SonarQube Dashboard | SonarQube | Code-level findings with file paths, line numbers, and severity |
| WAF Block Log | ModSecurity | IP, timestamp, matched rule, and blocked request per attack attempt |
| Comparison Table | Python reporter | Side-by-side finding count by risk level (vulnerable vs hardened) |

---

## 10. Sample Vulnerability Comparison Table (Expected Output)

| ID | Vulnerability | Vulnerable App | Hardened App | Risk | CVSS |
|---|---|---|---|---|---|
| F-01 | SQL Injection | Confirmed (exploitable) | Blocked | High | 8.8 |
| F-02 | Reflected XSS | Confirmed (exploitable) | Blocked | High | 7.4 |
| F-03 | Session Fixation | Confirmed | Mitigated | Medium | 6.3 |
| F-04 | Missing HTTPOnly Flag | Present | Resolved | Medium | 5.4 |
| F-05 | Missing Secure Flag | Present | Resolved | Medium | 4.3 |
| F-06 | WAF Bypass (SQLi) | Partial bypass | N/A (app-level fix) | High | 8.1 |

The WAF bypass row (F-06) is an important pedagogical point: it demonstrates why a WAF alone is not a complete defense, reinforcing the necessity of application-level fixes done in the hardened version.

---

## 11. Summary

| Attribute | Details |
|---|---|
| Solution type | Infrastructure / Full-Lifecycle Lab |
| Core technology | Docker + Docker Compose |
| Outcome | Fully automated, reproducible security testing lab |
| Evidence produced | ZAP HTML reports (×2), WAF logs, SonarQube dashboard, comparison table |
| Vulnerabilities addressed | SQL injection, XSS, Session fixation, Cookie misconfiguration |
| Approach coverage | Prevention + Detection + Infrastructure (all three in one) |
| Difficulty level | Moderate to High |
| Best suited for | Students wanting maximum technical breadth and a live, demonstrable deliverable |
| Unique advantage | One-command deployment; side-by-side evidence comparison; DevSecOps literacy signal |

---

## 12. Recommendation

**Solution 3 is the strongest overall submission for a final year or minor project presentation**, for the following reasons:

- It subsumes the strengths of both Solution 1 (working hardened implementation) and Solution 2 (automated scanning with real evidence), without requiring the student to choose between them.
- The Docker infrastructure demonstrates a skill — containerized DevSecOps — that is directly valued in industry hiring, separate from and in addition to the security content itself.
- The one-command reproducibility makes live demonstration during evaluation trivial, and the automatically generated reports eliminate the risk of arriving at a presentation with no concrete evidence.
- The side-by-side ZAP report comparison is a uniquely persuasive artifact: it is not a description of security improvement, it is measured, machine-generated proof of it.

**If time or resources are constrained**, Solution 1 (hardening framework) is the recommended fallback — it requires less tooling overhead while still producing a demonstrable, code-level deliverable. Solution 2 (DAST + SAST pipeline) is the best choice if the submission specifically requires evidence of vulnerability discovery rather than remediation.

---

*Prepared as part of Cyber Security Minor Project — Pentesting on ColdBox*
