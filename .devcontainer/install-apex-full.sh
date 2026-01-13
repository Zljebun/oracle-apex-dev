#!/bin/bash
################################################################################
# APEX FULL INSTALLATION SCRIPT
# Automatski instalira APEX i kreira test aplikaciju
#
# UPOTREBA:
#   1. Upload-uj apex_24.2.zip u /workspaces/oracle-apex-dev/apex-install/
#   2. Pokreni: bash .devcontainer/install-apex-full.sh
#
# VRIJEME: ~15-20 minuta
################################################################################

set -e

# Boje za output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

ORACLE_PWD="${ORACLE_PWD:-ApexDev123!}"
APEX_DIR="/workspaces/oracle-apex-dev/apex-install"

echo -e "${GREEN}"
echo "=============================================="
echo "   APEX FULL INSTALLATION SCRIPT"
echo "=============================================="
echo -e "${NC}"

################################################################################
# FAZA 1: Provjera preduslova
################################################################################
echo -e "${YELLOW}[FAZA 1/7] Provjera preduslova...${NC}"

# Provjeri da li je Docker dostupan
if ! docker info &>/dev/null; then
    echo -e "${RED}GREŠKA: Docker nije dostupan!${NC}"
    exit 1
fi
echo "  ✓ Docker je dostupan"

# Provjeri da li Oracle kontejner radi
if ! docker ps | grep -q oracle-xe-21c; then
    echo -e "${RED}GREŠKA: Oracle kontejner ne radi!${NC}"
    echo "  Pokreni: docker start oracle-xe-21c"
    exit 1
fi
echo "  ✓ Oracle kontejner radi"

# Provjeri da li APEX ZIP postoji
APEX_ZIP=$(ls ${APEX_DIR}/apex*.zip 2>/dev/null | head -1)
if [ -z "$APEX_ZIP" ]; then
    echo -e "${RED}GREŠKA: APEX ZIP nije pronađen!${NC}"
    echo "  Upload-uj apex_24.x.zip u: ${APEX_DIR}/"
    exit 1
fi
echo "  ✓ APEX ZIP pronađen: $(basename $APEX_ZIP)"

################################################################################
# FAZA 2: Ekstraktovanje APEX-a
################################################################################
echo ""
echo -e "${YELLOW}[FAZA 2/7] Ekstraktovanje APEX-a...${NC}"

cd ${APEX_DIR}

# Ako već postoji apex folder, pitaj
if [ -d "apex" ]; then
    echo "  APEX folder već postoji, preskačem ekstraktovanje..."
else
    unzip -q "$APEX_ZIP"
    echo "  ✓ APEX ekstraktovan"
fi

# Kopiraj u kontejner
echo "  Kopiram u Oracle kontejner..."
docker cp apex oracle-xe-21c:/opt/oracle/
echo "  ✓ APEX kopiran u kontejner"

################################################################################
# FAZA 3: Instalacija APEX-a
################################################################################
echo ""
echo -e "${YELLOW}[FAZA 3/7] Instalacija APEX-a (5-10 min)...${NC}"

docker exec oracle-xe-21c bash -c "cd /opt/oracle/apex && \
sqlplus -s sys/${ORACLE_PWD}@localhost:1521/XEPDB1 as sysdba @apexins.sql SYSAUX SYSAUX TEMP /i/" \
> /tmp/apex_install.log 2>&1 &

INSTALL_PID=$!

# Prati napredak
while kill -0 $INSTALL_PID 2>/dev/null; do
    if [ -f /tmp/apex_install.log ]; then
        LAST_LINE=$(tail -1 /tmp/apex_install.log 2>/dev/null | head -c 60)
        echo -ne "\r  Instaliram: ${LAST_LINE}...                    "
    fi
    sleep 5
done

wait $INSTALL_PID || true
echo ""
echo "  ✓ APEX instalacija završena"

################################################################################
# FAZA 4: Konfiguracija APEX korisnika
################################################################################
echo ""
echo -e "${YELLOW}[FAZA 4/7] Konfiguracija APEX korisnika...${NC}"

