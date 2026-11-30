#!/bin/sh
# Export Tdarr flows, libraries and global settings as JSON and commit them if they changed.
# The file database and statistics are left out: Tdarr rebuilds them by rescanning.
set -eu
cd "$(dirname "$0")"
URL="${TDARR_URL:-http://192.168.68.106:8265}"

for c in FlowsJSONDB LibrarySettingsJSONDB SettingsGlobalJSONDB; do
  curl -fsS --noproxy '*' -m 30 -X POST "$URL/api/v2/cruddb" \
    -H 'Content-Type: application/json' \
    -d "{\"data\":{\"collection\":\"$c\",\"mode\":\"getAll\"}}" |
    python3 -c 'import json,sys; d=json.load(sys.stdin); assert isinstance(d,list) and d, "empty export"; json.dump(d,sys.stdout,indent=2,sort_keys=True,ensure_ascii=False)' > "$c.json.tmp"
  mv "$c.json.tmp" "$c.json"   # only replace the old export once the new one is valid
done

git add -- *.json
if git diff --cached --quiet -- .; then
  echo "tdarr settings unchanged"
else
  git commit -q -m "chore: back up tdarr settings" -- . && echo "tdarr settings committed"
fi
