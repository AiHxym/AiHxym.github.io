// Shared geometry for the two world maps on this site: the visited-countries
// map on /interests/ and the visitor-counts map on /visitors/. Both draw the
// same basemap (public/maps/world-cn.json), so the projection lives here
// rather than being copied into each component and drifting apart.

// Miller cylindrical projection: y = 1.25 * ln(tan(45 deg + 0.4 * lat)).
// Equirectangular squashes the higher latitudes, which is where most of the
// marked countries are; Miller stretches them back out without blowing up
// Greenland and Russia the way Mercator does. The latitude window trims most
// of Antarctica and empty ocean so the inhabited world fills the frame.
const LON_MIN = -180
const LON_MAX = 180
const LAT_MAX = 84
const LAT_MIN = -58

export const W = 1000

function millerY (lat) {
  const phi = Math.max(-89, Math.min(89, lat)) * Math.PI / 180
  return 1.25 * Math.log(Math.tan(Math.PI / 4 + 0.4 * phi))
}

const Y_TOP = millerY(LAT_MAX)
const Y_BOT = millerY(LAT_MIN)

// Keep x and y to the same scale: x spans 2*PI radians across the full width.
export const H = Math.round(W * (Y_TOP - Y_BOT) / (2 * Math.PI))

// GeoJSON geometry -> an SVG path in the projection above.
export function toPath (g) {
  if (!g) return ''
  const polys = g.type === 'Polygon' ? [g.coordinates]
    : g.type === 'MultiPolygon' ? g.coordinates : []
  let d = ''
  for (const poly of polys) {
    for (const ring of poly) {
      if (!ring || ring.length < 3) continue
      for (let i = 0; i < ring.length; i++) {
        const x = (ring[i][0] - LON_MIN) / (LON_MAX - LON_MIN) * W
        const y = (Y_TOP - millerY(ring[i][1])) / (Y_TOP - Y_BOT) * H
        d += (i === 0 ? 'M' : 'L') + x.toFixed(1) + ' ' + y.toFixed(1)
      }
      d += 'Z'
    }
  }
  return d
}

// ISO 3166-1 alpha-2 -> the pair of regional indicator symbols that renders
// as that country's flag. Returns '' for anything that is not a clean
// two-letter code, so a missing code just means no flag.
export function flag (iso2) {
  const c = String(iso2 || '').trim().toUpperCase()
  if (!/^[A-Z]{2}$/.test(c)) return ''
  return String.fromCodePoint(
    0x1F1E6 + c.charCodeAt(0) - 65,
    0x1F1E6 + c.charCodeAt(1) - 65
  )
}

// Every identifier a basemap feature can be matched on, lowercased.
export function keysOf (p) {
  return [p.ADM0_A3, p.ISO_A3, p.ISO_A2, p.NAME]
    .filter(Boolean).map(v => String(v).toLowerCase())
}