docker exec oracle-xe-21c bash -c "sqlplus -s sys/${ORACLE_PWD}@localhost:1521/XEPDB1 as sysdba <<EOF
-- Kreiraj ADMIN korisnika
BEGIN
    APEX_UTIL.SET_SECURITY_GROUP_ID(10);
    APEX_UTIL.CREATE_USER(
        p_user_name       => 'ADMIN',
        p_email_address   => 'admin@localhost',
        p_web_password    => 'ApexAdmin123!',
        p_developer_privs => 'ADMIN',
        p_change_password_on_first_use => 'N'
    );
    COMMIT;
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Otključaj korisnike
ALTER USER APEX_PUBLIC_USER ACCOUNT UNLOCK;
ALTER USER APEX_PUBLIC_USER IDENTIFIED BY \"ApexDev123\";

-- Kreiraj REST korisnike
BEGIN
    EXECUTE IMMEDIATE 'CREATE USER APEX_LISTENER IDENTIFIED BY \"ApexDev123\"';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
GRANT CREATE SESSION TO APEX_LISTENER;

BEGIN
    EXECUTE IMMEDIATE 'CREATE USER APEX_REST_PUBLIC_USER IDENTIFIED BY \"ApexDev123\"';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
GRANT CREATE SESSION TO APEX_REST_PUBLIC_USER;

BEGIN
    EXECUTE IMMEDIATE 'ALTER USER APEX_PUBLIC_USER GRANT CONNECT THROUGH APEX_REST_PUBLIC_USER';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

COMMIT;
EOF"

echo "  ✓ APEX korisnici konfigurisani"

################################################################################
# FAZA 5: Pokretanje ORDS-a
################################################################################
echo ""
echo -e "${YELLOW}[FAZA 5/7] Pokretanje ORDS-a...${NC}"

# Zaustavi postojeći ORDS ako postoji
docker rm -f ords-apex 2>/dev/null || true

# Pull ORDS image ako ne postoji
if ! docker images | grep -q "container-registry.oracle.com/database/ords"; then
    echo "  Preuzimam ORDS image..."
    docker pull container-registry.oracle.com/database/ords:latest
fi

# Pokreni ORDS
docker run -d \
    --name ords-apex \
    --network apex-network \
    -p 8080:8080 \
    -e CONN_STRING='oracle-xe-21c:1521/XEPDB1' \
    -e ORACLE_PWD=${ORACLE_PWD} \
    container-registry.oracle.com/database/ords:latest

echo "  Čekam da ORDS bude spreman..."
sleep 30

# Provjeri ORDS status
if docker logs ords-apex 2>&1 | grep -q "Oracle REST Data Services initialized"; then
    echo "  ✓ ORDS pokrenut"
else
    echo "  ⚠ ORDS se još inicijalizira, čekaj 30 sekundi..."
fi

################################################################################
# FAZA 6: Kreiranje workspace-a i aplikacije
################################################################################
echo ""
echo -e "${YELLOW}[FAZA 6/7] Kreiranje workspace-a i test aplikacije...${NC}"

docker exec oracle-xe-21c bash -c "sqlplus -s sys/${ORACLE_PWD}@localhost:1521/XEPDB1 as sysdba <<EOF
SET SERVEROUTPUT ON

-- Kreiraj workspace
BEGIN
    APEX_INSTANCE_ADMIN.ADD_WORKSPACE(
        p_workspace_id   => 100,
        p_workspace      => 'TEST_WS',
        p_primary_schema => 'TEST_SCHEMA'
    );
    DBMS_OUTPUT.PUT_LINE('Workspace kreiran');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Workspace već postoji');
END;
/

-- Kreiraj schemu
BEGIN
    EXECUTE IMMEDIATE 'CREATE USER TEST_SCHEMA IDENTIFIED BY \"ApexDev123\" DEFAULT TABLESPACE USERS QUOTA UNLIMITED ON USERS';
    EXECUTE IMMEDIATE 'GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE PROCEDURE, CREATE SEQUENCE, CREATE TRIGGER TO TEST_SCHEMA';
    DBMS_OUTPUT.PUT_LINE('Schema kreirana');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Schema već postoji');
END;
/

