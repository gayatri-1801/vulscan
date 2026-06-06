<!--- Check if authenticated, otherwise redirect --->
<cfif not structKeyExists(session, "loggedIn") or session.loggedIn neq true>
    <cflocation url="login.cfm" addtoken="false">
</cfif>

<cfparam name="url.q" default="">

<!--- Support automated JSON responses for scripting --->
<cfif structKeyExists(url, "format") and url.format EQ "json">
    <cfcontent type="application/json">
    <cfoutput>{"query": "#encodeForHTML(url.q)#", "results": []}</cfoutput>
    <cfabort>
</cfif>

<!DOCTYPE html>
<html>
<head>
    <title>Search Results - Hardened Corporate Portal</title>
    <link rel="stylesheet" href="styles.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
</head>
<body>
    <div class="dashboard-container">
        <div style="display: flex; justify-content: space-between; align-items: center; border-bottom: 1px solid #e2e8f0; padding-bottom: 16px; margin-bottom: 24px;">
            <h2>Corporate Document Search</h2>
            <span class="badge badge-success" style="background-color: #dcfce7; color: #15803d; padding: 4px 8px; border-radius: 4px; font-size: 0.75rem; font-weight: 600;">HARDENED APP</span>
        </div>

        <form action="search.cfm" method="GET" style="display: flex; gap: 8px; margin-bottom: 24px;">
            <!-- Hardened: Safe output encoding on input value attribute -->
            <input type="text" name="q" class="input-field" value="<cfoutput>#encodeForHTMLAttribute(url.q)#</cfoutput>" placeholder="Search query..." style="flex: 1;">
            <input type="submit" value="Search" class="btn btn-primary" style="width: auto;">
        </form>

        <div style="background-color: #f8fafc; border: 1px solid #e2e8f0; border-radius: 6px; padding: 20px; border-left: 4px solid #16a34a;">
            <!-- Hardened: Escape user input string to prevent scripts from executing -->
            <h3>Search Results for: <cfoutput>#encodeForHTML(url.q)#</cfoutput></h3>
            <p style="margin-bottom: 0;">0 records matched your query. All query parameters have been sanitized safely.</p>
        </div>

        <div style="margin-top: 24px; display: flex; justify-content: space-between; align-items: center;">
            <a href="dashboard.cfm" style="color: #2563eb; text-decoration: none; font-size: 0.9rem; font-weight: 500;">&larr; Return to Dashboard</a>
            <p style="font-size: 0.8em; margin: 0; color: #888;">Corporate Index Engine v1.0 (Hardened)</p>
        </div>
    </div>
</body>
</html>
