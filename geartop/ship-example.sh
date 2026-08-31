#!/bin/bash
# Ship GearTOP WebMCP tools into the LIVE theme.
# 1) finds the live (main) theme id
# 2) uploads assets/webmcp-geartop.js
# 3) inserts the loader before </body> in layout/theme.liquid (backup to Desktop)
# 4) verifies on the live site
set -e
TOKEN=$(security find-generic-password -s "YOUR-shopify-admin-token" -w   # or: export TOKEN=shpat_...)
export TOKEN
DIR="$(cd "$(dirname "$0")" && pwd)"

python3 - "$DIR" <<'EOF'
import sys, json, urllib.request, os
d = sys.argv[1]; tok = os.environ['TOKEN']
H = {"X-Shopify-Access-Token": tok, "Content-Type": "application/json"}
base = "https://YOUR-STORE.myshopify.com/admin/api/2024-10"

def req(url, data=None, method='GET'):
    r = urllib.request.Request(url, data=data, method=method, headers=H)
    return json.loads(urllib.request.urlopen(r).read())

themes = req(base + "/themes.json")['themes']
main = [t for t in themes if t['role'] == 'main'][0]
print("live theme:", main['id'], main['name'])
api = f"{base}/themes/{main['id']}/assets.json"

def put(key, value):
    body = json.dumps({"asset": {"key": key, "value": value}}).encode()
    print(key, '->', urllib.request.urlopen(urllib.request.Request(api, data=body, method='PUT', headers=H)).status)

put("assets/webmcp-geartop.js", open(d + "/webmcp-geartop.js", encoding='utf-8').read())

r = urllib.request.Request(f"{api}?asset%5Bkey%5D=layout/theme.liquid", headers=H)
v = json.loads(urllib.request.urlopen(r).read())['asset']['value']
backup = os.path.expanduser("~/Desktop/geartop-theme.liquid.backup-webmcp")
open(backup, 'w', encoding='utf-8').write(v)
print("backup saved:", backup)

if 'webmcp-geartop.js' in v:
    print("already wired - skipping edit")
else:
    anchor = "</body>"
    add = "<script src=\"{{ 'webmcp-geartop.js' | asset_url }}\" defer></script>\n</body>"
    assert anchor in v, "no </body> in theme.liquid - aborting, theme untouched"
    put("layout/theme.liquid", v.replace(anchor, add, 1))
EOF

echo "- waiting 10s for cache -"; sleep 10
echo "== live verification =="
curl -s "https://YOUR-DOMAIN.com/?v=$RANDOM" | grep -oE "webmcp-geartop[^\"?]*" | sort -u
echo "Done. If webmcp-geartop.js printed above, the 5 GearTOP tools are LIVE."
