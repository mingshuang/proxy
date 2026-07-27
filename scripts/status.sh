#!/usr/bin/env bash
set -euo pipefail

echo "== systemd =="
systemctl --no-pager --full status xray.service hysteria-server.service 2>/dev/null || true

echo
echo "== listeners =="
ss -lntup | awk 'NR == 1 || /:443|:80/'

echo
echo "== recent logs: xray =="
journalctl --no-pager -u xray.service -n 30 2>/dev/null || true

echo
echo "== recent logs: hysteria =="
journalctl --no-pager -u hysteria-server.service -n 30 2>/dev/null || true

