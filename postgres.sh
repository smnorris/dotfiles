# --- PostgreSQL / PostGIS via Postgres.app ---------------------------------
# Postgres.app bundles PostgreSQL + PostGIS, with several major versions side
# by side, and is not affected by `brew upgrade` of gdal etc.
# Command-line tools: see .path (Postgres.app's bin dir goes ahead of Homebrew).

brew install --cask postgres-app

PGVER=18
PGBIN="/Applications/Postgres.app/Contents/Versions/$PGVER/bin"
export PGDATA="$HOME/Library/Application Support/Postgres/var-$PGVER"

# Short path without the space; PGDATA in .exports can use ~/pgdata/var-18
ln -sfn "$HOME/Library/Application Support/Postgres" ~/pgdata

# Create the cluster (checksums are on by default from PostgreSQL 18)
"$PGBIN/initdb" -D "$PGDATA" -E UTF8 --locale=en_US.UTF-8

# Tuning: machine-specific, currently for 96GB RAM / 28 cores / SSD.
# Review the values on a different machine.
cat << EOF > "$PGDATA/pgtune.conf"
max_connections = 100
shared_buffers = 24GB
effective_cache_size = 64GB
maintenance_work_mem = 4GB
work_mem = 256MB
wal_buffers = 16MB
min_wal_size = 4GB
max_wal_size = 16GB
checkpoint_completion_target = 0.9
random_page_cost = 1.1
max_worker_processes = 28
max_parallel_workers = 28
max_parallel_workers_per_gather = 8
max_parallel_maintenance_workers = 4
io_workers = 8
jit = off
log_min_duration_statement = 2000
log_lock_waits = on
shared_preload_libraries = 'pg_stat_statements'
# uncomment to accept network connections (also needs a pg_hba.conf entry)
#listen_addresses = '*'
EOF
echo "include = 'pgtune.conf'" >> "$PGDATA/postgresql.conf"

# Start temporarily to create the dev superuser and postgis db
"$PGBIN/pg_ctl" -D "$PGDATA" -l /tmp/pg_setup.log -w start
# we want a default superuser postgres/postgres for dev
"$PGBIN/createuser" -s -e postgres -U "$USER"
"$PGBIN/psql" -U "$USER" -d postgres -c "ALTER USER postgres WITH PASSWORD 'postgres';"
"$PGBIN/createdb" -U postgres postgis
"$PGBIN/psql" -U postgres -d postgis -c "CREATE EXTENSION postgis;"
"$PGBIN/pg_ctl" -D "$PGDATA" -w stop

# run weekly backups (edit bin/pg-backup first to name dbs and target)
cp launchd/ca.smnorris.pg-backup.plist ~/Library/LaunchAgents/
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/ca.smnorris.pg-backup.plist

# Manual step: open Postgres.app, add a server for version $PGVER using the
# data directory above, start it, and turn on start-at-login if wanted.
open -a Postgres