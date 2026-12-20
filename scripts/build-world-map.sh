#!/bin/sh
# Rebuilds docs/.vuepress/public/maps/world-cn.json, the basemap for /interests/.
#
# Base source: Natural Earth 1:10m Admin 0 "Countries (China POV)" —
#   ne_10m_admin_0_countries_chn
# This is Natural Earth's own China point-of-view release: disputed boundaries
# are already drawn according to China's position, so Taiwan is part of the
# China polygon (there is no separate Taiwan entity) and South Tibet and Aksai
# Chin fall inside China. No boundary is edited by hand here, and the
# nine-dash line is deliberately not drawn.
#
# Processing:
#   - Kosovo is spliced in from the standard Natural Earth release as its own
#     country, and erased from Serbia. The China POV release merges it into
#     Serbia; this is the one place where we deviate from it, by choice.
#     Taiwan and South Tibet are NOT affected -- they still come from the
#     China POV geometry above.
#   - Hong Kong and Macao are merged into China.
#   - France is trimmed to metropolitan France + Corsica, so overseas
#     departments (French Guiana &c.) are not highlighted with the mainland.
#   - France and Norway carry "-99" in Natural Earth's ISO_A2/ISO_A3 columns;
#     they are filled in from the ISO_A2_EH/ISO_A3_EH columns, which the page
#     needs in order to build the flag emoji from the two-letter code.
#   - Islands under 400 km2 are dropped and geometry is simplified, to keep
#     the file small; this is cosmetic only and changes no country's extent.
#
# Requires: curl, unzip, npx (mapshaper), python3.
set -e

ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT="$ROOT/docs/.vuepress/public/maps/world-cn.json"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

BASE=https://naciscdn.org/naturalearth/10m/cultural
curl -sL --max-time 300 -o "$TMP/chn.zip" "$BASE/ne_10m_admin_0_countries_chn.zip"
curl -sL --max-time 300 -o "$TMP/std.zip" "$BASE/ne_10m_admin_0_countries.zip"
unzip -oq "$TMP/chn.zip" -d "$TMP/chn"
unzip -oq "$TMP/std.zip" -d "$TMP/std"

# Kosovo, from the standard release. ISO codes are unassigned there (-99).
npx --yes mapshaper "$TMP/std/ne_10m_admin_0_countries.shp" \
  -filter 'ADM0_A3 === "KOS"' \
  -filter-fields NAME,ADM0_A3,ISO_A2,ISO_A3,CONTINENT,SOVEREIGNT \
  -each 'NAME="Kosovo"; ADM0_A3="KOS"; ISO_A2="XK"; ISO_A3="XKX"; CONTINENT="Europe"; SOVEREIGNT="Kosovo"' \
  -o "$TMP/kosovo.json"

npx --yes mapshaper -i "$TMP/chn/ne_10m_admin_0_countries_chn.shp" "$TMP/kosovo.json" combine-files \
  -erase source=kosovo target=ne_10m_admin_0_countries_chn \
  -merge-layers 'target=*' force \
  -each 'if (SOVEREIGNT === "China") { NAME = "China"; ADM0_A3 = "CHN"; ISO_A2 = "CN"; ISO_A3 = "CHN"; CONTINENT = "Asia"; }' \
  -each 'if (ISO_A2 === "-99" && ISO_A2_EH && ISO_A2_EH !== "-99") ISO_A2 = ISO_A2_EH;
         if (ISO_A3 === "-99" && ISO_A3_EH && ISO_A3_EH !== "-99") ISO_A3 = ISO_A3_EH;' \
  -dissolve ADM0_A3 copy-fields=NAME,ISO_A2,ISO_A3,CONTINENT \
  -filter-islands min-area 400km2 remove-empty \
  -simplify visvalingam 5% keep-shapes \
  -clean \
  -o format=geojson precision=0.01 "$TMP/world.json"

# Keep only the metropolitan part of France (incl. Corsica).
python3 -I - "$TMP/world.json" "$OUT" <<'ENDOFPY'
import json, sys
src, dst = sys.argv[1], sys.argv[2]
d = json.load(open(src))
BOX = (-6.0, 41.0, 10.0, 52.0)   # lon_min, lat_min, lon_max, lat_max

def keep(poly):
    xs = [c[0] for c in poly[0]]; ys = [c[1] for c in poly[0]]
    cx, cy = sum(xs) / len(xs), sum(ys) / len(ys)
    return BOX[0] <= cx <= BOX[2] and BOX[1] <= cy <= BOX[3]

for f in d['features']:
    if (f.get('properties') or {}).get('ADM0_A3') != 'FRA':
        continue
    g = f['geometry']
    polys = [g['coordinates']] if g['type'] == 'Polygon' else g['coordinates']
    kept = [p for p in polys if keep(p)]
    if not kept:
        raise SystemExit('France: metropolitan polygons not found')
    f['geometry'] = {'type': 'MultiPolygon', 'coordinates': kept}
    print('France: kept %d of %d polygons' % (len(kept), len(polys)))

json.dump(d, open(dst, 'w'), separators=(',', ':'))
print('wrote %s (%d features)' % (dst, len(d['features'])))
ENDOFPY