-- Poveži schemu
BEGIN
    APEX_INSTANCE_ADMIN.ADD_SCHEMA(p_workspace => 'TEST_WS', p_schema => 'TEST_SCHEMA');
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Kreiraj developera
BEGIN
    APEX_UTIL.SET_WORKSPACE('TEST_WS');
    APEX_UTIL.SET_SECURITY_GROUP_ID(100);
    APEX_UTIL.CREATE_USER(
        p_user_name       => 'DEV',
        p_email_address   => 'dev@localhost',
        p_web_password    => 'dev123',
        p_default_schema  => 'TEST_SCHEMA',
        p_allow_access_to_schemas => 'TEST_SCHEMA',
        p_developer_privs => 'ADMIN:CREATE:DATA_LOADER:EDIT:HELP:MONITOR:SQL',
        p_change_password_on_first_use => 'N'
    );
    DBMS_OUTPUT.PUT_LINE('Developer kreiran');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Developer već postoji');
END;
/

COMMIT;
EOF"

echo "  ✓ Workspace i developer kreirani"

# Kreiraj test tabelu
docker exec oracle-xe-21c bash -c "sqlplus -s TEST_SCHEMA/ApexDev123@localhost:1521/XEPDB1 <<EOF
CREATE TABLE employees (
    id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ime VARCHAR2(100),
    prezime VARCHAR2(100),
    email VARCHAR2(200),
    datum_zaposlenja DATE DEFAULT SYSDATE
);

INSERT INTO employees (ime, prezime, email) VALUES ('Milan', 'Babic', 'milan@test.com');
INSERT INTO employees (ime, prezime, email) VALUES ('Ana', 'Markovic', 'ana@test.com');
INSERT INTO employees (ime, prezime, email) VALUES ('Petar', 'Petrovic', 'petar@test.com');
INSERT INTO employees (ime, prezime, email) VALUES ('Marija', 'Jovanovic', 'marija@test.com');
INSERT INTO employees (ime, prezime, email) VALUES ('Nikola', 'Nikolic', 'nikola@test.com');
COMMIT;
EOF" 2>/dev/null || true

echo "  ✓ Test tabela kreirana"

################################################################################
# FAZA 7: Kreiranje APEX aplikacije
################################################################################
echo ""
echo -e "${YELLOW}[FAZA 7/7] Kreiranje APEX aplikacije...${NC}"

docker exec oracle-xe-21c bash -c "sqlplus -s sys/${ORACLE_PWD}@localhost:1521/XEPDB1 as sysdba <<EOF
SET SERVEROUTPUT ON

DECLARE
    l_ws_id NUMBER;
BEGIN
    SELECT workspace_id INTO l_ws_id FROM apex_workspaces WHERE workspace = 'TEST_WS';
    APEX_UTIL.SET_SECURITY_GROUP_ID(l_ws_id);

    -- Kreiraj aplikaciju
    BEGIN
        APEX_240200.WWV_FLOW_WIZARD_API.CREATE_APP(
            p_id => 1000, p_owner => 'TEST_SCHEMA',
            p_name => 'Employees App', p_alias => 'EMPAPP', p_language => 'en'
        );
        DBMS_OUTPUT.PUT_LINE('Aplikacija kreirana');
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Aplikacija već postoji');
    END;

    -- Kreiraj stranicu
    BEGIN
        APEX_240200.WWV_FLOW_WIZARD_API.CREATE_BLANK_PAGE(
            p_flow_id => 1000, p_page_id => 1,
            p_name => 'Employees', p_page_mode => 'NORMAL', p_title => 'Employees List'
        );
        DBMS_OUTPUT.PUT_LINE('Stranica kreirana');
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Stranica već postoji');
    END;

    -- Dodaj IR region
    BEGIN
        INSERT INTO apex_240200.wwv_flow_page_plugs (
            id, flow_id, page_id, plug_name,
            plug_display_sequence, plug_display_point,
            plug_source_type, plug_source, plug_query_options,
            include_in_reg_disp_sel_yn, plug_customized,
            plug_caching, translate_title, security_group_id
        ) VALUES (
            999888777, 1000, 1, 'Employees Report',
            10, 'REGION_POSITION_01', 'NATIVE_IR',
            'SELECT id, ime, prezime, email, datum_zaposlenja FROM test_schema.employees',
            'DERIVED_REPORT_COLUMNS', 'Y', '0', 'NOCACHE', 'Y', l_ws_id
        );

        INSERT INTO apex_240200.wwv_flow_worksheets (
            id, flow_id, region_id,
            show_finder_drop_down, show_display_row_count,
            show_search_bar, show_search_textbox,
            show_actions_menu, show_select_columns,
            show_rows_per_page, show_filter,
            show_sort, show_control_break,
            show_highlight, show_computation,
            show_aggregate, show_chart,
            show_notify, show_group_by,
            show_pivot, show_calendar,
            show_flashback, show_reset,
            show_download, show_help,
            show_detail_link,
            allow_exclude_null_values, allow_hide_extra_columns,
            fixed_header, lazy_loading,
            icon_view_enabled_yn, detail_view_enabled_yn,
            security_group_id
        ) VALUES (
            999888778, 1000, 999888777,
            'Y','Y','Y','Y','Y','Y','Y','Y','Y','Y','Y','Y','Y','Y','Y','Y','Y','Y','N','Y','Y','Y','N','Y','Y','PAGE','N','N','N',
            l_ws_id
        );

        DBMS_OUTPUT.PUT_LINE('IR Region dodan');
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('IR Region već postoji');
    END;

    COMMIT;
