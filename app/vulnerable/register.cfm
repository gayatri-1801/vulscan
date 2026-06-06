<cfparam name="form.username" default="">
<cfparam name="form.password" default="">
<cfparam name="form.email" default="">
<cfset registerError = "">
<cfset registerSuccess = false>

<cfif cgi.request_method EQ "POST">
    <cfif len(trim(form.username)) AND len(trim(form.password)) AND len(trim(form.email))>
        <!--- Vulnerable: Direct string concatenation insert query --->
        <cfset queryStr = "INSERT INTO users (username, password, email) VALUES ('" & form.username & "', '" & form.password & "', '" & form.email & "')">
        <cftry>
            <cfquery>
                #preserveSingleQuotes(queryStr)#
            </cfquery>
            <cfset registerSuccess = true>
            <cfcatch type="database">
                <cfset registerError = "Database Error: " & cfcatch.message & "<br>Query: " & queryStr>
            </cfcatch>
            <cfcatch type="any">
                <cfset registerError = "Application Error: " & cfcatch.message>
            </cfcatch>
        </cftry>
    <cfelse>
        <cfset registerError = "Please fill in all registration fields.">
    </cfif>
</cfif>

<!DOCTYPE html>
<html>
<head>
    <title>Registration - Vulnerable Corporate Portal</title>
    <link rel="stylesheet" href="styles.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
</head>
<body>
    <div class="portal-container">
        <h2>Register Account</h2>
        <p>Create a corporate access account. (Vulnerable Portal)</p>

        <cfif len(registerError)>
            <div class="alert alert-danger"><cfoutput>#registerError#</cfoutput></div>
        </cfif>

        <cfif registerSuccess>
            <div class="alert alert-success">
                Registration successful! You can now log in.
            </div>
            <a href="login.cfm" class="btn btn-success">Go to Login</a>
        <cfelse>
            <form action="register.cfm" method="POST">
                <div class="form-group">
                    <label>Username:</label>
                    <input type="text" name="username" class="input-field" value="<cfoutput>#encodeForHTMLAttribute(form.username)#</cfoutput>" required>
                </div>
                <div class="form-group">
                    <label>Email Address:</label>
                    <input type="email" name="email" class="input-field" value="<cfoutput>#encodeForHTMLAttribute(form.email)#</cfoutput>" required>
                </div>
                <div class="form-group">
                    <label>Password:</label>
                    <input type="password" name="password" class="input-field" required>
                </div>
                <input type="submit" value="Register Account" class="btn btn-primary">
            </form>
            <div class="link-row">
                Already have an account? <a href="login.cfm">Log In</a>
            </div>
        </cfif>
    </div>
</body>
</html>
