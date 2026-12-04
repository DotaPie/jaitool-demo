#!/bin/sh
# ---------------------------------------------------------------------------
# Puts the demo back exactly as default-data holds it: the database, uploads, backups, sessions and sign-in lockouts.
# Run as root (data/pg belongs to the postgres container's user), by cron every night. The demo is down meanwhile.
# Not the app's backups --restore: every restore first keeps an undo backup that nothing deletes, so the disk would fill.
# ---------------------------------------------------------------------------
set -eu

data=/opt/appdata/jaitool-demo/data
default_data=/opt/appdata/jaitool-demo/default-data

cd "$(dirname "$0")"
[ -d "$default_data" ] || { echo "No $default_data to reset to: run convert-backup.sh first." >&2; exit 1; }

docker compose down
rm -rf "$data"
cp -a "$default_data" "$data"
docker compose up -d
echo "$(date '+%F %T') reset to default data"
