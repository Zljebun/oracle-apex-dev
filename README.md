# Oracle APEX Development Environment

Cloud development environment with Oracle XE 21c and Oracle APEX.

## Quick Start

### 1. Create Codespace

1. Click **Code** → **Codespaces** → **Create codespace on main**
2. Wait ~10-15 minutes for Oracle XE to initialize
3. Oracle database will be ready on port 1521

### 2. Add GitHub Secret (Optional)

For custom Oracle password, add secret before creating Codespace:
- Go to: `Settings` → `Secrets and variables` → `Codespaces`
- Add secret: `ORACLE_PWD` (default: `ApexDev123!`)

## Access Details

| Service | Connection |
|---------|------------|
| **Oracle DB Host** | localhost |
| **Oracle DB Port** | 1521 |
| **SID** | XE |
| **PDB** | XEPDB1 |
| **SYS Password** | ApexDev123! (or your ORACLE_PWD secret) |

## Connecting to Oracle

### From Terminal

```bash
# Interactive SQL
docker exec -it oracle-xe-21c sqlplus sys/ApexDev123!@localhost:1521/XEPDB1 as sysdba

# Run SQL file
docker exec -i oracle-xe-21c sqlplus sys/ApexDev123!@localhost:1521/XEPDB1 as sysdba < script.sql
```

### From VS Code

1. Install Oracle Developer Tools extension (pre-installed)
2. Create connection:
   - Host: localhost
   - Port: 1521
   - Service: XEPDB1
   - Username: sys
   - Password: ApexDev123!
   - Role: SYSDBA

## Installing APEX 24.1

APEX must be manually downloaded from Oracle (requires Oracle account):

### Step 1: Download APEX

1. Go to: https://www.oracle.com/tools/downloads/apex-downloads/
2. Download "Oracle APEX 24.1 - All languages"
3. Upload ZIP to `/workspaces/oracle-apex-dev/apex-install/`

### Step 2: Extract and Install

```bash
# Extract APEX
cd /workspaces/oracle-apex-dev/apex-install
unzip apex_24.1.zip

# Copy to container
docker cp apex /workspaces/oracle-apex-dev/apex-install/apex oracle-xe-21c:/opt/oracle/

# Install APEX
docker exec -it oracle-xe-21c bash -c "
cd /opt/oracle/apex
sqlplus sys/ApexDev123!@localhost:1521/XEPDB1 as sysdba <<EOF
@apexins.sql SYSAUX SYSAUX TEMP /i/
EOF
"
```

### Step 3: Configure APEX Admin

```bash
docker exec -it oracle-xe-21c sqlplus sys/ApexDev123!@localhost:1521/XEPDB1 as sysdba <<EOF
@/opt/oracle/apex/apxchpwd.sql
EOF
```

### Step 4: Install ORDS (for web access)

```bash
# Pull ORDS image
docker pull container-registry.oracle.com/database/ords:latest

# Run ORDS
docker run -d \
  --name ords-apex \
  --network apex-network \
  -p 8080:8080 \
  -e ORACLE_HOST=oracle-xe-21c \
  -e ORACLE_PORT=1521 \
  -e ORACLE_SERVICE=XEPDB1 \
  -e ORACLE_PWD=ApexDev123! \
  container-registry.oracle.com/database/ords:latest
```

Then access APEX at: http://localhost:8080/ords/apex

## Project Structure

```
oracle-apex-dev/
├── .devcontainer/
│   ├── devcontainer.json     # Codespace configuration
│   ├── setup-oracle.sh       # Oracle startup script
│   ├── docker-compose.yml    # (reference only)
│   └── scripts/              # SQL scripts
├── apex-install/             # Place APEX installation files here
├── src/
│   └── applications/         # APEX application exports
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

# Restart Oracle
docker restart oracle-xe-21c

# Stop Oracle
docker stop oracle-xe-21c

# Start Oracle
docker start oracle-xe-21c

# Oracle container shell
docker exec -it oracle-xe-21c bash
```

## Troubleshooting

### Oracle not starting

Check logs:
```bash
docker logs oracle-xe-21c
```

If memory issue, ensure Codespace has 8GB RAM (check devcontainer.json hostRequirements).

### Cannot connect to database

Wait for initialization (first run takes 5-10 minutes):
```bash
# Check if database is ready
docker exec oracle-xe-21c sqlplus -s /nolog <<< "connect sys/ApexDev123! as sysdba
select status from v\$instance;
exit"
```

### ORDS not connecting

Ensure Oracle is fully initialized before starting ORDS.
