<template>
  <div class="world-map">

    <div v-if="error" class="wm-error">
      Map data could not be loaded, so the map is not shown.
    </div>

    <template v-else>
      <div class="wm-stats">
        <div class="wm-stat"><b>{{ visitedFeatures.length }}</b><span>countries &amp; regions</span></div>
        <div class="wm-stat"><b>{{ continentCount }}</b><span>continents</span></div>
        <div class="wm-stat"><b>{{ percent }}%</b><span>of the world</span></div>
      </div>

      <div class="wm-canvas" ref="canvas" @mouseleave="hover = null">
        <svg :viewBox="`0 0 ${W} ${H}`" preserveAspectRatio="xMidYMid meet" role="img"
             aria-label="World map highlighting the countries and regions I have visited">
          <!-- Clears the label when the cursor is over open water: the
               country paths sit above this rect, so it only sees the gaps. -->
          <rect class="wm-ocean" x="0" y="0" :width="W" :height="H"
                @mousemove="hover = null" />
          <path v-for="f in shapes" :key="f.key" :d="f.d"
                :class="['wm-country', { 'is-visited': f.visited }]"
                @mousemove="onMove($event, f)" />
        </svg>
        <div v-if="hover" ref="tip" class="wm-tip"
             :style="{ left: tip.x + 'px', top: tip.y + 'px',
                       visibility: tip.ready ? 'visible' : 'hidden' }">
          {{ hover.name }}<em v-if="!hover.visited"> — not yet</em>
        </div>
      </div>

      <div class="wm-legend">
        <span><i class="sw is-visited"></i>Visited</span>
        <span><i class="sw"></i>Not yet</span>
      </div>

      <div v-if="visitedFeatures.length" class="wm-list">
        <div v-for="g in grouped" :key="g.name" class="wm-group">
          <h4>{{ g.name }} <small>{{ g.items.length }}</small></h4>
          <p class="wm-names"><span v-for="it in g.items" :key="it.name" class="wm-name"><span
            class="wm-flag" aria-hidden="true">{{ it.flag }}</span>{{ it.name }}</span></p>
        </div>
      </div>

      <p v-if="unmatched.length" class="wm-warn">
        Not found in the map data: {{ unmatched.join(', ') }}
      </p>
    </template>

  </div>
</template>

<script>
// Miller cylindrical projection: y = 1.25 * ln(tan(45 deg + 0.4 * lat)).
// Equirectangular squashes the higher latitudes, which is where most of the
// marked countries are; Miller stretches them back out without blowing up
// Greenland and Russia the way Mercator does. The latitude window trims most
// of Antarctica and empty ocean so the inhabited world fills the frame.
const LON_MIN = -180, LON_MAX = 180, LAT_MAX = 84, LAT_MIN = -58
const W = 1000

function millerY (lat) {
  const phi = Math.max(-89, Math.min(89, lat)) * Math.PI / 180
  return 1.25 * Math.log(Math.tan(Math.PI / 4 + 0.4 * phi))
}

const Y_TOP = millerY(LAT_MAX)
const Y_BOT = millerY(LAT_MIN)
// Keep x and y to the same scale: x spans 2*PI radians across the full width.
const H = Math.round(W * (Y_TOP - Y_BOT) / (2 * Math.PI))

