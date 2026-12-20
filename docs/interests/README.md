---
pageClass: interests-page
title: Interests
meta:
  - name: robots
    content: noindex, nofollow, noarchive

# ─────────────────────────────────────────────────────────────────────────
#  在这里填你去过的国家和地区。
#  每行一个，可以写 ISO 三字码（DEU）、两字码（DE），或英文名（Germany）。
#  大小写无所谓。填错或写了地图里没有的名字，页面底部会列出来提示你。
#  改完这个列表就行，其它地方不用动。
# ─────────────────────────────────────────────────────────────────────────
visited:
  # ── Europe ──────────────────────────────────────────────
  - GBR   # United Kingdom
  - FRA   # France
  - DEU   # Germany
  - NLD   # Netherlands
  - CHE   # Switzerland
  - AUT   # Austria
  - LIE   # Liechtenstein
  - ITA   # Italy
  - VAT   # Vatican City
  - MCO   # Monaco
  - ESP   # Spain
  - PRT   # Portugal
  - ISL   # Iceland
  - NOR   # Norway (includes Svalbard)
  - SWE   # Sweden
  - DNK   # Denmark
  - POL   # Poland
  - CZE   # Czechia
  - SVK   # Slovakia
  - HUN   # Hungary
  - HRV   # Croatia
  - BIH   # Bosnia and Herzegovina
  - SRB   # Serbia (Kosovo is part of Serbia in this basemap)
  - ALB   # Albania
  - MKD   # North Macedonia
  # ── Asia ────────────────────────────────────────────────
  - CHN   # China
  - THA   # Thailand
  - MYS   # Malaysia
  - SGP   # Singapore
  - IDN   # Indonesia
  - SAU   # Saudi Arabia
  - TUR   # Turkey
  - GEO   # Georgia
  # ── Africa ──────────────────────────────────────────────
  - EGY   # Egypt
  # ── Americas ────────────────────────────────────────────
  - USA   # United States
  # ── Oceania ─────────────────────────────────────────────
  - AUS   # Australia
  - NZL   # New Zealand
  - FJI   # Fiji
---

# Interests

Conferences, research visits and holidays have taken me to a fair number of
places. The map below marks the countries and regions I have set foot in so far.

## Places I've Been

<WorldMap :codes="$page.frontmatter.visited" />

<style lang="stylus">

.theme-container.interests-page .page
  .theme-default-content:not(.custom) > h2
    margin-bottom 0.6rem
  .last-updated
    display none

</style>
