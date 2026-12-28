#!/bin/bash
# Server for the Roadworks Wireless Information System in DMR CPS. Run as root on a Linux machine with Docker. Safe to run again: it keeps the contacts, channels and owner code.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
[ -f "$HERE/server.js" ] || { echo "Keep install.sh and server.js in the same folder."; exit 1; }
[ "$(id -u)" = 0 ] || { echo "Run this as root."; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "Docker Compose isn't available on this machine."; exit 1; }
PORT=${PORT:-8095}
if [ ! -d /opt/dmr-list ] && ss -ltn | grep -q ":$PORT "; then echo "Port $PORT is already in use. Pick another: PORT=8096 bash $0"; exit 1; fi
mkdir -p /opt/dmr-list/data
cd /opt/dmr-list
[ -f .env ] || echo "PORT=$PORT" > .env
[ "$HERE" = /opt/dmr-list ] || cp "$HERE/server.js" "$HERE/compose.yml" .
chown -R 1000:1000 data
docker compose up -d --force-recreate
. ./.env
for i in $(seq 1 30); do [ -f data/codes.json ] && curl -fs "http://127.0.0.1:$PORT/" >/dev/null 2>&1 && break; sleep 1; done
curl -fs "http://127.0.0.1:$PORT/" >/dev/null || { echo "It didn't start. Last log lines:"; docker compose logs --tail 20; exit 1; }
echo
echo "The system server is running."
echo "  Address on your network: http://$(hostname -I | awk '{print $1}'):$PORT"
grep owner data/codes.json | sed -E 's/[",]//g; s/^ *owner: */  Owner code (only for you): /'
