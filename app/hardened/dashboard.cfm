<!--- Check if authenticated, otherwise redirect --->
<cfif not structKeyExists(session, "loggedIn") or session.loggedIn neq true>
    <cflocation url="login.cfm" addtoken="false">
</cfif>

<!--- Handle logout action --->
<cfif structKeyExists(url, "action") and url.action eq "logout">
    <cfset structClear(session)>
    <cflocation url="login.cfm" addtoken="false">
</cfif>

<!DOCTYPE html>
<html>
<head>
    <title>Dashboard - Hardened Corporate Portal</title>
    <link rel="stylesheet" href="styles.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
</head>
<body>
    <div class="dashboard-container">
        <div style="display: flex; justify-content: space-between; align-items: center; border-bottom: 1px solid #e2e8f0; padding-bottom: 16px; margin-bottom: 24px;">
            <h2>Corporate Portal Dashboard</h2>
            <span class="badge badge-success" style="background-color: #dcfce7; color: #15803d; padding: 4px 8px; border-radius: 4px; font-size: 0.75rem; font-weight: 600;">HARDENED APP</span>
        </div>
        
        <!-- Hardened: HTML escape session variables before outputting -->
        <p>Welcome back, <strong><cfoutput>#encodeForHTML(session.username)#</cfoutput></strong>! You have successfully authenticated to the corporate workspace.</p>
        
        <div class="profile-grid">
            <div class="profile-card">
                <h4>Username</h4>
                <p><cfoutput>#encodeForHTML(session.username)#</cfoutput></p>
            </div>
            <div class="profile-card">
                <h4>System Account Level</h4>
                <p>Standard Administrator</p>
            </div>
        </div>

        <div class="token-title">Post-Authentication Session Token</div>
        <p style="font-size: 0.8em; margin-bottom: 6px; color: #666;">In this hardened configuration, this ID differs from the Pre-Auth ID due to active rotation.</p>
        <div class="token-box">
            <cfoutput>#encodeForHTML(session.sessionid)#</cfoutput>
        </div>

        <div style="border-top: 1px solid #e2e8f0; padding-top: 24px; margin-top: 24px;">
            <h3>Corporate Document Search</h3>
            <p>Query files, audits, and internal databases. (XSS Verification Point)</p>
            <form action="search.cfm" method="GET" style="display: flex; gap: 8px;">
                <input type="text" name="q" class="input-field" placeholder="Enter keywords to search..." style="flex: 1;">
                <input type="submit" value="Search Files" class="btn btn-primary" style="width: auto;">
            </form>
        </div>

        <div class="logout-row">
            <a href="dashboard.cfm?action=logout" class="btn logout-btn">Log Out Securely</a>
        </div>
    </div>
</body>
</html>
