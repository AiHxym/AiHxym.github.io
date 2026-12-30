<template>
  <div class="visitors-map">

    <div v-if="error" class="vs-error">
      Visitor data could not be loaded.
    </div>

    <template v-else>
      <div class="vs-stats">
        <div class="vs-stat"><b>{{ total }}</b><span>visits</span></div>
        <div class="vs-stat"><b>{{ rows.length }}</b><span>countries</span></div>
        <div class="vs-stat"><b>{{ updatedLabel }}</b><span>data updated</span></div>
      </div>

      <div class="vs-canvas" ref="canvas" @mouseleave="hover = null">
        <svg :viewBox="`0 0 ${W} ${H}`" preserveAspectRatio="xMidYMid meet" role="img"
             aria-label="World map shaded by the number of visits from each country">
          <!-- Clears the label over open water: the country paths sit above
               this rect, so it only ever sees the gaps between them. -->
          <rect class="vs-ocean" x="0" y="0" :width="W" :height="H"
                @mousemove="hover = null" />
          <path v-for="f in shapes" :key="f.key" :d="f.d" :fill="f.fill"
                :class="['vs-country', { 'has-visits': f.count > 0 }]"
                @mousemove="onMove($event, f)" />
        </svg>
        <div v-if="hover" ref="tip" class="vs-tip"
             :style="{ left: tip.x + 'px', top: tip.y + 'px',
                       visibility: tip.ready ? 'visible' : 'hidden' }">
          {{ hover.name }}<em v-if="!hover.count"> — no visits</em><template
            v-else> — {{ hover.count }} {{ hover.count === 1 ? 'visit' : 'visits' }}</template>
        </div>
      </div>

      <div class="vs-legend">
        <span class="vs-key"><i :style="{ background: NO_DATA }"></i>none</span>
        <span v-for="b in bins" :key="b.lo" class="vs-key">
          <i :style="{ background: b.color }"></i>{{ b.label }}
        </span>
        <span class="vs-unit">visits</span>
      </div>

      <!-- The same numbers as the map, readable without relying on colour. -->
      <table v-if="rows.length" class="vs-table">
        <thead>
          <tr><th>Country</th><th class="num">Visits</th></tr>
        </thead>
        <tbody>
          <tr v-for="r in rows" :key="r.code">
            <td><span class="vs-flag" aria-hidden="true">{{ r.flag }}</span>{{ r.name }}</td>
            <td class="num">{{ r.count }}</td>
          </tr>
        </tbody>
      </table>

      <p v-else class="vs-empty">No visits recorded yet.</p>

      <p v-if="offMap.length" class="vs-note">
        Not drawn on the map: {{ offMap.map(r => r.name + ' (' + r.count + ')').join(', ') }}
      </p>
    </template>

  </div>
</template>

<script>
import { W, H, toPath, flag, keysOf } from '../lib/worldGeo'

// Sequential single-hue ramp, light -> dark, for magnitude. Steps 200, 300,
// 400, 550 and 700 of the blue scale; the ramp starts at 200 rather than the
// lightest step because "no visits" already owns a colour of its own, and
// step 100 sits too close to it to tell apart on the map.
const RAMP = ['#9dc8f7', '#6aabf1', '#338ced', '#1b64be', '#0e3d7e']
const NO_DATA = '#e8ecf0'

