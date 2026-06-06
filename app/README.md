# Application Source Code

This directory contains the source code for the target applications used in the Docker lab.

## Structure
- `vulnerable/`: Deliberately insecure ColdBox application. It includes vulnerabilities such as SQL Injection, Reflected XSS, Session Fixation, and missing security flags on cookies.
- `hardened/`: Fully patched version of the ColdBox application. It uses parameterized queries, proper output encoding, secure session management, and HTTPOnly/Secure/SameSite cookie flags.
