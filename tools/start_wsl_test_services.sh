#!/bin/sh
set -eu
# Dedicated development role/database; never pass a production URL to the test runner.
service redis-server start
service postgresql start
if ! su postgres -c "psql -tAc \"SELECT 1 FROM pg_roles WHERE rolname='anfilada_local_test'\"" | grep -q 1; then
    su postgres -c "psql -v ON_ERROR_STOP=1 -c \"CREATE ROLE anfilada_local_test LOGIN PASSWORD 'anfilada_test_local'\""
fi
if ! su postgres -c "psql -tAc \"SELECT 1 FROM pg_database WHERE datname='anfilada_local_test'\"" | grep -q 1; then
    su postgres -c 'createdb -O anfilada_local_test anfilada_local_test'
fi
su postgres -c 'psql -v ON_ERROR_STOP=1 -c "ALTER ROLE anfilada_local_test CREATEDB"'
redis-cli ping
pg_isready
