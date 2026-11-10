#!/bin/bash
# Creates the read-only user "analyst" for the analysis in GitHub Codespaces
# and restricts remote logins. Executed automatically on the first start of the
# PostgreSQL container (after 01_create_tables.sql).
set -e

# Read-only user: may read all tables, but cannot change anything
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<EOSQL
CREATE ROLE analyst WITH LOGIN PASSWORD '${ANALYST_PASSWORD}';
GRANT CONNECT ON DATABASE ${POSTGRES_DB} TO analyst;
GRANT USAGE ON SCHEMA public TO analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO analyst;
ALTER DEFAULT PRIVILEGES FOR ROLE ${POSTGRES_USER} IN SCHEMA public GRANT SELECT ON TABLES TO analyst;
EOSQL

# Who may log in from where:
# - the admin user only from inside the server (Docker networks, localhost)
# - the read-only user "analyst" from anywhere (Codespaces), always with password
cat > "$PGDATA/pg_hba.conf" <<EOF
# TYPE  DATABASE        USER              ADDRESS          METHOD
local   all             all                                trust
host    all             all               127.0.0.1/32     scram-sha-256
host    all             all               ::1/128          scram-sha-256
host    all             ${POSTGRES_USER}  10.0.0.0/8       scram-sha-256
host    all             ${POSTGRES_USER}  172.16.0.0/12    scram-sha-256
host    all             ${POSTGRES_USER}  192.168.0.0/16   scram-sha-256
host    ${POSTGRES_DB}  analyst           0.0.0.0/0        scram-sha-256
EOF
