#!/bin/sh
# ---------------------------------------------------------------------------
# Turns the one backup in demo/ into the default data that reset.sh returns to every night.
# Run as root once, and again after replacing the backup or updating the image.
# The backup brings its own users and settings, so the demo needs no setup wizard first.
# Make the backup on the release the demo runs: one from a newer JAI Tool cannot be restored.
# ---------------------------------------------------------------------------
set -eu

data=/opt/appdata/jaitool-demo/data
default_data=/opt/appdata/jaitool-demo/default-data

cd "$(dirname "$0")"
set -- demo/*.jtbak
[ -f "$1" ] || { echo "No .jtbak in demo/." >&2; exit 1; }
[ $# -eq 1 ] || { echo "More than one .jtbak in demo/: keep one." >&2; exit 1; }
backup=$1

# Read once and never stored: the key goes to the app through stdin, so it shows in no process list.
if [ -t 0 ]; then
  printf "Backup key %s was made with (empty: this demo's own BACKUP_KEY): " "$backup"
  trap 'stty echo' EXIT
  stty -echo
  read -r key || key=""
  stty echo
  echo
else
  read -r key || key=""
fi

docker compose up -d --wait web
docker compose cp "$backup" web:/tmp/import.jtbak

# The app's own upload, as Backup & Restore's Upload button runs it: it has no command of its own.
name=$(printf '%s' "$key" | docker compose exec -T web python src/manage.py shell -c '
import sys
from django.core.files import File
from core import backups as store
key = sys.stdin.read()
with store.lock() as got, open("/tmp/import.jtbak", "rb") as fh:
    if not got:
        raise SystemExit("Another backup or restore is running.")
    print(store.store_upload(File(fh, name="import.jtbak"), key=key).name)
' | tail -n 1)
docker compose exec -T web python src/manage.py backups --restore "$name" --noinput </dev/null

docker compose down
# The old default data goes only once the new copy is complete.
rm -rf "$default_data.new"
cp -a "$data" "$default_data.new"
rm -rf "$default_data"
mv "$default_data.new" "$default_data"
docker compose up -d
echo "$(date '+%F %T') $backup converted to default data"
