<!--- Route based on login status --->
<cfif structKeyExists(session, "loggedIn") and session.loggedIn eq true>
    <cflocation url="dashboard.cfm" addtoken="false">
<cfelse>
    <cflocation url="login.cfm" addtoken="false">
</cfif>
