#!/bin/sh
# Pulls visitor counts per country from GoatCounter and writes them to
# docs/.vuepress/public/data/visitors.json, which the /visitors/ page renders.
#
# The API needs a token, and anything shipped to the browser is public, so the
# fetch happens here at build time instead: the token stays in .env.local,
# which is gitignored, and never reaches the repository or the page.
#
# Usage:  sh scripts/fetch-visitor-stats.sh [start-date] [end-date]
#         dates are YYYY-MM-DD; default is from 2026-12-30 through today.
set -e

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SITE="https://yumeng-xue.goatcounter.com"
OUT="$ROOT/docs/.vuepress/public/data/visitors.json"
ENVFILE="$ROOT/.env.local"

# The key comes from the environment in CI, where there is no .env.local to
# read, and from .env.local when running locally. It is never echoed.
if [ -n "$GOATCOUNTER_API_KEY" ]; then
  KEY=$(printf '%s' "$GOATCOUNTER_API_KEY" | tr -d ' \t\r\n"')
elif [ -f "$ENVFILE" ]; then
  # Accepts either a bare key or NAME=key.
  KEY=$(tr -d ' \t\r\n"' < "$ENVFILE" | sed 's/^.*=//')
else
  echo "error: set GOATCOUNTER_API_KEY, or put the key in $ENVFILE" >&2
  exit 1
fi

if [ -z "$KEY" ]; then
  echo "error: the GoatCounter API key is empty" >&2
  exit 1
fi

START=${1:-2026-12-30}
END=${2:-$(date +%Y-%m-%d)}

mkdir -p "$(dirname "$OUT")"
TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT

CODE=$(curl -sS --max-time 60 -o "$TMP" -w '%{http_code}' \
  -H "Authorization: Bearer $KEY" \
  -H "Content-Type: application/json" \
  "$SITE/api/v0/stats/locations?start=$START&end=$END")

if [ "$CODE" != "200" ]; then
  echo "error: GoatCounter returned HTTP $CODE" >&2
  # Show the body but never the key.
  head -c 300 "$TMP" >&2; echo >&2
  exit 1
fi

python3 -I - "$TMP" "$OUT" "$START" "$END" <<'ENDOFPY'
import json, sys, datetime
src, dst, start, end = sys.argv[1:5]
raw = json.load(open(src))

# Hong Kong, Macao and Taiwan are part of the China polygon in the basemap
# (docs/.vuepress/public/maps/world-cn.json), so their visits are folded into
# China here. Left on their own they would match no shape on the map, and the
# country list would then disagree with what is actually drawn.
MERGE = {'HK': 'CN', 'MO': 'CN', 'TW': 'CN'}
NAMES = {'CN': 'China'}

totals = {}
for s in raw.get('stats', []):
    code, name, count = s.get('id'), s.get('name'), s.get('count')
    if not code or not count:
        continue
    code = str(code).upper()
    code = MERGE.get(code, code)
    name = NAMES.get(code, name)
    if code in totals:
        totals[code]['count'] += int(count)
    else:
        totals[code] = {'code': code, 'name': name, 'count': int(count)}

rows = sorted(totals.values(), key=lambda r: (-r['count'], r['code']))

out = {
    'updated': datetime.datetime.now(datetime.timezone.utc)
                .strftime('%Y-%m-%dT%H:%M:%SZ'),
    'range': {'start': start, 'end': end},
    'total': sum(r['count'] for r in rows),
    'countries': rows,
}
json.dump(out, open(dst, 'w'), indent=1)
print('wrote %s — %d countries, %d visits' % (dst, len(rows), out['total']))
ENDOFPY
