#!/bin/bash
set -e

echo "=========================================="
echo "Oracle APEX Development Environment Setup"
echo "=========================================="

# Wait for Docker to be ready
echo "⏳ Waiting for Docker to be ready..."
for i in {1..30}; do
    if docker info &>/dev/null; then
        echo "✅ Docker is ready!"
        break
    fi
    echo "   Waiting for Docker... ($i/30)"
    sleep 2
done

if ! docker info &>/dev/null; then
    echo "❌ Docker not available after 60 seconds. Exiting."
    exit 1
fi

# Set default password if not provided
ORACLE_PWD="${ORACLE_PWD:-ApexDev123!}"

# Check if Oracle Container Registry login is needed
echo ""
echo "=========================================="
echo "Oracle Container Registry Authentication"
echo "=========================================="
echo ""
echo "Oracle XE images require authentication."
echo "If not already logged in, run:"
echo ""
echo "  docker login container-registry.oracle.com"
echo ""
echo "Use your Oracle account credentials."
echo "Create free account at: https://profile.oracle.com/myprofile/account/create-account.jspx"
echo ""

# Try to pull images (will fail if not authenticated)
echo "=========================================="
echo "Pulling Oracle XE 21c image..."
echo "=========================================="

if ! docker pull container-registry.oracle.com/database/express:21.3.0-xe; then
    echo ""
    echo "⚠️  Failed to pull Oracle XE image."
    echo ""
    echo "Please authenticate first:"
    echo "  1. Run: docker login container-registry.oracle.com"
    echo "  2. Then run: bash .devcontainer/setup-oracle.sh"
    echo ""
    echo "Using alternative: gvenzl/oracle-xe (community image)"
    echo ""

    # Use community Oracle XE image instead (no auth required)
    docker pull gvenzl/oracle-xe:21-slim
    ORACLE_IMAGE="gvenzl/oracle-xe:21-slim"
else
    ORACLE_IMAGE="container-registry.oracle.com/database/express:21.3.0-xe"
fi

# Create Docker network
echo ""
echo "Creating Docker network..."
docker network create apex-network 2>/dev/null || true

# Start Oracle XE container
echo ""
echo "=========================================="
echo "Starting Oracle XE 21c..."
echo "=========================================="

# Check if container already exists
if docker ps -a --format '{{.Names}}' | grep -q '^oracle-xe-21c$'; then
    echo "Removing existing container..."
    docker rm -f oracle-xe-21c
fi

if [ "$ORACLE_IMAGE" = "gvenzl/oracle-xe:21-slim" ]; then
    docker run -d \
        --name oracle-xe-21c \
        --network apex-network \
        -p 1521:1521 \
        -e ORACLE_PASSWORD="$ORACLE_PWD" \
        --shm-size=2g \
        gvenzl/oracle-xe:21-slim
else
    docker run -d \
        --name oracle-xe-21c \
        --network apex-network \
        -p 1521:1521 \
        -p 5500:5500 \
        -e ORACLE_PWD="$ORACLE_PWD" \
        -e ORACLE_CHARACTERSET=AL32UTF8 \
        --shm-size=2g \
        container-registry.oracle.com/database/express:21.3.0-xe
fi

echo "✅ Oracle XE container started"
echo ""
echo "⏳ Waiting for Oracle database to be ready..."
echo "   This may take 5-10 minutes on first startup..."

# Wait for Oracle to be ready
for i in {1..60}; do
    if docker exec oracle-xe-21c sqlplus -s /nolog <<< "connect sys/$ORACLE_PWD as sysdba
exit" &>/dev/null 2>&1; then
        echo ""
        echo "✅ Oracle database is ready!"
        break
    fi
    echo "   Initializing Oracle... ($i/60) - please wait"
    sleep 10
done

# Install Claude Code CLI
echo ""
echo "=========================================="
echo "Installing Claude Code CLI..."
echo "=========================================="
npm install -g @anthropic-ai/claude-code || echo "Claude Code install skipped"

# Final status
echo ""
echo "=========================================="
echo "✅ SETUP COMPLETE"
echo "=========================================="
echo ""
echo "Oracle XE 21c:"
echo "  - Host: localhost"
echo "  - Port: 1521"
echo "  - SID: XE"
echo "  - PDB: XEPDB1"
echo "  - Password: $ORACLE_PWD"
echo ""
echo "Connect with sqlplus:"
echo "  docker exec -it oracle-xe-21c sqlplus sys/$ORACLE_PWD@localhost:1521/XEPDB1 as sysdba"
echo ""
echo "NOTE: APEX installation requires separate steps."
echo "See README.md for APEX 24.1 installation instructions."
echo ""
echo "To run Claude Code:"
echo "  claude"
echo ""
