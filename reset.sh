#!/bin/sh
# ---------------------------------------------------------------------------
# Puts the demo back exactly as default-data holds it: the database, uploads, backups, sessions and sign-in lockouts.
# Pulls the newest images first; a newer app migrates the default data as it starts.
# Run as root (data/pg belongs to the postgres container's user), by cron every night. The demo is down meanwhile.
# Not the app's backups --restore: every restore first keeps an undo backup that nothing deletes, so the disk would fill.
# ---------------------------------------------------------------------------
set -eu

data=/opt/appdata/jaitool-demo/data
default_data=/opt/appdata/jaitool-demo/default-data

cd "$(dirname "$0")"
[ -d "$default_data" ] || { echo "No $default_data to reset to: run convert-backup.sh first." >&2; exit 1; }

# Before going down, so the demo is down only for the copy. A failed pull keeps the images there are.
docker compose pull -q || echo "$(date '+%F %T') pull failed, keeping the current images"
docker compose down
rm -rf "$data"
cp -a "$default_data" "$data"
docker compose up -d

# The images a pull replaced, or the card fills up one release at a time.
docker image prune -f >/dev/null
echo "$(date '+%F %T') reset to default data"