export default {
  data () {
    return {
      features: [], rows: [], total: 0, updated: '',
      hover: null, error: false,
      W, H, NO_DATA,
      cursor: { x: 0, y: 0 },
      tip: { x: 0, y: 0, ready: false }
    }
  },

  mounted () {
    Promise.all([
      fetch(this.$withBase('/maps/world-cn.json')).then(r => r.json()),
      fetch(this.$withBase('/data/visitors.json')).then(r => r.json())
    ])
      .then(([map, v]) => {
        this.features = map.features || []
        this.total = v.total || 0
        this.updated = v.updated || ''
        this.rows = (v.countries || []).map(c => ({ ...c, flag: flag(c.code) }))
      })
      .catch(() => { this.error = true })
  },

  computed: {
    counts () {
      const m = {}
      this.rows.forEach(r => { m[String(r.code).toLowerCase()] = r.count })
      return m
    },

    maxCount () {
      return this.rows.reduce((a, r) => Math.max(a, r.count), 0)
    },

    // Upper edges are log-spaced: visit counts are long-tailed, so linear
    // bins would drop every country but the busiest into the lightest step.
    bins () {
      const max = this.maxCount
      if (!max) return []
      const n = Math.min(RAMP.length, max)
      const edges = []
      for (let i = 1; i <= n; i++) {
        const e = Math.round(Math.pow(max, i / n))
        if (!edges.length || e > edges[edges.length - 1]) edges.push(e)
      }
      edges[edges.length - 1] = max

      let lo = 1
      return edges.map((hi, i) => {
        const color = edges.length === 1
          ? RAMP[RAMP.length - 1]
          : RAMP[Math.round(i * (RAMP.length - 1) / (edges.length - 1))]
        const b = { lo, hi, color, label: lo === hi ? String(lo) : lo + '–' + hi }
        lo = hi + 1
        return b
      })
    },

    shapes () {
      const out = []
      this.features.forEach((f, i) => {
        const d = toPath(f.geometry)
        if (!d) return
        const p = f.properties || {}
        const count = this.countFor(p)
        out.push({
          key: (p.ADM0_A3 || p.NAME || i) + '-' + i,
          name: p.NAME || 'Unknown',
          count,
          fill: this.fillFor(count),
          d
        })
      })
      // Draw the shapes with visits last so their outline is never overdrawn.
      return out.sort((a, b) => (a.count > 0) === (b.count > 0) ? 0 : a.count > 0 ? 1 : -1)
    },

    // Countries GoatCounter reported that the basemap has no shape for, so
    // their visits would otherwise vanish without a trace.
    offMap () {
      const drawn = new Set()
      this.features.forEach(f => keysOf(f.properties || {}).forEach(k => drawn.add(k)))
      return this.rows.filter(r => !drawn.has(String(r.code).toLowerCase()))
    },

    updatedLabel () {
      if (!this.updated) return '—'
      const d = new Date(this.updated)
      if (isNaN(d)) return '—'
      return d.toLocaleDateString('en-GB', { day: 'numeric', month: 'short' })
    }
  },

  methods: {
    countFor (p) {
      for (const k of keysOf(p)) {
        if (this.counts[k] != null) return this.counts[k]
      }
      return 0
    },

    fillFor (count) {
      if (!count) return NO_DATA
      const b = this.bins.find(x => count <= x.hi)
      return b ? b.color : RAMP[RAMP.length - 1]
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
    // overflow, so near an edge it flips to the other side of the cursor and
    // is then clamped, rather than being cut off where it cannot be read.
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
.visitors-map
  margin 1.2rem 0

  .vs-stats
    display flex
    flex-wrap wrap
    gap 2.2rem
    margin-bottom 1rem
    b
      display block
      font-size 1.5rem
      line-height 1.15
      color #2c3e50
    span
      font-size 0.78rem
      text-transform uppercase
      letter-spacing 0.04em
      color #8a9099

  .vs-canvas
    position relative
    overflow hidden
    border 1px solid #e6e9ed
    border-radius 6px
    background #f7fafc
    svg
      display block
      width 100%
      height auto

  .vs-ocean
    fill transparent

  .vs-country
    stroke #ffffff
    stroke-width 0.6
    vector-effect non-scaling-stroke
    &.has-visits
      stroke-width 0.8

  .vs-tip
    position absolute
    z-index 2
    pointer-events none
    padding 0.26rem 0.5rem
    border-radius 4px
    background rgba(44, 62, 80, 0.94)
    color #fff
    font-size 0.78rem
    white-space nowrap
    em
      font-style normal
      opacity 0.68

  .vs-legend
    display flex
    flex-wrap wrap
    align-items center
    gap 0.9rem
    margin-top 0.7rem
    font-size 0.78rem
    color #6b7280
    .vs-key
      display inline-flex
      align-items center
      i
        display inline-block
        width 0.78rem
        height 0.78rem
        margin-right 0.34rem
        border-radius 2px
        border 1px solid rgba(0, 0, 0, 0.06)
    .vs-unit
      color #9aa1aa

  .vs-table
    display table
    width 100%
    max-width 26rem
    margin 1.3rem 0 0
    border-collapse collapse
    font-size 0.9rem
    th, td
      padding 0.32rem 0.6rem
      border none
      border-bottom 1px solid #eef1f4
      text-align left
      background none
    th
      font-size 0.74rem
      text-transform uppercase
      letter-spacing 0.04em
      color #8a9099
      font-weight 600
    tr:nth-child(2n)
      background none
    .num
      text-align right
      font-variant-numeric tabular-nums

  .vs-flag
    margin-right 0.4rem
    // Keep flags on the emoji fonts that actually draw them; platforms
    // without a glyph fall back to the two letter boxes.
    font-family "Apple Color Emoji", "Segoe UI Emoji", "Noto Color Emoji", sans-serif

  .vs-empty, .vs-note, .vs-error
    margin-top 0.9rem
    font-size 0.84rem
    color #8a9099
</style>
