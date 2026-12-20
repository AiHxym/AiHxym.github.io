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
  - CHN   # China
  - DEU   # Germany
  - USA   # United States
  - SGP   # Singapore
  - FRA   # France
---

# Interests

Outside of research I spend most of my time travelling, and taking far too many
photographs along the way. The map below marks the countries and regions I have
set foot in so far.

## Places I've Been

<WorldMap :codes="$page.frontmatter.visited" />

<style lang="stylus">

.theme-container.interests-page .page
  .theme-default-content:not(.custom) > h2
    margin-bottom 0.6rem
  .last-updated
    display none

</style>
