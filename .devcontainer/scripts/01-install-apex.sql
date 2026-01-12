-- APEX Installation/Upgrade Script
-- This script will be executed automatically on first startup

-- Check current APEX version
DECLARE
    v_version VARCHAR2(20);
BEGIN
    SELECT version_no INTO v_version FROM apex_release;
    DBMS_OUTPUT.PUT_LINE('Current APEX version: ' || v_version);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('APEX not installed');
END;
/

-- Note: For APEX 24.1 upgrade, download from Oracle and run:
-- @apexins.sql SYSAUX SYSAUX TEMP /i/

-- Create development workspace
BEGIN
    APEX_INSTANCE_ADMIN.ADD_WORKSPACE(
        p_workspace_id   => NULL,
        p_workspace      => 'DEV_WORKSPACE',
        p_primary_schema => 'DEV_SCHEMA'
    );
    DBMS_OUTPUT.PUT_LINE('Workspace DEV_WORKSPACE created');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Workspace may already exist: ' || SQLERRM);
END;
/

EXIT;
