# Web Application Firewall (WAF) Configuration

This directory contains the configurations for the reverse proxy and WAF used in the lab environment.

The WAF service uses the OWASP ModSecurity Core Rule Set (CRS) running on Nginx.

## Structure
- `nginx.conf`: Nginx reverse proxy routing configuration that directs traffic from port `80` to the vulnerable app and port `81` to the hardened app.
- `modsec/main.conf`: ModSecurity configuration that includes the OWASP CRS rules.
