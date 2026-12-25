# yoanfaure.com — v2 spec

The contract every contributor (human or agent) builds against. If code and spec disagree, fix one of them on purpose.

## 1. Intent

Personal site of **Yoan Faure, security engineer at Riot** (Paris).
It shows who he is, what he thinks, and what he makes.

- **Audience:** security peers and curious strangers. Not recruiters.
- **Voice:** plain and precise. Short sentences, first person, no buzzwords, no exclamation marks, no emoji.
- **Style:** quiet and plain. Ink on one page, set in Inter, with no accent colour: ink, one grey for everything secondary, and a hairline. Little content: the home is the name, the position and the entries, each with one line on what it is about, on one faint timeline, and nothing else.
- **Language:** English.

## 2. Decisions

| Topic | Decision |
|---|---|
| Pages | The home (name, position, timeline), one page per entry (essay, note or project), and the 404. There are no list pages (`/essays/`, `/notes/`, `/projects/`), no uses page, no cv page, no about page, no now page, no colophon. An RSS feed and a sitemap exist as files (§4); no page shows a link to them. |
| Home | One narrow column in the middle of the page, on one line the height of the window. The name is its first mark, the position under it, then the entries. No intro text, no contact line, no footer. |
| Timeline | The only list on the site. Essays, notes and projects share it, newest first, under the year. Each entry is a date, a title at the size of the name, and under it one short line in grey, its summary: titles like *rhino* do not explain themselves. A project with a `link` goes straight to it. The type is not shown anywhere. |
| URLs | Flat: every entry lives at `/<slug>/`, whatever its type. The content folder sets the type (which only orders the timeline and picks the project template), not the URL. Slugs are unique across all types. The old Hugo URLs are redirected (§4). |
| Signature | The line: one hairline that runs every page, the home's timeline and the margin of an entry. On the home it is still unless a mouse comes close: then it leans a few pixels toward it and eases back. Nothing else moves. |
| Type | Inter (variable, self-hosted, with its optical-size axis) for all text and UI. JetBrains Mono 400, self-hosted, only for code. |
| Color | Monochrome: ink, one secondary grey and a hairline, on a near-white or near-black page. No accent colour. Dark first, light as well: both follow the system, with a manual toggle. The favicon and the share images follow it. |
| Motion | The line's lean, the home's entrance (the line is drawn, each mark appears as it passes and its words glitch in, all within a second), and the shared-title view transition between the home and an entry (§7). `prefers-reduced-motion` gets none of it: no lean, no entrance, no navigation transition. |
| Page transitions | **The shared title**: the clicked title lifts off the axis and grows into the entry's h1, and settles back on its row on the way home; the content around it rises 12px as it arrives. A click on the side margins of an entry, or Escape, goes back home (§7). |
| Build | Hand-rolled static generator in Elixir: EEx templates, MDEx for Markdown, YamlElixir for frontmatter. |
| Hosting | Cloudflare Workers, assets-only, deployed by GitHub Actions with wrangler. |
| Analytics | Cloudflare Web Analytics with automatic setup: Cloudflare injects the beacon into the HTML at the edge, so the pages carry no beacon tag and no repo variable or token is needed. The CSP allows its two hosts, the single third-party exception. |
| Security | Strict CSP, no third-party assets, security headers via `_headers`, signed commits, deterministic build checked in CI. |
| Contact | Not on the site. `hi@yoanfaure.com` (Cloudflare Email Routing) still receives mail. |
| Repo | `y0anfa/website` (formerly `y0anfa/yoanfau.re`), fresh orphan history on `main`. The old Hugo site is on `archive/hugo`. |
| Domains | `yoanfaure.com` serves the site. `yoanfau.re` and `www.yoanfaure.com` redirect to it (301, path kept). |

## 3. Repository layout

```
.
├── SPEC.md                    this file
├── README.md                  how to build, run, deploy; cutover checklist
├── .tool-versions             erlang 29.1.2 / elixir 1.20.4-otp-29 (CI reads it)
├── .gitignore
├── mix.exs / mix.lock / .formatter.exs
├── lib/
│   ├── site/…                 build engine modules (Site.*)
│   └── mix/tasks/…            mix site.build | site.serve | site.verify
├── test/                      ExUnit tests + test/fixtures/content/…
├── templates/                 EEx templates (*.html.eex) and partials (_*.html.eex)
├── priv/og-fonts/             Inter-Bold.ttf + OFL licence: build-only, for the share images (never copied to dist)
├── content/                   all words live here: home.md and essays/, notes/, projects/ (see §5)
├── assets/                    copied verbatim to dist/assets/
│   ├── css/site.css
│   ├── js/head.js             inlined into <head>; its sha256 goes in the CSP; applies the saved theme
│   ├── js/site.js             the theme toggle, the page transitions, the home's line, its entrance and its replay, the margins and Escape (a deferred, render-blocking script on every page)
│   ├── js/404.js              fills the missing path on the 404 page
│   ├── js/radar.js            the scope: a hidden game on the home (§7)
│   ├── js/favicon.js          swaps the favicon to the sleeping one while the tab is hidden
│   ├── fonts/InterVariable.woff2, InterVariable-Italic.woff2 + Inter-OFL.txt
│   ├── fonts/JetBrainsMono-Regular.woff2 + JetBrainsMono-OFL.txt
│   ├── favicon.svg            the mark: the timeline's line and one filled mark on the dark page colour
│   └── favicon-sleep.svg      the same square with the mark emptied to a ring
├── wrangler.jsonc             the site Worker (yoanfaure.com)
├── redirect/                  worker.js + wrangler.jsonc: 301s yoanfau.re and www to yoanfaure.com
├── .github/workflows/deploy.yml
└── dist/                      build output (gitignored)
```

## 4. URLs

| URL | Source | Template |
|---|---|---|
| `/` | `content/home.md` + every entry | `home.html.eex` |
| `/<slug>/` | one essay or note (`content/essays/*.md`, `content/notes/*.md`) | `article.html.eex` |
| `/<slug>/` | one project (`content/projects/*.md`) | `project.html.eex` |
| `/<slug>.md` | the Markdown twin of the same entry (see below) | `Site.Twin` |
| `/llms.txt` | an index of the twins, for language models | `Site.Llms` |
| `/feed.xml` | every entry with its full text, as RSS 2.0 (see below) | `Site.Feed` |
| `/sitemap.xml` | the home and every entry page (see below) | `Site.Sitemap` |
| `/.well-known/security.txt` | where to report a problem with the site (see below) | `Site.SecurityTxt` |
| `/404.html` | — | `404.html.eex` |

