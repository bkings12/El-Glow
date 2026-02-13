#!/usr/bin/env bash
# Create the salon_management database.
# Set PGPASSWORD if your user needs a password (e.g. export PGPASSWORD=billing_pass)
set -e
USER="${DB_USERNAME:-billing_user}"
HOST="${DB_HOST:-localhost}"
PORT="${DB_PORT:-5432}"
psql -U "$USER" -h "$HOST" -p "$PORT" -d postgres -c "CREATE DATABASE salon_management;" || true
echo "Done. If the database already existed, that's fine."
