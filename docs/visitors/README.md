---
pageClass: visitors-page
title: Visitors
meta:
  - name: robots
    content: noindex, nofollow, noarchive
---

# Visitors

Where the people reading this site come from. Counts come from
[GoatCounter](https://www.goatcounter.com), which records no cookies, no IP
addresses and nothing that identifies an individual visitor — only a country,
derived from the network the request arrived on.

The numbers are refreshed at build time by `scripts/fetch-visitor-stats.sh`,
so they are current as of the last deploy rather than live.

<VisitorsMap />

<style lang="stylus">

.theme-container.visitors-page .page
  .theme-default-content:not(.custom) > h1
    margin-bottom 0.8rem
  .last-updated
    display none

</style>