Every page is written as `<path>/index.html`. Slug = filename without `.md` and without a leading `YYYY-MM-DD-` prefix.
The content folder (`essays/`, `notes/`, `projects/`) sets the entry's type, not its URL: `content/essays/2026-03-28-threat-modeling-with-claude-code.md` is `/threat-modeling-with-claude-code/`, and `content/projects/rhino.md` is `/rhino/`. There are no `/essays/`, `/notes/`, `/projects/`, `/uses/` or `/cv/` pages.
A project with a `link` is not linked from the home (its timeline entry goes to the link), but its page, its twin and its `llms.txt` line are built all the same, so its URL keeps working.
Also emit `robots.txt` (allow all, and a `Sitemap:` line with the sitemap's address), `_headers` (§11) and `_redirects`.

**The feed.** `dist/feed.xml` is RSS 2.0: the name, the home description, then one item per entry in timeline order, projects included (a project's item goes to its page here, not to its `link`). An item has the title, the address (also its `guid`), the date at midnight UTC, the description, and the whole text in `content:encoded`. A reader shows that text without the stylesheet and away from the site, so links inside the site are made absolute, and a diagram, whose SVG only `site.css` colours, becomes the link `See the diagram on the page`. There is no build date in it. Every page has `<link rel="alternate" type="application/rss+xml" title="Yoan Faure" href="/feed.xml">`, which is how a reader finds it.

**The sitemap.** `dist/sitemap.xml` lists the home, then every entry page in timeline order. It has no `lastmod`: the content keeps the day an entry was published, not the day it was last changed, and a wrong date is worse than none.

**`security.txt`.** `dist/.well-known/security.txt` follows RFC 9116. It is one comment, `# This site is a folder of static files. If you still found a way in, tell me.`, then `Contact:` (the LinkedIn URL, the site's one contact), `Expires:` and `Canonical:` (its own address). The expiry is a constant, `Site.Config.security_expires/0` (`2027-11-01T00:00:00Z`), not the build date, so the build stays deterministic: it is the one timestamp in the output. A test fails once the date has passed, or if it is set more than a year ahead: move it forward before then. `_headers` (§11) serves the file as `text/plain; charset=utf-8`.

**Markdown twins and `llms.txt`.** Every entry (essay, note, project) is also written as `dist/<slug>.md`, served at `/<slug>.md`, so a person or a model can read the words without the page. It is plain text built from the content, with no timestamps:

```
# <title>

<date> · https://yoanfaure.com/<slug>/

<the entry's original Markdown body, frontmatter stripped>
```

A project adds its tagline (as a `> ` quote) and a `link: <url>` line after the second line. Each entry page points at its twin with `<link rel="alternate" type="text/markdown" href="/<slug>.md">` in the `<head>`. Drafts have no twin.

`dist/llms.txt` follows [llmstxt.org](https://llmstxt.org): `# Yoan Faure`, a one-line `> ` summary (the home description), a short plain-text paragraph (the home intro), then one `## Log` section with every entry in timeline order (left out when there are none). Each entry is `- [Title](https://yoanfaure.com/<slug>.md): description`.

A `<slug>.md` cannot collide with a page or a site file: `llms` and `llms.txt` are reserved slugs (§5), as is every other site path. `_headers` (§11) gives the twins and `llms.txt` an explicit `Content-Type` (`text/markdown; charset=utf-8` and `text/plain; charset=utf-8`).

**Share images.** Every entry has a 1200×630 PNG at `dist/og/<slug>.png`, and the home has `dist/og/home.png` (`Site.OG`). Each page points at its own with `og:image` (absolute URL), `og:image:width` 1200, `og:image:height` 630 and `og:image:alt` (the page title); `twitter:card` is `summary_large_image`. The 404 has no image and keeps `twitter:card=summary`. An image is drawn as an SVG in the dark palette (§8) and rasterised at build time by `resvg`:

- Background: the dark `--bg`, flat, with the timeline's line down the left: a 2px rule the height of the card at x=120, a step lighter than `--hair` (`#34373e`) so it survives a thumbnail. The same on every card. No colour, no gradient.
- An entry: its mark on the line (a 9px-radius `--text` dot in a 20px ring of the page colour) and, to the right of the line (x=164), the full date (`28 Mar 2026`) in `--text-2`, then the title in Inter Bold, `--text`, -0.03em, left-aligned. The title takes the largest of 96, 84, 72, 62 and 54px that fits in three lines (lines balanced); past three lines at 54px it ends with `…`. `Yoan Faure` bottom-left in `--text`, `yoanfaure.com` bottom-right in `--text-3`.
- The home: the name from `home.md` on one line beside its mark (up to 132px, -0.035em, `--text`; two lines if it cannot fit), the position (`Security engineer at Riot`) under it in `--text-2`, and `yoanfaure.com` bottom-left.
- Text is measured from the font file's glyph advances (`Site.OG.Text`, no kerning, so lines are never too wide) and a character the font lacks is dropped, never drawn as a box.
- Font: only `priv/og-fonts/Inter-Bold.ttf` (resvg cannot read WOFF2), loaded with `skip_system_fonts`, so no system font ever changes an image. It sits outside `assets/` because the build uses it and the site does not publish it.
- Deterministic: no timestamps and no random state, and the PNG has only `IHDR`, `IDAT` and `IEND` chunks, so `mix site.verify` covers the images too. They are not cached between builds, so that it does.

**`_redirects`** sends the old Hugo URLs to the flat ones. It is written to `dist/_redirects` (Cloudflare Workers static assets read it from the assets directory), is the same on every build, and is generated from `Site.Config.redirects/0`:

```
/blog/* /:splat 301
/projects/* /:splat 301
/resume/ / 301
/resume / 301
```

The old essay at `/blog/threat-modeling-with-claude-code/` now lands on `/threat-modeling-with-claude-code/`. `mix site.serve` does not apply redirects.

## 5. Content model

Markdown files with YAML frontmatter between `---` lines.

**essays/, notes/**
```yaml
title: string        # required
date: 2026-10-28     # required, ISO date
summary: string      # optional; the short line under the title on the home (fallback: description, so write one: it should fit on one line)
description: string  # optional; meta description (fallback: first paragraph, plain text, ≤160 chars)
draft: false         # optional; drafts are skipped unless `mix site.build --drafts`
```

**projects/**
```yaml
title: rhino
date: 2026-09-02           # required; position on the timeline
summary: string            # optional, as above
tagline: string            # required, one line (also the description when there is none)
link: https://…            # optional; the home timeline links here instead of to /<slug>/
stack: [Go, YAML]          # optional
status: active | wip | archived
```

**home.md**
```yaml
title: string        # the name, the h1 of the home
description: string  # meta description and the llms.txt summary
tagline: string      # optional; no longer shown on a page
```

The body of `home.md` is the intro paragraph of `llms.txt`; the home page itself does not show it. The position under the name (`Security engineer at Riot`, Riot linked to `https://riot.ai`) is `Site.Config.role/0`.

Raw HTML in Markdown is **not** rendered: MDEx runs with `unsafe: false`. Use GFM extensions: tables, strikethrough, autolink, footnotes, alerts and heading ids. Typography is smart: straight quotes, `--`, `---` and `...` in the source come out curly, as an en dash, an em dash and an ellipsis, except in code, `stats` and `mermaid` blocks. The Markdown twin keeps the source as typed.

**Code.** A fenced block is highlighted at build time by Lumis (tree-sitter, inside the MDEx NIF; `config :mdex_native, syntax_highlighter: :lumis`) with the `html_linked` formatter: `<pre class="lumis"><code class="language-x" …>`, one `span.l-line` per line and one `span.l-<token>` per token. Classes only, never an inline style, so the CSP holds. Each language is its own `lumis_wasm_*` dependency: bash (`sh`), diff, dockerfile, elixir, go, hcl, javascript, json, python, rust, sql, toml, typescript and yaml, plus `comment`, which the others inject. A block in any other language, or with none, comes out as plain text (`language-plaintext`). `site.css` gives the tokens four tones of ink and no colour: keywords, functions, modules, types and tags in `--text`; the body in `--text-prose`; strings, numbers and constants in `--text-2`; comments, punctuation and operators in `--text-3`. In a diff, an added line is `--text` and a removed one is `--text-3`, struck through.

**Callouts.** A GitHub alert, a quote that opens with `[!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]` or `[!CAUTION]` (words after the tag replace the title), becomes `<div class="markdown-alert markdown-alert-<kind>"><p class="markdown-alert-title">Note</p>…</div>`: a box on `--card` with a `--line` border, 16px text, its kind as a 13px 600 title in `--text`, and a 2px rule on the left, `--line-strong` for a note or a tip and `--text` for the other three. No colour and no icon. A quote without a tag stays a quote.

**Diagrams.** A fenced block with the info string `mermaid` is drawn at build time by `Site.Diagram`, as `<figure class="diagram"><svg viewBox width height role="img" aria-label="…">`. It reads a subset of Mermaid:

- *Flowcharts:* `graph` or `flowchart`, `TD`/`TB` (the default) or `LR`. Nodes `A`, `A[box]`, `A(rounded)`, `A([stadium])`, `A((circle))` (drawn as a stadium), `A{diamond}` and `A[(cylinder)]`; `<br>` breaks a label. Edges `-->`, `---`, `-.->`, `-.-` and `==>`, chained (`A --> B --> C`), with a label as `-->|text|` or `-- text -->`. One level of `subgraph Title … end` (also `subgraph id [Title]`), drawn as a dashed box with its title. `%%` comments and `;` are understood; `classDef`, `class`, `style`, `linkStyle`, `click` and `direction` are ignored.
- *Sequence diagrams:* `sequenceDiagram`, `participant X` / `actor X` (optionally `as Name`), messages `->>`, `-->>`, `->`, `-->`, `-)`, `--)`, `-x`, `--x` with `: text`, a message to oneself, `Note over A,B:` / `Note right of A:` / `Note left of A:`, and `loop`, `opt`, `alt … else`, `par … and`, `critical`, `break` frames, nested. `autonumber`, `activate` and `deactivate` are ignored.
- *Layout.* A flowchart is layered: a node's rank is the longest path to it (an edge that closes a cycle does not count), nodes of a rank are ordered by subgraph and then under the nodes that lead to them, and each subgraph has its own band, as broad as its broadest rank, so two subgraphs never overlap. Nodes sit on half pixels and have even widths, so 1px outlines and the lines out of a node's centre land on the pixel grid. A forward edge goes straight out, turns square with rounded corners 24px past its node (every edge out of one node turns on that same line, so a fan-out reads as a tree), and goes straight into its target; it stops inside its arrowhead, whose tip touches the target's outline. Its label sits beside its last leg (above it, left to right), with no mask. An edge that goes back is a square path with rounded corners, round everything between its ends. Text is measured from a table of average glyph widths, not a font, so the output is the same on every machine.
- *Ink.* The SVG has classes only (`d-node`, `d-label`, `d-edge`, `d-dashed`, `d-thick`, `d-head`, `d-mask`, `d-edge-label`, `d-group`, `d-group-label`, `d-life`, `d-note`, `d-frame`, `d-frame-label`): no `style`, no colour, no font. In a node, the first line of a label is its name and lines after a `<br>` are details (`d-sub`). `site.css` draws nodes on a solid fill with a firmer outline than `--line-strong`, names in `--text` (14px, 500), details in `--text-2` (13px, 400), edges and heads in one ink a step brighter than `--text-3`, edge labels in `--text-2` (12px). Strokes are `non-scaling-stroke`, so they stay 1px when a diagram is scaled to the column. No colour. It follows the theme like the text does.
- *Size.* Wider than the column, a diagram is scaled down to fit. A flowchart wider than 304px (the column of a 360px phone) is drawn twice in its figure, `svg.d-wide` and `svg.d-narrow`, and `site.css` shows the second under 640px. A sequence diagram has one drawing, which keeps its size and scrolls inside its figure there.
- *On a phone.* The narrow drawing is one column of nodes, whichever way the flowchart runs, each branch followed to its end before the next begins, long labels broken to fit. An edge to the next node goes straight down. Any other runs in a lane beside the column, on the left going down and on the right going back up; the edges out of one node share its lane, with their labels over their last leg, or over the node when the leg is too short. A subgraph's nodes stay together in its box, which is as wide as the drawing.
- *Alternative.* `aria-label` lists what the diagram says: `Flowchart: A to B (label); …` or `Sequence diagram: A to B: text; …`.
- *Anything else* (another diagram type, `RL`/`BT`, `&`, a nested subgraph, a line that does not parse) and the block stays a code block, so a typo is visible. The Markdown twin keeps the source.

`Site.Markdown` takes a `stats` or `mermaid` block that parses out of the document before it is rendered and leaves a paragraph holding one private-use marker (U+E000) in its place; the block's HTML goes back in where the marker comes out. The renderer never sees that HTML, so `unsafe: false` covers everything an author writes, and every label is escaped by the code that builds the block.

**Stat callouts.** A fenced code block with the info string `stats` is a row of big numbers, one `value | label` per line:

````
```stats
91% | only read or react
0%  | chose "I comment"
82  | respondents
```
````

`Site.Markdown` turns the block into `<dl class="stats"><div><dt>91%</dt><dd>only read or react</dd></div>…</dl>`. Values and labels are trimmed, split at the first `|`, and HTML-escaped (a `<script>` in a label is text, never markup). If any non-blank line has no `|`, or an empty value or label, or the block is empty, the whole block stays a plain code block, so a typo is visible instead of silently dropped. Only the exact info string `stats` counts. In `site.css`, `.stats` is a grid of `repeat(auto-fit, minmax(136px, 1fr))`: up to four columns in the reading column, two on a phone (an odd last item takes the full row). Each cell has a `--line` hairline on top, the `dl` one underneath. The value (`dt`) is Inter 600 at `clamp(36px, 28px + 1.6vw, 44px)`, -0.03em, line-height 1. The label (`dd`) is 14px in `--text-2`.

**Slugs.** Every entry lives at `/<slug>/`, so a slug may be used once across **all** types: an essay and a note cannot share one. A skipped draft does not count. Some slugs are reserved because `/<slug>/` would collide with a site path or be taken over by a legacy redirect: `assets`, `404`, `404.html`, `home`, `index`, `index.html`, `llms`, `llms.txt`, `og`, `robots.txt`, `feed.xml`, `sitemap.xml`, `_headers`, `_redirects`, `blog`, `projects` and `resume` (`Site.Config.reserved_slugs/0`; the last three come from the redirects in §4).

The build fails loudly on a missing required field, a bad date, a field of the wrong type, a duplicate slug (naming every file that uses it, for example `essays/same.md, notes/same.md`), or a reserved slug (naming the file).

## 6. The timeline

Entries are essays, notes, and projects, and the timeline on the home is the only list. Sort by date desc, then type (essay, project, note), then title asc (`Site.Log`). Drafts never appear unless the build asks for them.

- **Row** (`Site.Log.row/1`): the title; the summary (`summary`, else `description`; shown under the title, and left out when there is neither); the date as `datetime` (`2026-10-29`), as shown (`29 Oct`), its month (`2026-10`) and its year; and where it goes: `/<slug>/`, or for a project with a `link`, that link and what a screen reader hears after the title (` (on GitHub)` when the host is `github.com`, else ` (external)`). Rows are numbered from 1 (`data-row`).
- **Years:** `Site.Log.years/1` groups the rows where the year changes. Each year is a `p.year` label (aria-hidden) and its own `ol.feed`; every date also carries its year for a screen reader.
- **Markup:**

```html
<section class="timeline" id="feed" aria-labelledby="feed-label">
  <h2 class="visually-hidden" id="feed-label">Entries, newest first</h2>
  <p class="year" aria-hidden="true">2026</p>
  <div class="tl">
    <ol class="feed">
      <li class="entry-row" data-row="1" data-month="2026-10">
        <a class="entry" href="/build-the-small-tool/">
          <span class="entry-title">Build the small tool</span>
          <span class="entry-summary">A Slack agent in three days, not a vendor.</span>
        </a>
        <time class="entry-date" datetime="2026-10-29">29 Oct<span class="visually-hidden"> 2026</span></time>
      </li>
      <li class="entry-row" data-row="2" data-month="2026-09">
        <a class="entry" href="https://github.com/y0anfa/rhino" rel="noopener">
          <span class="entry-title">rhino<span class="entry-out" aria-hidden="true">↗</span><span class="visually-hidden"> (on GitHub)</span></span>
          <span class="entry-summary">Workflows as code. A mini Airflow in Go.</span>
          …
```

- An empty timeline is `<p class="empty">Nothing here yet.</p>`.

## 7. Layout and pages

**Global shell**
- `<html lang="en">`, `<body data-page="home|essay|note|project|404">`, then one skip link: `Skip to the entries` (`#feed`) on the home, `Skip to the content` (`#main`) elsewhere. Each page template writes the rest. There is no nav, no site header and no site footer.
- `<head>`: `<title>` is `<Page> — Yoan Faure` (home: `Yoan Faure — Security engineer at Riot`); meta description, `color-scheme` `dark light`, canonical, `og:title/description/url/type`, `og:image` with its width, height and alt, and `twitter:card` (`summary_large_image`; the 404 has no image and keeps `summary`; §4), the favicon, and a preload for `/assets/fonts/InterVariable.woff2` (with `crossorigin`). Every page points at the feed (§4), and an entry page also has `<link rel="alternate" type="text/markdown" href="/<slug>.md">`. An essay or a note adds `article:published_time`, `<meta name="author">` and one `<script type="application/ld+json">` (`Site.StructuredData`): a schema.org `BlogPosting` with the title, description, date, address, share image and author (name, position, company, LinkedIn and GitHub). A project has none of the three. Nothing is loaded from another origin: no Google Fonts, no preconnect.
- Two inline scripts: `head.js` (applies `localStorage.theme`, `light` or `dark`, to `data-theme` before the first paint, and nothing else) and `<script type="speculationrules">` (the constant in `Site.Speculation`: prerender same-origin page links, `href_matches: "/*"`, with `eagerness: "moderate"`, except `/*.md`, `/llms.txt`, `/assets/*` and `rel~=nofollow`). The CSP allows both by sha256 (§11).
- One stylesheet, `/assets/css/site.css`. Then `<script defer blocking="render" src="/assets/js/site.js">`, render-blocking so its `pagereveal` listener and the `js` class exist before the first frame, and `favicon.js` (plus `404.js` on the 404 and `radar.js` on the home) as plain `defer` scripts.
- **Favicon.** `assets/favicon.svg` is the mark: a 32×32 square of the dark page colour with the timeline's line and one filled mark on it (a `--text` dot with a ring of the page colour). `assets/favicon-sleep.svg` is the same square with the mark emptied to a grey ring. `favicon.js` swaps the `link[rel=icon]` href to the sleeping one when the tab becomes hidden (`visibilitychange`) and back when it is visible.
- **The line on an entry.** `body::before` on every page but the home is a fixed 1px `--hair` rule in the margin of the reading column (`left: calc(50% - 317px)`; `13px` under 700px, where the bar and the column take a 40px left padding). It is part of the root image, so it stays put during a transition.

**Home** (`home.html.eex`)

```html
<div class="corner"> a.corner-link GitHub · a.corner-link LinkedIn · the theme toggle </div>
<main id="main" class="stage">
  <section class="identity" aria-labelledby="name">
    <h1 class="name" id="name">Yoan Faure</h1>
    <p class="role">Security engineer at <a class="text-link" href="https://riot.ai" rel="noopener">Riot</a></p>
  </section>
  <section class="timeline" id="feed"> … (§6) </section>
</main>
<svg class="line" aria-hidden="true"><path pathLength="1"/></svg>
```

- **Layout.** `.stage` is one column, 540px plus gutters, centred, as tall as the viewport, its content centred. `--axis` (96px) is where the line runs in it: dates to its left (right-aligned, 13px, tabular, `--text-2`), words to its right, 26px from it. Under 640px `--axis` is `-26px`: the line takes the left margin (30px from the edge), the year and the dates stand over the titles, and the content starts from the top.
- **Rows.** The name (`.identity`) and every entry (`.entry-row`) are rows of the same shape. The name and the titles are one size: 20px, line-height 28px, -0.017em; the name is 600, a title 500. The position is 15px in `--text-2`, 3px under the name; a summary (`.entry-summary`) is the same, 2px under its title and inside its link, its lines balanced where it wraps. The name's row has 72px under it, an entry 40px. An entry is a link of at least 44px. A project that leaves the site carries a small `↗` (aria-hidden) that leans toward where it goes on hover and focus, and a visually hidden ` (on GitHub)`.
- **Marks.** Each row's `::before` is its mark on the line: a 7px ring (`--bg` inside, a border of `--text-2` at 70%), with a 3px `--bg` halo that cuts the line around it. The name's mark is filled with `--text`; so is the mark of the entry under the pointer or the keyboard focus (`:has(.entry:focus-visible)`). Nothing else changes on hover.
- **The line** (`site.js`, home only). The `svg.line` is fixed over the whole window, behind the content; its one path is drawn at the axis, on the pixel grid, in `--hair`. It is still. When a mouse comes within 64px of it, the points of the line within about 84px above and below lean toward the pointer, most (about 6px) at a third of that reach and not at all when the pointer is on the line, so crossing it is one smooth pass; they follow with a 130ms time constant and never overshoot. Each row gets `--lean`, the line's lean at its mark's height, and the mark is translated by it, so it stays on the line; the words never move. A finger does nothing to it. Everything is written through the CSSOM once a frame at most, and only while the line moves.
- **Without script** the path has nothing to draw: `.stage::before`, a fixed 1px `--hair` rule at the same place, stands in for it (hidden under `.js`).
- **The entrance.** On a fresh load only (not when a transition brings the home back), `site.js` adds `.intro`: the line is drawn from the top in 600ms, and each mark appears, with its words, as the line reaches it (`--at`, its moment, from `site.js`). The words do not fade in: they glitch in (`@keyframes glitch`, 400ms, `step-end`, CSS only): they jump at most 5px sideways, show as a band or with a band missing (`clip-path`), throw a grey ghost of themselves to one side (a `text-shadow` without blur, in `--text-3` or `--hair`), then settle. The year label only fades. The last entry has settled within a second: the words are hidden until their moment, so a longer entrance is a slower page.
- **The name's mark, pressed five times** (`site.js`, unannounced). Five presses (`pointerdown`, primary button) within 12px of the centre of the name's mark (24px for a finger, `pointerType` `touch`: as far as the name's first letter), each at most 600ms after the one before, play the entrance again: `.intro` is taken off, a reflow is forced, every row gets its `--at` again, and `.intro` is put back, so the line is drawn from the top and the words glitch in. A press anywhere else starts the count over. It also works on a home that a transition brought back, which never had its entrance. Under reduced motion it does nothing. The mark is a pseudo-element, so the press is placed by its coordinates; a `mousedown` there with `detail` above 1 is prevented, so the repeated press does not select the name. Nothing on the page says any of this, and the pointer does not change.
- **The scope** (`radar.js`, home only, unannounced). Holding the name's mark (a primary `pointerdown` within 12px of its centre, kept there) for 1500ms opens a radar scope over the page. Nothing shows for the first 250ms, so a plain press, and the five presses above, look as they did; then a ring grows round the mark and an arc fills round it. Letting go or moving off the mark ends the hold. A finger gets more room: 24px to land in, 40px to wander in during the hold, and a larger ring (28 to 40px) that shows round the fingertip. While a finger holds, `touchstart` is prevented (a non-passive listener), so its first tremor does not start a scroll, which would cancel the pointer, and no selection handles or system menu come up.
  - *The page.* The script adds one `canvas.radar` (aria-hidden) to the body, fixed over the window, and `radar-on` to the root: the stage, the corner and the line fade to 5% and are `inert`; the canvas takes the pointer (a crosshair) only then. The markup carries no canvas and no trace of it.
  - *The scope.* It opens from the mark to the middle of the window in 520ms: three rings, a centre dot, and a beam that turns once in 2.6s, with a fading wake. Drawn in the page's ink only (`--text`, `--text-2`, `--text-3`, `--hair`), resolved for the theme in use by putting each on the canvas's `color` through the CSSOM and reading it back (a custom property reads back as `light-dark(…)`, which a canvas cannot paint with).
  - *The game.* Contacts come in from the rim toward the centre. A contact shows only when the beam passes over it, as a dot where it was then, and the dot fades in 2.2s: the echo is always a little out of date. A press sends a pulse (a tenth of the scope's radius, 26px at least and 44px at most; one every 320ms) that takes out every contact really within it now, wherever its echo is. A contact that reaches the centre costs a ring, from the rim inward. It gets harder with the count, up to 40: contacts come faster and more often and start to curve, and the beam turns faster (1.7s).
  - *The count.* Under the scope, 13px in `--text`; the best so far beside it in `--text-3` once there is one (`localStorage.radar`). No words.
  - *The end.* With no ring left the beam stops, the contacts show where they really were, a new best flickers, and after 1.7s the scope folds back into the mark and the page returns. Escape folds it at any time. Leaving the page removes it.
  - Never under reduced motion. Without script, or without a 2D canvas, nothing happens.
- **The flicker.** The same glitch, smaller, when the pointer or the keyboard reaches an entry's link (`.entry:is(:hover, :focus-visible) .entry-title`, `@keyframes flicker`, 280ms, `step-end`): the title jumps at most 3px, shows as a band, throws a grey ghost, and is itself again. Once on arriving, never on leaving; only where there is a pointer to hover with, and never under reduced motion. During a navigation the animation is off, so the title that grows into the heading is captured whole.
- **The GitHub and LinkedIn links.** The code and the site's one contact, in that order, in the home's corner only (an entry's author line links LinkedIn in words): each a 16px monochrome glyph in the same 36px square as the toggle, just before it (`Site.Config.github/0`, `linkedin/0`), muted (`--text-2`) and brightened on hover. Named `GitHub` and `LinkedIn` for screen readers (`aria-label`, the glyph aria-hidden), `rel="me noopener"`. They show without script.
- **The theme toggle.** A 36px button with a sun and a moon (aria-hidden SVGs); the icon shows the theme a click switches to, and `site.js` labels it `Switch to light theme` or `Switch to dark theme`. Choosing what the system prefers forgets the choice (`localStorage.theme` removed), so the page follows the system again. The switch is one 280ms cross-fade (a view transition of type `theme`), at once under reduced motion or without view transitions. Without script the toggle is hidden.

**Entries** (`article.html.eex`, `project.html.eex`)

```html
<header class="bar"> a.back "Yoan Faure" + kbd "Esc" · the theme toggle </header>
<main id="main" class="article">
  <article>
    <p class="meta"><time datetime="2026-10-29">29 Oct 2026</time> · <span>2 min read</span></p>
    <h1>Build the small tool</h1>
    <div class="prose"> the body </div>
    <aside class="read-on" aria-label="Author and next entry"> p.author · a.next </aside>
    <footer class="article-end"> a.back "All entries" · p.entry-links </footer>
  </article>
</main>
```

- **The bar.** 68px, as wide as 1200px plus gutters: the back link (a chevron, the name, and an `Esc` key hint shown only with a fine pointer) on the left, the toggle on the right.
- **The column.** One centred reading measure, 580px plus gutters. The meta line is the full date and, but for a project, the reading time, 14px in `--text-2`; its `::before` is the entry's mark, a 7px `--text` dot on the line in the margin. The h1 is `clamp(34px, 6.4vw, 54px)`, 600, -0.04em, line-height 1.04, as wide as its text. The text starts 40px under a `--line` rule: 17px, line-height 1.7, `--text-prose`, paragraphs 1.15em apart, h2 22px 600 with 2.3em above. Lists have `--text-3` markers; inline code and code blocks are JetBrains Mono on a faint card with a `--line` border; tables are ruled with `--line`; footnotes are 14px under a rule; heading anchors show a `#` on hover.
- **A project** adds its tagline under the h1 (`p.lede`, 19px, `--text-2`) and a quiet line of facts (`p.facts`: status · stack · link, 14px, `--text-3`).
- **The reading time** (`Site.View.reading_minutes/1`) is the words of the body at 230 a minute, rounded, never under one. Fenced blocks (code, diagrams, stats) do not count.
- **Read on** (`_read_on.html.eex`), 64px under the text. First the author line, 15px in `--text-2`: `Written by Yoan Faure, security engineer at Riot. Find me on LinkedIn.`, with Riot and LinkedIn linked. Then, 40px under it, the next read: `Read next` (13px, `--text-2`), the title (20px, 500) and the summary (15px, `--text-2`), all one link. It is the next older essay or note; after the oldest one comes the newest, so a page always leads on (`Site.View.next_read/2`). A project is never the next read, but its page has one. It is drawn as a row of the timeline: a ring on the line in the margin, level with the title, that fills on hover and focus.
- **The end.** 64px under that, on a `--line` rule: `All entries` (back home) on the left, and on the right, 13px and quiet, `Markdown` (the twin, `/<slug>.md`) and `Ask Claude ↗` (`https://claude.ai/new?q=<prompt>`, `rel="noopener"`, same tab). The separator and the arrow are aria-hidden. The prompt is `Read https://yoanfaure.com/<slug>/ by Yoan Faure, a security engineer. Using only what is on that page, summarize the main argument in a few sentences, then tell me where you would push back.`; for a project the end is `summarize what the project does and why, then suggest one improvement.` It is URI-encoded (everything but unreserved characters, so a space is `%20`) in `Site.View.ask_url/1`, then HTML-escaped by the template.
- There is no site footer on an entry either: no email, no build hash.

**404** (`404.html.eex`): the bar (without the `Esc` hint), then in the reading column a meta line `404`, the h1 `Not found`, `There is no page at <span data-path>this address</span>.` (`404.js` puts `location.pathname` in it via `textContent`), and the `All entries` link.

- **The broken line.** An entry has its mark on the line; the 404 has none, and the line breaks into dashes there. `.not-found .meta::before` is not a dot but a 7×60px patch of `--bg` over the line, centred on the meta line, with the line drawn again inside it as dashes (a `repeating-linear-gradient` of `--hair`, 4px on and 4px off, 1px wide, exactly where the line runs, a gap at both ends). So the line is solid, goes to seven dashes as it passes the `404`, and is solid again; there is no mark. It scrolls with the page, like a mark.
- **The heading never quite settles.** `.not-found h1` runs `@keyframes stutter` (6s, `step-end`, infinite, after 1200ms): two beats in each six seconds, one single step at 38% and one of four steps from 90%, each step 60ms; the rest of the time the heading is whole. The steps are the home's flicker at the heading's size: at most 4px sideways, a band (`clip-path`), a grey ghost (`--text-3` or `--hair`). Only inside `prefers-reduced-motion: no-preference`.

**Back home from an entry.** On an entry page (`data-page` is `essay`, `note` or `project`), a click on the side margins, Escape, and both back links (`[data-home]`) go back home. All in `site.js`:

- *Where.* The margin is the `body` (or `html`) itself: the bar and the column are its children. The press (`pointerdown`, primary button) and the click must both be on the margin, so the end of a text selection that began on the text does not count. Links, buttons, a text selection, a click with a modifier key or a non-primary button, and a coarse pointer are all left alone. The back links take a plain primary click only.
- *Which way.* If the page before this one in the session history, past any `#hash` hops on this page, is the home (`navigation.entries()`), it steps back to it with `history.go(-n)`, so the home keeps its scroll position and the back transition plays. Otherwise it opens `/`. Without the Navigation API it uses `document.referrer` and `history.length`, and a `#hash` on the page sends it to `/`.
- *Escape.* The same, unless it has a modifier, comes from a form field or `contenteditable`, was prevented, or is part of an input method. A handled Escape is prevented: otherwise the same press reaches Chrome's own Escape (stop loading), which aborts the trip home just started.
- *Affordance.* Inside `@media (pointer: fine)`, entry pages have `cursor: zoom-out` on the body and `cursor: auto` on the skip link, the bar and `main`. The home and the 404 are not touched.

**Transitions.** Cross-document view transitions. The motion is CSS (`site.css`); `site.js` says which way a navigation goes and which element is the shared title.

- *Opt-in.* `@view-transition { navigation: auto; }` inside `prefers-reduced-motion: no-preference`, and `navigation: none` inside `reduce`. A browser without support navigates at once.
- *Direction.* On `pageswap` (old page) and `pagereveal` (new page; also for a page restored from the back/forward cache or activated from a prerender, so the speculation rules still transition), `site.js` types the transition from the two URLs (`navigation.activation`): `forward` for home to an entry, `back` for an entry to the home, whatever started it. The old page also gets `leaving`, the new page `arriving`. Every other navigation gets no type and the browser's own cross-fade.
- *Names.* Only the page that arrives names its content: `home-name` (`.identity`) and `home-year` (`.timeline`) on the home, `entry-body` (`.article`) on an entry. The old page names nothing, so it is never cut into tall pictures (a long essay named as one picture can come out as a white frame). The line, the corner and the bar stay in the root images.
- *The shared title.* At most one element per page carries `view-transition-name: entry-title`, written through the CSSOM. Going in, `pageswap` names the clicked entry's `.entry-title` and `pagereveal` names the h1. Coming back, `pageswap` names the h1 and `pagereveal` finds the entry we came from, scrolls it into view (`block: "nearest"`, unless the URL has a hash) and names it. A title not fully on screen is not named, and the other side then treats its title as ordinary content (`:only-child`). Names are cleared when `viewTransition.finished` settles, when `pageswap` starts, and when a page is restored from the cache.
- *Timing,* in tokens on `:root`: `--vt-enter: 480ms` with `cubic-bezier(0.2, 0, 0, 1)`, `--vt-exit: 160ms` with `cubic-bezier(0.3, 0, 0.8, 0.15)`, `--vt-stagger: 60ms`. New content uses `vt-in` (12px lower and transparent to its place); old content only fades. The new root fades in over the old one in `--vt-exit`. Back home, the timeline arrives a beat after the name. The title's two pictures fill their group and scale from its top left corner (`object-fit: contain`): going in, the row fades out in the first quarter and the heading fades in as that ends; coming back, the mirror image. The arriving h1 carries a halo of the page colour while it crosses the fading content.
- *White frames.* `html` and `::view-transition` have the page colour, as does the root group during a navigation; every arriving image is `opacity: 0` in its rule until its animation runs; no `plus-lighter`.
- *Skipped transitions.* A browser skips a view transition when the page is hidden or not composited, and cancels it when two elements share a name. `site.js` handles the promises of every transition it is handed, never throws or logs, and clears its names whatever the outcome. (In a page that is not composited at all, Chrome can skip the arriving transition before the page sees it and log the skip itself; the design sample does the same.)

## 8. Visual system

```css
/* light-dark(light, dark) on :root */
--bg:         #f4f4f1  #0e0f12     --text:       #141518  #ecebe8
--text-prose: #2a2d34  #cfd0d3     --text-2:     #595c62  #9c9fa6
--text-3:     #62666f  #80848d     --hair:       #d6d6d1  #292b31
--line:       rgb(20 22 28 / .09)  rgb(255 255 255 / .07)
--line-strong rgb(20 22 28 / .18)  rgb(255 255 255 / .15)
```

Plus `--hover` and `--card`, both `light-dark()` pairs. `--focus` is the same pair as `--text`. There is no accent colour: `--hair` is the line, `--text-2` is every secondary text (dates, the position, meta), `--text-3` the smallest marks and arrows.

- **Theming:** `:root` has `color-scheme: dark light`, so with no `data-theme` the system decides; `[data-theme=light|dark]` sets `color-scheme` and every `light-dark()` follows. There is one palette, no second set under a media query.
- **Fonts:** Inter as a variable font (`InterVariable.woff2`, `InterVariable-Italic.woff2`, `font-weight: 400 600`) with `font-optical-sizing: auto`, and JetBrains Mono 400 only for `code` and `pre`. All `font-display: swap`, all self-hosted with their OFL licences in `assets/fonts/`. The files are subsets: Latin, common punctuation, arrows and a few signs (box drawing too in the mono), and only the weights in use. A test checks that the content stays inside them; README has the ranges and the command.

  ```css
  --font: "Inter", ui-sans-serif, system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
  --mono: "JetBrains Mono", ui-monospace, "SF Mono", Menlo, monospace;
  ```

- **Sizes** are in px, as designed: body 16px, line-height 1.6; the text of an entry 17px, line-height 1.7. Weights are 400, 500 (UI and timeline titles) and 600 (name, headings).
- **Links:** `color: inherit`; in text, a 1px underline at 40% of the colour, 0.22em offset, that takes the full colour on hover. Focus-visible is a 2px solid outline in `--focus`, 3px off (2px on an entry). Selection is the text colour at 16%.
- **Contrast:** every text colour (`--text`, `--text-prose`, `--text-2`, `--text-3`) keeps at least 4.5:1 on `--bg` in both themes, `--text` at least 7:1. A test checks the pairs.
- **Layout guards:** no horizontal scroll down to 360px: code blocks scroll inside their box, headings and table cells break long words, the entry's negative margins stay inside the gutter.

## 9. Accessibility and reduced motion

- Every page has a skip link, one h1, and landmarks (`main`; on entries a `header` bar and the article's `footer`). The timeline is an ordered list under a visually hidden h2; years are aria-hidden and every date carries its year for a screen reader.
- Keyboard: Tab reaches the GitHub and LinkedIn links, the toggle, the company link and every entry; focus is always visible and fills an entry's mark exactly like hover. Escape goes back home from an entry.
- Decorative things are aria-hidden: the line, the toggle's icons, the GitHub and LinkedIn glyphs, the arrows, the separators and the `Esc` hint.
- **Reduced motion:** no lean (the line is drawn and stays still), no entrance (the name's mark replays nothing and opens no scope), no stutter on the 404's heading, no navigation transition, no theme cross-fade, the arrows do not lean, and every remaining animation and transition is cut to 0.01ms.
- **Without script:** the name, the position, the timeline and every entry read and link as normal; a plain rule stands in for the line; the theme toggle (which needs script) is not shown.

**Removed with the redesigns:** the ASCII topographic field (`field.js`, its canvas and CSS, and later its playground in `lab/`), the git-log list and its commit hashes, the beige palette, `theme.js` and `transitions.js` (both in `site.js` now), the site header and footer, the home intro text, the terminal 404; then the lamp (the glow at the top of the page, the pointer's light, the scan line and its bead, the lit copy of the name, the decrypt), the amber accent, the two-column poster and its large name, and the date tints. The summaries on the home went with them, and came back in December 2026.

## 10. Build (Elixir)

- **Mix project `:site`.** Deps pinned in `mix.lock`:
  - `mdex`, `yaml_elixir` and `resvg` (runtime). `resvg` is a Rust NIF with precompiled binaries (macOS arm64, Linux x86_64 GNU), fetched on first compile like MDEx's; it rasterises the share images (§4) and pins `rustler_precompiled` to 0.8.x;
  - `bandit` and `plug`, `only: :dev`, for the dev server.
  - fifteen `lumis_wasm_*` packages (runtime): one tree-sitter parser per language a code block may be highlighted in (§5). They are WebAssembly modules, compiled on first use and cached under `_build`; nothing is downloaded at build time.
  - Nothing else.
- **`config/config.exs`** holds one line, `config :mdex_native, syntax_highlighter: :lumis`, which selects the precompiled MDEx NIF that carries the highlighter.
- **`mix site.build [--drafts] [--content DIR] [--out DIR]`:**
  1. Clean the output.
  2. Load and validate content.
  3. Render the EEx templates. **EEx does not escape:** every interpolated string goes through `Site.HTML.escape/1`, and only rendered Markdown is inserted raw. The build does not read git.
  4. Copy `assets/` to `dist/assets/` as is (no fingerprinting).
  5. Inline `assets/js/head.js` (trimmed) into `<head>` and compute its `sha256-…` for the CSP. Compute the `sha256-…` of the speculation rules (`Site.Speculation.rules/0`) too.
  6. Write `_headers` (§11), `_redirects` (§4), `robots.txt`, `sitemap.xml`, `feed.xml`, `security.txt` (§4), `404.html`, the Markdown twin of every entry, `llms.txt` and the share images in `og/` (§4).
- **Deterministic:** no build timestamps; sorted iteration everywhere; identical output for identical sources and env.
- **`mix site.verify`:** builds twice into temporary dirs, compares a SHA-256 over every file path and content, fails on mismatch, and prints the tree hash.
- **`mix site.serve [--port 4000]`:** builds, serves `dist/` with Bandit and Plug, and applies the headers parsed from `dist/_headers`, so CSP violations show up locally exactly as in production. It polls `content/`, `templates/`, `assets/` and `lib/` mtimes every second and rebuilds on change (no file_system dep). Missing paths serve `404.html` with status 404, and `/x/` serves `/x/index.html`.
- **Tests:** frontmatter parsing and validation (the `summary` field too), flat URLs, slugs (global uniqueness and reserved slugs), `_redirects`, escaping, timeline order, rows and years, no nav, no footer and no list pages, the home markup (name, position, timeline structure, the summaries, the two links in the corner, the external project link and its label, no drafts, the line), the entry, project and 404 markup, the CSS invariants (the palette and its contrast, no accent, the fonts, focus, the line and its marks, the 404's broken line and its stutter, reduced-motion guards, no trace of the old designs), `security.txt` (its fields, its place, its type, and that it has not expired), CSP hashes (head.js and the speculation rules) and no inline style, the Markdown twins and `llms.txt`, the entry links and their escaping, the reading time, the author line, the next read, the feed and the sitemap (well-formed, complete, in order), the structured data, the favicon pair and its script, the share images (size, palette, no metadata chunks, determinism, text wrapping, meta tags), the `stats` callouts, highlighted code (classes, every language's parser, plain text otherwise), callouts, diagrams (`Site.Diagram`: both kinds, every shape and edge, subgraphs, return edges, the phone drawing, escaping, classes only and a rule for each, what it refuses), the page transitions in CSS, and `site.js` run under node with stubs when `node` is installed (direction and names, the margins, Escape and the back links, the theme toggle, the entrance, the five presses on the name's mark), the scope (`radar.js` under node: the hold, the pulse against the echo, the three rings, the best score, Escape; its canvas rules; the home alone loads it), and a determinism smoke test, all using `test/fixtures/content`.

## 11. Security headers (`dist/_headers`)

```
/*
  Content-Security-Policy: default-src 'none'; script-src 'self' '<head.js sha256>' '<speculation rules sha256>' https://static.cloudflareinsights.com; style-src 'self'; img-src 'self'; font-src 'self'; connect-src 'self' https://cloudflareinsights.com; manifest-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'; upgrade-insecure-requests
  Strict-Transport-Security: max-age=63072000; includeSubDomains
  X-Content-Type-Options: nosniff
  X-Frame-Options: DENY
  Referrer-Policy: strict-origin-when-cross-origin
  Permissions-Policy: accelerometer=(), camera=(), geolocation=(), gyroscope=(), magnetometer=(), microphone=(), payment=(), usb=()
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Resource-Policy: same-origin
/*.md
  Content-Type: text/markdown; charset=utf-8
/llms.txt
  Content-Type: text/plain; charset=utf-8
/feed.xml
  Content-Type: application/rss+xml; charset=utf-8
/.well-known/security.txt
  Content-Type: text/plain; charset=utf-8
/assets/fonts/*
  Cache-Control: public, max-age=31536000, immutable
```

**Two inline scripts, two hashes.** `script-src` carries exactly two `sha256-…` sources: `assets/js/head.js` and the Speculation Rules (`<script type="speculationrules">`, §7). The build hashes the exact text of each, so the same JSON always gives the same hash, and `'inline-speculation-rules'` is not used. A change to either script changes its hash in the same build. The JSON-LD of an essay or a note (§7) sits in a script tag too, but it is data: the browser never runs it, so the CSP does not apply to it and it has no hash. Every `<` in it is written `\u003c`, so no title can close the tag.

**Content-Type.** The Cloudflare Workers static assets docs say the defaults it sends, `Content-Type` included, can be overridden by a `_headers` rule ("Headers defined in the `_headers` file override what Cloudflare ordinarily sends"), so the `.md`, `llms.txt`, `feed.xml` and `security.txt` rules pin the types (RFC 9116 asks for `text/plain; charset=utf-8`). `mix site.serve` applies them too, and falls back to the file extension's type for everything else. If a deploy ever shows a duplicated or wrong `Content-Type`, delete those rules and Cloudflare's own types apply.

The two Cloudflare hosts are always in the CSP, because Web Analytics runs on automatic setup: Cloudflare injects `<script defer src="https://static.cloudflareinsights.com/beacon.min.js" data-cf-beacon='{"token":"…"}'></script>` into the HTML at the edge. The build never writes that tag, so no built page contains `beacon.min.js` or `data-cf-beacon`.
The `/assets/fonts/*` rule covers every font file, so it lists no filenames. `dist/_redirects` (§4) sits next to `_headers`; Cloudflare reads both from the assets directory, and the build writes both.
`radar.js` needs none either: it is a same-origin script, a canvas is not an inline style, and the one style it writes (`color`, to resolve the palette) goes through the CSSOM. `site.js` needs no CSP change: it is a same-origin script, and everything it positions or names (the line's path, each row's lean and moment, the transition names) is written through the CSSOM (`style.setProperty`), never as an inline style attribute, so `style-src` stays `'self'`. Fonts are self-hosted, so `font-src` and `style-src` stay `'self'`.
**Never** use inline `style=""` attributes, inline `<style>`, inline event handlers, or any inline script other than head.js and the speculation rules (the JSON-LD is data, not a script).

## 12. Hosting and deploy

- **`wrangler.jsonc`:** an assets-only Worker named `yoanfaure` with `assets.directory: ./dist`, `not_found_handling: "404-page"` and `html_handling: "auto-trailing-slash"`. `yoanfaure.com` is its custom domain (`routes`), so Cloudflare owns the apex record and certificate.
- **`redirect/`:** a script Worker named `yoanfau-re` (the old site Worker's name, so `yoanfau.re` stays attached) with custom domains `yoanfau.re` and `www.yoanfaure.com`. It answers every request with a 301 to the same path and query on `https://yoanfaure.com`, plus HSTS. Old Hugo paths then resolve through the site's `_redirects`. `www.yoanfau.re` reaches it through a Redirect Rule to the `yoanfau.re` apex.
- **`.github/workflows/deploy.yml`** runs on push to `main` and on `workflow_dispatch`, with least-privilege permissions. **Every third-party action is pinned to a full commit SHA** with a `# vX.Y.Z` comment.
  - The **build** job: checkout with `fetch-depth: 0` (left from the commit hashes the old log showed; the build no longer reads git), then `erlef/setup-beam` with `version-file: .tool-versions` and `version-type: strict`, a deps cache, `mix format --check-formatted`, `mix test`, `MIX_ENV=prod mix site.verify`, and `MIX_ENV=prod mix site.build`. It uploads `dist` with `include-hidden-files: true`: without it the artifact leaves out `dist/.well-known/`, and `security.txt` never reaches Cloudflare.
  - The **deploy** job (only on `main`) runs `cloudflare/wrangler-action` with secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`: the site first, then `deploy --config redirect/wrangler.jsonc`, so the old domain only redirects once the new one serves. The token must cover both zones.
- **Owner steps still open** (README, Domains): check that Email Address Obfuscation is off on `yoanfaure.com`; HSTS preload is optional. Mail for `@yoanfau.re` stays on OVH.

## 13. Launch content

All drafts are Yoan's to edit.

- **home.md:** the name, the description, and the intro used by `llms.txt`: the first paragraph, the career line `At Riot in Paris since 2025. Before: Worklife, Checkout.com.`, and the off-hours line.
- **essays/2026-03-28-threat-modeling-with-claude-code.md:** migrated verbatim from `archive/hugo`, summary `A Claude Code skill that runs STRIDE.` It is at `/threat-modeling-with-claude-code/`; its old URL `/blog/threat-modeling-with-claude-code/` is redirected.
- **essays/2026-11-13-policies-as-code.md:** security policies kept in git, summary `Security policies in git, built and shipped by CI.` It uses a `stats` row, a highlighted `yaml` block, one flowchart and one callout.
- **essays/2026-12-11-pr-security-review.md:** a security review built in-house, summary `An AI security review for $0.18 a pull request.` It uses a `stats` row and one flowchart.
- **notes/2026-10-29-build-the-small-tool.md:** summary `A Slack agent in three days, not a vendor.`
- **projects/rhino.md:** workflows as code, a mini Airflow in Go, summary `Workflows as code. A mini Airflow in Go.` On the home it links to `https://github.com/y0anfa/rhino`; its page stays at `/rhino/`, linked from *Build the small tool*.
- **Drafts** (`draft: true`): *Security should unleash*, *Security pays in more than one currency*, *AI is a teammate*, *Comms is the staff skill*.
- **Dropped at review:** the uses page and the cv page.

The public timeline therefore has five entries, all in 2026: one note, one project and three essays. Their `summary` lines are shown on the home.
