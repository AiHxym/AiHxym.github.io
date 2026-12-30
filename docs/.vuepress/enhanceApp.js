// VuePress serves the site as a single-page app: after the first load, moving
// between pages never reloads the document, so the GoatCounter script in
// <head> would only ever record the one page a visitor landed on. Count the
// later in-app navigations here as well.
export default ({ router }) => {
  if (typeof window === 'undefined') return

  // count.js records the landing page by itself; skip that first route so it
  // is not counted twice.
  let isFirstRoute = true

  router.afterEach(to => {
    if (isFirstRoute) {
      isFirstRoute = false
      return
    }
    // Let Vue finish updating document.title before reading it, and give
    // count.js a moment in case it has not finished loading yet.
    setTimeout(() => {
      const gc = window.goatcounter
      if (!gc || typeof gc.count !== 'function') return
      gc.count({ path: to.fullPath, title: document.title })
    }, 50)
  })
}
