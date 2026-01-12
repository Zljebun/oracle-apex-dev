#!/bin/bash
echo "🔄 Waiting for Oracle XE to be ready..."

MAX_ATTEMPTS=60
ATTEMPT=0

while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
  if curl -s http://ords:8080/ords/ > /dev/null 2>&1; then
    echo "✅ ORDS is ready!"
    break
  fi

  ATTEMPT=$((ATTEMPT + 1))
  echo "⏳ Attempt $ATTEMPT/$MAX_ATTEMPTS - waiting for ORDS..."
  sleep 10
done

if [ $ATTEMPT -eq $MAX_ATTEMPTS ]; then
  echo "⚠️ ORDS may not be fully ready yet. Check docker logs."
fi

echo ""
echo "========================================="
echo "🚀 Oracle APEX Development Environment"
echo "========================================="
echo ""
echo "📊 Oracle XE 21c: localhost:1521"
echo "   SID: XE"
echo "   PDB: XEPDB1"
echo "   User: SYS / SYSTEM"
echo "   Password: \$ORACLE_PWD"
echo ""
echo "🌐 APEX URL: http://localhost:8080/ords/apex"
echo "   Workspace: INTERNAL"
echo "   Username: ADMIN"
echo "   Password: (set during first login)"
echo ""
echo "🔧 SQLcl: sql sys/\$ORACLE_PWD@oracle-xe:1521/XEPDB1 as sysdba"
echo ""
echo "========================================="
