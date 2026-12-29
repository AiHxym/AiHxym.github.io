<template>
  <div class="visitor-map"><div ref="holder" class="vm-holder"></div></div>
</template>

<script>
// MapMyVisitors (formerly ClustrMaps) widget.
//
// The widget script finds itself on the page by id, reads the map parameters
// out of its own src attribute, and inserts the map immediately after that
// element. A <script> tag written straight into markdown is rendered by Vue,
// and a script element produced that way is never executed by the browser on
// client-side navigation -- so coming back to the home page from another
// route would silently show nothing. Injecting it here runs it every time the
// component mounts, on first load and on in-app navigation alike.
const SRC = 'https://mapmyvisitors.com/map.js' +
            '?d=7EOh-l_SJyR2nZcprxtyQyQ0OF4UkJ00c357MSsl4Ic&cl=ffffff&w=a'
const ID = 'mapmyvisitors'

export default {
  mounted () {
    if (typeof document === 'undefined' || !this.$refs.holder) return
    const old = document.getElementById(ID)
    if (old && old.parentNode) old.parentNode.removeChild(old)
    const s = document.createElement('script')
    s.id = ID
    s.type = 'text/javascript'
    s.src = SRC
    this.$refs.holder.appendChild(s)
  },

  beforeDestroy () {
    if (typeof document === 'undefined') return
    const s = document.getElementById(ID)
    if (s && s.parentNode) s.parentNode.removeChild(s)
  }
}
</script>

<style lang="stylus">
// The widget measures its container at mount time and writes that width
// onto its own element, so the holder has to be a full-width block -- as a
// flex item it collapses to a few pixels and the map renders as a sliver.
.visitor-map
  margin 2.5rem 0 0.5rem
  .vm-holder
    width 100%
  .mapmyvisitors-map-control
    margin 0 auto
</style>
