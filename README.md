# Oracle APEX Development Environment

Cloud development environment with Oracle XE 21c and Oracle APEX.

## Quick Start

### 1. Prerequisites

Before creating Codespace, add these secrets to GitHub:
- Go to: `Settings` → `Secrets and variables` → `Codespaces`
- Add secret: `ORACLE_PWD` (your Oracle password, e.g., `ApexDev123!`)

### 2. Create Codespace

1. Click **Code** → **Codespaces** → **Create codespace on main**
2. Wait ~10-15 minutes for Oracle XE to start
3. Access APEX at: `http://localhost:8080/ords/apex`

## Access Details

| Service | URL/Connection |
|---------|----------------|
| **APEX** | http://localhost:8080/ords/apex |
| **Oracle DB** | localhost:1521 |
| **SID** | XE |
| **PDB** | XEPDB1 |
| **SYS Password** | $ORACLE_PWD |

## First Login to APEX

1. Open http://localhost:8080/ords/apex
2. Workspace: `INTERNAL`
3. Username: `ADMIN`
4. Password: `Welcome_1` (change on first login)

## Connecting with SQL

```bash
# From workspace terminal
sqlplus sys/$ORACLE_PWD@oracle-xe:1521/XEPDB1 as sysdba
```

## Upgrading APEX to 24.1

APEX 24.1 must be manually downloaded from Oracle (requires Oracle account):

1. Download from: https://www.oracle.com/tools/downloads/apex-downloads/
2. Upload to `.devcontainer/apex-install/`
3. Run upgrade:
   ```sql
   @apexins.sql SYSAUX SYSAUX TEMP /i/
   ```

## Project Structure

```
oracle-apex-dev/
├── .devcontainer/
│   ├── devcontainer.json
│   ├── docker-compose.yml
│   ├── wait-for-oracle.sh
│   ├── apex-install/      # Place APEX installation files here
│   └── scripts/           # SQL scripts (run on startup)
├── src/
│   └── applications/      # APEX application exports
└── README.md
```

## Claude Code

Claude Code CLI is pre-installed. Just run:
```bash
claude
```

## Useful Commands

```bash
# Check Oracle status
docker logs oracle-xe-21c

# Check ORDS status
docker logs ords-apex

# Connect to Oracle
sqlplus sys/$ORACLE_PWD@oracle-xe:1521/XEPDB1 as sysdba

# Export APEX application
apex export -applicationid 100 -workspaceid DEV_WORKSPACE
```
