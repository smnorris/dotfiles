#!/bin/bash
# Dump selected PostgreSQL databases to file, keeping 30 days.
# Run by launchd (ca.smnorris.pg-backup.plist), or by hand.


DBS=""   # set db names to include
DEST=""  # set location of files
KEEP_DAYS=30
PGBIN=/Applications/Postgres.app/Contents/Versions/18/bin

echo "== $(date '+%F %T') starting"

if [ ! -d "$DEST" ]; then
  echo "Destination not available: $DEST" >&2
  exit 1
fi

if ! "$PGBIN/pg_isready" -q; then
  echo "PostgreSQL server is not running" >&2
  exit 1
fi

status=0
for db in $DBS; do
  out="$DEST/${db}_$(date +%Y%m%d).dump"
  # Write to a temp file first so a failed dump never replaces a good one
  if "$PGBIN/pg_dump" -U postgres -Fc -d "$db" -f "$out.partial"; then
    mv "$out.partial" "$out"
    echo "ok: $out"
  else
    rm -f "$out.partial"
    echo "FAILED: $db" >&2
    status=1
  fi
done

find "$DEST" -name '*.dump' -mtime +"$KEEP_DAYS" -delete
echo "== $(date '+%F %T') done"
exit $status
