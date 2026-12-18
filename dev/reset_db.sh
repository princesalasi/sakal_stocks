#!/usr/bin/env bash
# Creates (or recreates) a local Postgres test database from setup.sql.
# Needs PostgreSQL 14+ with pgcrypto. Default socket /tmp/pg, port 5433 (override with PGHOST/PGPORT).
set -e
cd "$(dirname "$0")/.."
H=${PGHOST:-/tmp/pg}; P=${PGPORT:-5433}; DB=${PGDATABASE:-sakal_test}
PSQL="psql -h $H -p $P -U postgres -q"
# Supabase has these roles; a plain Postgres needs them for setup.sql's grants
$PSQL -c "do \$\$ begin create role anon nologin; exception when duplicate_object then null; end \$\$" \
      -c "do \$\$ begin create role authenticated nologin; exception when duplicate_object then null; end \$\$"
$PSQL -c "drop database if exists $DB" -c "create database $DB"
$PSQL -d $DB -v ON_ERROR_STOP=1 -f setup.sql >/dev/null 2>&1
# Test admin with a fresh random PIN each time (no PIN is kept in the repo)
PIN=$(od -An -N4 -tu4 /dev/urandom | tr -d ' ' | awk '{printf "%06d", $1 % 1000000}')
$PSQL -d $DB -v ON_ERROR_STOP=1 -c "select sakal.create_first_admin('Prince', '$PIN')" >/dev/null
echo "Database $DB ready. Log in as Prince with PIN $PIN (test database only)."
