<cfparam name="form.username" default="">
<cfparam name="form.password" default="">
<cfset loginError = "">
<cfset loginSuccess = false>

<cfif cgi.request_method EQ "POST">
    <cftry>
        <!--- Hardened: Use parameterized queries to isolate SQL command structure from user input data --->
        <cfquery name="qLogin">
            SELECT * FROM users 
            WHERE username = <cfqueryparam value="#form.username#" cfsqltype="cf_sql_varchar">
              AND password = <cfqueryparam value="#form.password#" cfsqltype="cf_sql_varchar">
        </cfquery>
        
        <cfif qLogin.recordCount GT 0>
            <!--- Hardened: Rotate session identifier upon authentication to prevent session fixation --->
            <cfset sessionRotate()>
            <cfset session.loggedIn = true>
            <cfset session.username = qLogin.username>
            <cfset loginSuccess = true>
        <cfelse>
            <cfset loginError = "Invalid username or password.">
        </cfif>
        
        <cfcatch type="any">
            <!--- Hardened: Prevent information disclosure by rendering a generic error --->
            <cfset loginError = "An authentication error occurred. Please try again.">
        </cfcatch>
    </cftry>
</cfif>

<!--- Support automated JSON responses for scripting --->
<cfif structKeyExists(url, "format") and url.format EQ "json">
    <cfcontent type="application/json">
    <cfif loginSuccess>
        <cfoutput>{"success": true, "username": "#session.username#"}</cfoutput>
    <cfelse>
        <cfoutput>{"success": false, "error": "#loginError#"}</cfoutput>
    </cfif>
    <cfabort>
</cfif>

<!--- Redirect to dashboard on successful HTML login --->
<cfif loginSuccess>
    <cflocation url="dashboard.cfm" addtoken="false">
</cfif>

<!DOCTYPE html>
<html>
<head>
    <title>Login - Hardened Corporate Portal</title>
    <link rel="stylesheet" href="styles.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
</head>
<body>
    <div class="portal-container">
        <h2>Corporate Login</h2>
        <p>Sign in to access secure corporate documentation. (Hardened Portal)</p>

        <cfif len(loginError)>
            <!-- Hardened: Safe output encoding on login errors -->
            <div class="alert alert-danger"><cfoutput>#encodeForHTML(loginError)#</cfoutput></div>
        </cfif>

        <div class="token-title">Pre-Authentication Session Token</div>
        <div class="token-box">
            <cfoutput>#encodeForHTML(session.sessionid)#</cfoutput>
        </div>

        <form action="login.cfm" method="POST">
            <div class="form-group">
                <label>Username:</label>
                <input type="text" name="username" class="input-field" value="<cfoutput>#encodeForHTMLAttribute(form.username)#</cfoutput>" required>
            </div>
            <div class="form-group">
                <label>Password:</label>
                <input type="password" name="password" class="input-field" required>
            </div>
            <input type="submit" value="Sign In" class="btn btn-primary">
        </form>

        <div class="link-row">
            Don't have an account? <a href="register.cfm">Register Here</a>
        </div>
    </div>
</body>
</html>
