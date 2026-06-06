# Containerized ColdBox Security Lab

A Docker-Orchestrated Environment for Vulnerability Testing, Hardening, and Evidence Collection.

## Overview
This project is a multi-container Docker lab built using `docker-compose` that provisions a complete security testing ecosystem for a ColdBox application. It demonstrates the differences between a vulnerable application and a hardened one, providing automated vulnerability scanning and reporting.

## Components
- **Vulnerable ColdBox Application**: The intentional target with deliberate vulnerabilities (SQLi, XSS, etc.). Runs on port `8080`.
- **Hardened ColdBox Application**: The fixed version of the application running side-by-side. Runs on port `8081`.
- **ModSecurity WAF**: Acts as a reverse proxy in front of both ColdBox instances applying the OWASP Core Rule Set.
- **OWASP ZAP**: An automated DAST scanner that scans both instances.
- **SonarQube**: A SAST code analysis server running at `http://localhost:9000`.
- **Reporting Service**: Aggregates the ZAP scan results into a comparative vulnerability report.

## Prerequisites
- [Docker](https://docs.docker.com/get-docker/)
- [Docker Compose](https://docs.docker.com/compose/install/)

## How to Run

1. Clone or navigate to this directory.
2. Build and start all services using Docker Compose:

   ```bash
   docker-compose up --build
   ```

3. **Wait for Scans to Complete**: The ZAP scanner will run automatically against both the vulnerable and hardened containers.
4. **View Reports**: Once the `report-generator` container finishes, check the `reports/` directory for the comparison outputs (HTML, JSON, and aggregated summary).

## Directory Structure
- `app/`: Contains the source code for both the `vulnerable` and `hardened` ColdBox applications.
- `waf/`: Configuration for the Nginx and ModSecurity WAF reverse proxy.
- `reporting/`: Python scripts to aggregate scan results into a comparison report.
- `reports/`: Automatically generated directory where ZAP scan results and comparison reports are saved.
