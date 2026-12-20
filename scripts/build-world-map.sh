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
#   - France is split: metropolitan France + Corsica stay as "France", and
#     French Guiana becomes its own entry, so it is not highlighted together
#     with the mainland. The small overseas island departments (Martinique,
#     Guadeloupe, Reunion) are dropped along with the other small islands.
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

# Split France into metropolitan France and French Guiana.
python3 -I - "$TMP/world.json" "$OUT" <<'ENDOFPY'
import json, sys
src, dst = sys.argv[1], sys.argv[2]
d = json.load(open(src))

BOX_FR  = (-6.0, 41.0, 10.0, 52.0)   # metropolitan France + Corsica
BOX_GUF = (-55.0,  1.0, -51.0, 7.0)  # French Guiana

def centroid(poly):
    xs = [c[0] for c in poly[0]]
    ys = [c[1] for c in poly[0]]
    return sum(xs) / len(xs), sum(ys) / len(ys)

def inside(c, box):
    return box[0] <= c[0] <= box[2] and box[1] <= c[1] <= box[3]

for i, f in enumerate(d['features']):
    if (f.get('properties') or {}).get('ADM0_A3') != 'FRA':
        continue
    g = f['geometry']
    polys = [g['coordinates']] if g['type'] == 'Polygon' else g['coordinates']
    metro, guf = [], []
    for poly in polys:
        c = centroid(poly)
        if inside(c, BOX_FR):
            metro.append(poly)
        elif inside(c, BOX_GUF):
            guf.append(poly)
    if not metro:
        raise SystemExit('France: metropolitan polygons not found')
    if not guf:
        raise SystemExit('France: French Guiana polygon not found')
    f['geometry'] = {'type': 'MultiPolygon', 'coordinates': metro}
    d['features'].insert(i + 1, {
        'type': 'Feature',
        'properties': {
            'NAME': 'French Guiana', 'ADM0_A3': 'GUF',
            'ISO_A2': 'GF', 'ISO_A3': 'GUF', 'CONTINENT': 'South America',
        },
        'geometry': {'type': 'MultiPolygon', 'coordinates': guf},
    })
    print('France: %d metropolitan polygons, %d for French Guiana, %d dropped'
          % (len(metro), len(guf), len(polys) - len(metro) - len(guf)))
    break

json.dump(d, open(dst, 'w'), separators=(',', ':'))
print('wrote %s (%d features)' % (dst, len(d['features'])))
ENDOFPY