export default {
  props: {
    codes: { type: Array, default: () => [] }
  },

  data () {
    return {
      features: [], hover: null, error: false, W, H,
      cursor: { x: 0, y: 0 },
      tip: { x: 0, y: 0, ready: false }
    }
  },

  mounted () {
    fetch(this.$withBase('/maps/world-cn.json'))
      .then(r => { if (!r.ok) throw new Error(r.status); return r.json() })
      .then(d => { this.features = d.features || [] })
      .catch(() => { this.error = true })
  },

  computed: {
    // Accepts ISO codes or plain names, case-insensitively.
    wanted () {
      return (this.codes || []).map(c => String(c).trim().toLowerCase()).filter(Boolean)
    },

    shapes () {
      const out = []
      this.features.forEach((f, i) => {
        const d = this.toPath(f.geometry)
        if (!d) return
        const p = f.properties || {}
        out.push({
          key: (p.ADM0_A3 || p.NAME || i) + '-' + i,
          name: p.NAME || 'Unknown',
          visited: this.matches(p),
          d
        })
      })
      // Draw visited shapes last so their outline is never overdrawn.
      return out.sort((a, b) => (a.visited === b.visited ? 0 : a.visited ? 1 : -1))
    },

    visitedFeatures () {
      return this.features.filter(f => this.matches(f.properties || {}))
    },

    unmatched () {
      const hit = new Set()
      this.features.forEach(f => {
        const p = f.properties || {}
        this.keysOf(p).forEach(k => { if (this.wanted.includes(k)) hit.add(k) })
      })
      const missing = this.wanted.filter(w => !hit.has(w))
      return [...new Set(missing)]
    },

    continentCount () {
      return new Set(this.visitedFeatures.map(f => (f.properties || {}).CONTINENT).filter(Boolean)).size
    },

    percent () {
      if (!this.features.length) return 0
      return Math.round(this.visitedFeatures.length / this.features.length * 100)
    },

    grouped () {
      const m = {}
      this.visitedFeatures.forEach(f => {
        const p = f.properties || {}
        const c = p.CONTINENT || 'Other'
        ;(m[c] = m[c] || []).push({ name: p.NAME, flag: this.flag(p.ISO_A2) })
      })
      return Object.keys(m).sort().map(name => ({
        name,
        items: m[name].sort((a, b) => a.name.localeCompare(b.name))
      }))
    }
  },

  methods: {
    // ISO 3166-1 alpha-2 -> the pair of regional indicator symbols that
    // renders as that country's flag. Returns '' for anything that is not a
    // clean two-letter code, so a missing code just means no flag.
    flag (iso2) {
      const c = String(iso2 || '').trim().toUpperCase()
      if (!/^[A-Z]{2}$/.test(c)) return ''
      return String.fromCodePoint(
        0x1F1E6 + c.charCodeAt(0) - 65,
        0x1F1E6 + c.charCodeAt(1) - 65
      )
    },

    keysOf (p) {
      return [p.ADM0_A3, p.ISO_A3, p.ISO_A2, p.NAME]
        .filter(Boolean).map(v => String(v).toLowerCase())
    },

    matches (p) {
      return this.keysOf(p).some(k => this.wanted.includes(k))
    },

    toPath (g) {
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
    },

    onMove (e, f) {
      const box = this.$refs.canvas
      if (!box) return
      const r = box.getBoundingClientRect()
      this.cursor = { x: e.clientX - r.left, y: e.clientY - r.top }
      // Only hide while re-measuring when the label itself changes, so that
      // moving within one country does not make the tooltip flicker.
      if (!this.hover || this.hover.key !== f.key) this.tip.ready = false
      this.hover = f
      this.$nextTick(this.placeTip)
    },

    // Keep the tooltip inside the map frame: it is clipped by the frame's
    // overflow, so near an edge it flips to the other side of the cursor
    // and is then clamped. Without this, countries at the right edge
    // (Fiji, New Zealand) showed no readable label at all.
    placeTip () {
      const box = this.$refs.canvas
      const tip = this.$refs.tip
      if (!box || !tip) return
      const GAP = 14, PAD = 6
      const bw = box.clientWidth, bh = box.clientHeight
      const tw = tip.offsetWidth, th = tip.offsetHeight

      let x = this.cursor.x + GAP
      if (x + tw > bw - PAD) x = this.cursor.x - GAP - tw
      x = Math.max(PAD, Math.min(x, bw - tw - PAD))

      let y = this.cursor.y + GAP
      if (y + th > bh - PAD) y = this.cursor.y - GAP - th
      y = Math.max(PAD, Math.min(y, bh - th - PAD))

      this.tip = { x, y, ready: true }
    }
  }
}
</script>

<style lang="stylus">
.world-map
  margin 1.2rem 0

  .wm-stats
    display flex
    flex-wrap wrap
    gap 2.2rem
    margin-bottom 1rem
    .wm-stat
      display flex
      flex-direction column
      b
        font-size 1.9rem
        line-height 1.1
        color #0984e3
      span
        font-size 0.78rem
        text-transform uppercase
        letter-spacing 0.06em
        color #8a94a0

  .wm-canvas
    position relative
    border 1px solid #e6eaef
    border-radius 0.5rem
    overflow hidden
    background #f6f9fc
    svg
      display block
      width 100%
      height auto
    .wm-ocean
      fill #f2f7fb
    .wm-country
      fill #dde3ea
      stroke #ffffff
      stroke-width 0.5
      vector-effect non-scaling-stroke
      transition fill .12s ease
      &:hover
        fill #c3ccd6
      &.is-visited
        fill #0984e3
        &:hover
          fill #0b6fbe

  .wm-tip
    position absolute
    pointer-events none
    background rgba(32, 41, 51, 0.93)
    color #fff
    font-size 0.8rem
    padding 0.2rem 0.5rem
    border-radius 0.25rem
    white-space nowrap
    transform translateZ(0)
    em
      font-style normal
      opacity 0.6

  .wm-legend
    display flex
    gap 1.2rem
    margin-top 0.6rem
    font-size 0.82rem
    color #6b7682
    .sw
      display inline-block
      width 0.75rem
      height 0.75rem
      border-radius 0.15rem
      background #dde3ea
      margin-right 0.35rem
      vertical-align -1px
      &.is-visited
        background #0984e3

  .wm-list
    margin-top 1.4rem
    display grid
    grid-template-columns repeat(auto-fit, minmax(230px, 1fr))
    gap 0.6rem 1.6rem
    .wm-group
      h4
        margin 0 0 0.2rem
        font-size 0.8rem
        text-transform uppercase
        letter-spacing 0.06em
        color #8a94a0
        small
          color #c2c9d1
          font-weight 400
      p
        margin 0
        line-height 1.5
      .wm-names
        line-height 1.75
      .wm-name
        display inline-block
        margin-right 0.8rem
        white-space nowrap
      .wm-flag
        margin-right 0.32rem
        font-size 1.02em
        // Keep flags on the emoji fonts that actually draw them; platforms
        // without a glyph fall back to the two letter boxes.
        font-family "Apple Color Emoji", "Segoe UI Emoji", "Noto Color Emoji", sans-serif

  .wm-warn
    margin-top 1rem
    font-size 0.82rem
    color #b5651d

  .wm-error
    padding 1.2rem
    border 1px dashed #d9e0e7
    border-radius 0.5rem
    color #8a94a0

@media (max-width: 719px)
  .world-map .wm-stats
    gap 1.4rem
    .wm-stat b
      font-size 1.5rem
</style>
