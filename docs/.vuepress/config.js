module.exports = {
  title: "Yumeng Xue's Homepage",
  description: "Yumeng Xue's Homepage.",
  head: [
    ["link", { rel: "icon", href: `/logo.png` }],
    // GoatCounter: no cookies, no personal data, ~3.5KB.
    [
      "script",
      {
        "data-goatcounter": "https://yumeng-xue.goatcounter.com/count",
        async: true,
        src: "//gc.zgo.at/count.js"
      }
    ]
  ],
  base: "/",
  dest: "./dist",

  themeConfig: {
    search: true,
    nav: [
      { text: "Home", link: "/" },
      //{ text: "About", link: "/about/" },
      { text: "Projects", link: "/projects/" },
      { text: "GitHub", link: "https://github.com/AiHxym" }
    ],
    sidebar: {
      '/blog/': genSidebarConfig('blog'),
    },
    lastUpdated: 'Last Updated'
  },

  plugins: [
    // Whitelist for the built-in search box. The negative lookahead keeps
    // /interests/ out of the suggestions; it is reachable only by URL.
    ['@vuepress/search', { test: ['^(?!/interests/|/visitors/)'] }]
  ],

  markdown: {
    // options for markdown-it-anchor
    anchor: { permalink: false },
    extendMarkdown: md => {
      md.use(require("markdown-it-katex"));
    }
  }
};

function genSidebarConfig(title) {
  if (title === 'blog') {
    return [
      {
        title,
        collapsable: false,
        children: [
          'covid-thinking',
          'Paris',
        ]
      }
    ]
  }
}