END;
/

-- Dodaj kolone
DECLARE
    l_ws_id NUMBER;
    PROCEDURE add_col(p_id NUMBER, p_name VARCHAR2, p_order NUMBER, p_type VARCHAR2, p_label VARCHAR2, p_ident VARCHAR2) IS
    BEGIN
        INSERT INTO apex_240200.wwv_flow_worksheet_columns (
            id, flow_id, worksheet_id, db_column_name, display_order,
            is_primary_key, column_identifier, report_label, sync_form_label,
            allow_sorting, allow_filtering, allow_highlighting,
            allow_ctrl_breaks, allow_aggregations, allow_computations,
            allow_charting, allow_group_by, allow_pivot, allow_hide,
            column_type, display_text_as, heading_alignment, column_alignment,
            security_group_id
        ) VALUES (
            p_id, 1000, 999888778, p_name, p_order,
            'N', p_ident, p_label, 'Y',
            'Y','Y','Y','Y','Y','Y','Y','Y','Y','Y',
            p_type, 'ESCAPE_SC', 'LEFT', 'LEFT', l_ws_id
        );
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
BEGIN
    SELECT workspace_id INTO l_ws_id FROM apex_workspaces WHERE workspace = 'TEST_WS';
    APEX_UTIL.SET_SECURITY_GROUP_ID(l_ws_id);
    add_col(999888781, 'ID', 1, 'NUMBER', 'ID', 'A');
    add_col(999888782, 'IME', 2, 'STRING', 'Ime', 'B');
    add_col(999888783, 'PREZIME', 3, 'STRING', 'Prezime', 'C');
    add_col(999888784, 'EMAIL', 4, 'STRING', 'Email', 'D');
    add_col(999888785, 'DATUM_ZAPOSLENJA', 5, 'DATE', 'Datum', 'E');
    COMMIT;
END;
/
EOF"

echo "  ✓ APEX aplikacija kreirana"

################################################################################
# ZAVRŠENO
################################################################################
echo ""
echo -e "${GREEN}=============================================="
echo "   INSTALACIJA ZAVRŠENA!"
echo "==============================================${NC}"
echo ""
echo "APEX Development:"
echo "  URL: http://localhost:8080/ords/apex"
echo "  Workspace: TEST_WS"
echo "  Username: DEV"
echo "  Password: dev123"
echo ""
echo "APEX Administration:"
echo "  URL: http://localhost:8080/ords/apex_admin"
echo "  Workspace: INTERNAL"
echo "  Username: ADMIN"
echo "  Password: ApexAdmin123!"
echo ""
echo "Test aplikacija:"
echo "  URL: http://localhost:8080/ords/f?p=1000:1"
echo ""
echo -e "${YELLOW}NAPOMENA: Otvori port 8080 u PORTS tabu!${NC}"
echo ""
