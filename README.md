# Snowflake_CICD_DEMO
# Snowflake CI/CD Demo
 
Automated database change management for **Snowflake** using **GitHub Actions** and **[schemachange](https://github.com/Snowflake-Labs/schemachange)**.
 
Every push to `main` that touches `dbscripts/` triggers a pipeline that applies new, versioned SQL migration scripts to Snowflake — in order, exactly once — and records each deployment in a change history table.
 
---
 
## How It Works
 
```mermaid
flowchart LR
    A[Developer commits<br/>V*.sql to dbscripts/] --> B[Push to main]
    B --> C[GitHub Actions<br/>workflow triggered]
    C --> D[Install schemachange<br/>Python 3.13]
    D --> E[schemachange compares scripts<br/>with CHANGE_HISTORY]
    E --> F[Apply only new<br/>versions to Snowflake]
    F --> G[Log each script in<br/>SCHEMACHANGE.CHANGE_HISTORY]
```
 
1. Migration scripts are kept in `dbscripts/` and follow the schemachange naming convention: `V<version>__<description>.sql`.
2. The workflow `.github/workflows/snowflake_cicd.yml` runs on:
   - a push to `main` that changes files under `dbscripts/**`
   - a manual run (`workflow_dispatch`) from the **Actions** tab
3. schemachange connects to Snowflake using credentials stored in **GitHub Secrets** (never in code).
4. It reads `<DATABASE>.SCHEMACHANGE.CHANGE_HISTORY` (created automatically on the first run via `--create-change-history-table`), applies only the scripts whose version is higher than the last one deployed, and logs each new script.
 
---
 
## Repository Structure
 
```
.
├── .github/
│   └── workflows/
│       └── snowflake_cicd.yml      # CI/CD pipeline
├── dbscripts/
│   ├── V1.1.1__Common.sql          # Creates schemas COMMON and RAW, table RAW.EMPLOYEE
│   └── V1.1.2__Insert_Data.sql     # Loads sample rows into RAW.EMPLOYEE
└── README.md
```
 
### Migrations
 
| Version | Script | What it does |
|---|---|---|
| 1.1.1 | `V1.1.1__Common.sql` | Creates the `COMMON` and `RAW` schemas and the `RAW.EMPLOYEE` table (`emp_id`, `name`, `title`, `phone_number`, `email_address`, `address`) |
| 1.1.2 | `V1.1.2__Insert_Data.sql` | Inserts sample employee records into `RAW.EMPLOYEE` |
 
---
 
## Setup
 
### 1. Snowflake prerequisites
 
Create (or choose) the objects the pipeline will deploy into:
 
```sql
CREATE DATABASE IF NOT EXISTS DEMO_DB;
CREATE WAREHOUSE IF NOT EXISTS DEMO_WH WAREHOUSE_SIZE = XSMALL AUTO_SUSPEND = 60;
-- A role with privileges to create schemas/tables in DEMO_DB and use DEMO_WH,
-- granted to the user that GitHub Actions will log in as.
```
 
### 2. GitHub Secrets
 
In **Settings → Secrets and variables → Actions → Secrets**, add:
 
| Secret | Description | Example |
|---|---|---|
| `SF_ACCOUNT` | Snowflake account identifier | `myorg-myaccount` |
| `SF_USERNAME` | User the pipeline logs in as | `CICD_USER` |
| `SF_PASSWORD` | Password for that user | — |
| `SF_ROLE` | Role used for deployment | `SYSADMIN` |
| `SF_WAREHOUSE` | Warehouse that runs the scripts | `DEMO_WH` |
| `SF_DATABASE` | Target database | `DEMO_DB` |
 
### 3. Run the pipeline
 
- **Automatically:** push a change under `dbscripts/` to `main`.
- **Manually:** **Actions → snowflakeCICD_demo → Run workflow**.
 
---
 
## Adding a New Change
 
1. Create a new script in `dbscripts/` with a higher version number, e.g.:
   ```
   dbscripts/V1.1.3__Add_Department_Table.sql
   ```
2. Commit and push to `main`.
3. The pipeline deploys only `V1.1.3`; earlier versions are skipped because they are already recorded in `CHANGE_HISTORY`.
 
> **Note:** Versioned scripts run only once. To change an object, add a new version rather than editing a script that has already been deployed.
 
### Check the deployment history
 
```sql
SELECT version, script, status, installed_on
FROM DEMO_DB.SCHEMACHANGE.CHANGE_HISTORY
ORDER BY installed_on DESC;
```
 
---
 
## Tech Stack
 
- **Snowflake** — target data warehouse
- **schemachange** — Snowflake-Labs tool for database change management
- **GitHub Actions** — CI/CD runner
- **Python 3.13**
 
---
 
## Possible Improvements
 
- Use **key-pair authentication** instead of a password for the CI/CD service user
- Pin the `schemachange` version for reproducible builds
- Add separate **dev → prod** environments with GitHub Environments and approval gates
- Use repeatable (`R__`) scripts for views and always (`A__`) scripts for grants
 
