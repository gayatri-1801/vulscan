# Report Generation Service

This directory contains the logic for generating a side-by-side comparison report of the vulnerability scans.

## How it works
The `report-generator` service runs a Python script that waits for the OWASP ZAP scans to complete. It then parses the JSON outputs (`zap_vulnerable.json` and `zap_hardened.json`) from the `reports/` directory and generates a consolidated vulnerability comparison table showing the differences in risk levels between the two application instances.
