# yoanfaure.com

Personal site of Yoan Faure. A static site built by a small Elixir generator and served from Cloudflare Workers.

[SPEC.md](SPEC.md) is the contract for the site. If the code and the spec disagree, change one of them on purpose.

## Requirements

- Erlang and Elixir, as pinned in [.tool-versions](.tool-versions). CI reads the same file. Any version manager that reads `.tool-versions` (asdf, mise) will install them.
- Git is not needed to build: the build reads no commit information.

## Commands

```sh
mix deps.get       # fetch dependencies
mix site.serve     # build and serve at http://localhost:4000 (--port to change)
mix site.build     # write the site to dist/ (pages, assets, _headers, _redirects, robots.txt, .well-known/security.txt, <slug>.md twins, llms.txt, og/ share images)
mix site.verify    # build twice into temporary directories and compare; fails on any difference
mix test           # run the test suite
```

`mix site.build` also accepts `--drafts`, `--content DIR` and `--out DIR`.

The home is the name, the position and every entry on one faint timeline, at one size, in ink with no accent colour; the line leans a few pixels toward a mouse that comes close. Entries are one centred reading column with the same line in the margin. Dark first, with a light theme and a toggle.

Pages change with a calm, directional view transition: the clicked title lifts off the timeline into the entry's heading, and back. On an entry page a click on the side margins, or Escape, goes back home ([SPEC.md §7](SPEC.md#7-layout-and-pages), Transitions). All of it is in `assets/js/site.js`.

`mix site.serve` applies the headers from `dist/_headers`, so a Content Security Policy violation shows locally in the same way it does in production. It does not apply `dist/_redirects`: the old Hugo URLs only redirect on Cloudflare.

## Content

All words live in `content/`. The full model is in [SPEC.md §5](SPEC.md#5-content-model).

| Path | Holds |
|---|---|
| `content/home.md` | the home intro |
| `content/essays/*.md` | essays |
| `content/notes/*.md` | notes |
| `content/projects/*.md` | projects |

There is one timeline, on the home, and it lists every essay, note and project. The folder an entry lives in sets its type, which only orders the timeline and picks the project template; it is not shown. It does not set the URL: every entry lives at `/<slug>/`, for example `/threat-modeling-with-claude-code/` or `/rhino/`. The timeline shows a date, a title and one short line under it: the `summary:` of the frontmatter, or the description when there is none. Write a summary that fits on one line. A project with a `link` goes straight to it from the home; its own page is still built.

A slug is the filename without `.md` and without a leading `YYYY-MM-DD-` prefix. Dates come from the `date` field, not the filename. Slugs are unique across **all** types, so an essay and a note cannot share one. A few are reserved because they would collide with a site path or a legacy redirect: `assets`, `404`, `404.html`, `home`, `index`, `index.html`, `llms`, `llms.txt`, `og`, `robots.txt`, `feed.xml`, `sitemap.xml`, `_headers`, `_redirects`, `blog`, `projects` and `resume`.

Frontmatter sits between `---` lines.

- **essays, notes:** `title` and `date` (required, `YYYY-MM-DD`). `description` is optional and falls back to the first paragraph, cut to 160 characters. `draft: true` keeps the entry out of the build unless you run `mix site.build --drafts`.
- **projects:** `title`, `date`, `tagline` and `status` (required; `active`, `wip` or `archived`). `link` and `stack` are optional.
- **home.md:** `title` and `description` (required), `tagline` (optional).

Markdown uses GitHub-flavoured extensions: tables, strikethrough, autolinks, footnotes and heading ids. Raw HTML is not rendered. Type plain quotes, `--` and `...`: they come out as curly quotes, an en dash and an ellipsis, except in code.

- **Code** is highlighted at build time, in greys only. Name the language on the fence: `bash` (or `sh`), `diff`, `dockerfile`, `elixir`, `go`, `hcl`, `javascript`, `json`, `python`, `rust`, `sql`, `toml`, `typescript` or `yaml`. Any other language is shown as plain text; to add one, add its `lumis_wasm_<language>` package to `mix.exs`.
- **Callouts** are GitHub alerts: a quote that starts with `> [!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]` or `[!CAUTION]`. Words after the tag replace the title.
- **Diagrams** are fenced blocks tagged `mermaid`, drawn at build time as inline SVG in the page's greys. Two kinds work: flowcharts (`graph TD` or `flowchart LR`, the usual node shapes, labelled arrows, one level of `subgraph`) and sequence diagrams (`sequenceDiagram`, participants, messages, notes, `loop`/`opt`/`alt`/`par` frames). Anything else stays a code block, so you see it did not parse. [SPEC.md §5](SPEC.md#5-content-model) lists the exact syntax. On a phone, a flowchart too wide for the screen is shown as one column of nodes, drawn from the same source.

A fenced block with the info string `stats` becomes a row of stat callouts, one `value | label` per line (see [SPEC.md §5](SPEC.md#5-content-model)):

````
```stats
91% | only read or react
0%  | chose "I comment"
82  | respondents
```
````

A block with a line that is not `value | label` stays a plain code block. The build fails on a missing required field, a bad date, a duplicate slug (it names both files) or a reserved slug.

The old Hugo URLs are redirected by `dist/_redirects`, which the build writes: `/blog/*` and `/projects/*` go to `/:splat`, and `/resume` and `/resume/` go to `/`. The rules are in `Site.Config.redirects/0`.

## For readers and models

- **Markdown twins.** Every entry is also written as `dist/<slug>.md`, served at `/<slug>.md`: `# <title>`, a `<date> · <url>` line, then the original Markdown with the frontmatter stripped (a project adds its tagline and link). Each entry page links to its twin with `<link rel="alternate" type="text/markdown">`.
- **`/llms.txt`** follows [llmstxt.org](https://llmstxt.org): the name, a one-line summary, the intro, then one Log section in timeline order, each entry a link to its twin with its description.
- **Feed.** `/feed.xml` is RSS 2.0 with the full text of every entry (`Site.Feed`). Every page names it in its `<head>`, so pasting the site's address in a feed reader is enough. Diagrams become a link to the page, because a reader has no stylesheet to colour them.
- **Sitemap and metadata.** `/sitemap.xml` lists every page and `robots.txt` points at it. Essays and notes also carry their publication date and author as meta tags and JSON-LD (`Site.StructuredData`).
- **Read on.** An entry ends with a line on the author and the next read: the next older essay or note, then back to the newest after the oldest (`Site.View.next_read/2`). The reading time by the date is counted from the Markdown at build time, code left out.
- **Entry links.** Under each entry, next to `All entries`, `Markdown` links to the twin and `Ask Claude ↗` opens `claude.ai/new` with a prompt that names the page and tells Claude to use only what is on it. The prompt is in `Site.View.ask_prompt/1`.
- **Content-Type.** `_headers` pins `text/markdown; charset=utf-8` for `/*.md`, `text/plain; charset=utf-8` for `/llms.txt` and `application/rss+xml; charset=utf-8` for `/feed.xml`. Cloudflare's docs say a `_headers` rule overrides the default `Content-Type`. After the first deploy, check with `curl -sI https://yoanfaure.com/rhino.md`; if the type is wrong or duplicated, remove those rules and Cloudflare's own MIME types apply.
- **Instant navigation.** Every page carries a `<script type="speculationrules">` that prerenders same-origin page links on hover or focus (`eagerness: moderate`), except the twins, `llms.txt`, `/assets/*` and `rel~=nofollow` links. The CSP allows it by its sha256, next to the one for `head.js`; both are computed at build time (`Site.Speculation`, `Site.Headers`).
- **`security.txt`.** `/.well-known/security.txt` (RFC 9116) names the LinkedIn page as the contact. Its `Expires` date is `Site.Config.security_expires/0`, currently 1 November 2027. Once it has passed, `mix test` fails and so does the deploy: move the date forward, by less than a year, and update it in `test/site/security_txt_test.exs` and SPEC §4.
- **Hidden on the home.** Five quick presses on the dot by the name replay the entrance. Holding that dot for a second and a half opens a radar game (`assets/js/radar.js`): contacts come in toward the centre, the beam shows each one only as it passes, and a click takes out what is really there. Three through and it closes; Escape closes it at once. Neither is announced anywhere on the page.
- **Sleepy favicon.** While the tab is hidden, `assets/js/favicon.js` swaps the icon for `assets/favicon-sleep.svg` (the same square, with the timeline's filled mark emptied to a ring), and swaps it back when the tab is visible.

## Share images

Each page has an `og:image`: a 1200×630 PNG at `dist/og/<slug>.png` (`dist/og/home.png` for the home), drawn at build time. It is the dark page colour with the timeline's line down the left and no colour: one filled mark and the date (`28 Mar 2026`), the title in Inter Bold, `Yoan Faure` and `yoanfaure.com` (`Site.OG`, [SPEC.md §4](SPEC.md#4-urls)). The build writes an SVG and rasterises it with the [`resvg`](https://hex.pm/packages/resvg) NIF. Like MDEx's, its precompiled binary is downloaded on the first compile (macOS arm64 and Linux x86_64 GNU are published), so the first `mix deps.get && mix compile` needs network access. The images are deterministic, so `mix site.verify` covers them too.

The font for the images is a TTF in `priv/og-fonts/` (`Inter-Bold.ttf`, with its licence), because resvg cannot read WOFF2. It is build-only and not published, and no system font is ever used.

## Fonts

Text is Inter (variable, with its optical-size axis: `assets/fonts/InterVariable.woff2` and `InterVariable-Italic.woff2`). JetBrains Mono (400 only) is used for code. Both are self-hosted, with no request to Google Fonts or any other host, and their licences sit next to them (`Inter-OFL.txt`, `JetBrainsMono-OFL.txt`).

The three files are subsets, so a page loads about 50 KB of font instead of 350. They hold Latin, common punctuation, arrows and a few signs, and Inter only the weights in use (400 to 600). A character outside the ranges falls back to a system font; `test/site/fonts_test.exs` fails if the content uses one. To rebuild a file from the full upstream release ([Inter](https://github.com/rsms/inter), [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono)), with [uv](https://docs.astral.sh/uv/) installed:

```sh
U="U+0020-007E,U+00A0-017F,U+2010-2026,U+2030,U+2032-2033,U+2039-203A,U+20AC,U+2122,U+2190-2199,U+2212,U+2248,U+2260,U+2264-2265"

# Inter, and the same for InterVariable-Italic
uvx --with brotli --from fonttools fonttools varLib.instancer InterVariable.woff2 wght=400:600 -o inter.ttf
uvx --with brotli --from fonttools pyftsubset inter.ttf --unicodes="$U" --layout-features+=tnum --flavor=woff2 --output-file=assets/fonts/InterVariable.woff2

# JetBrains Mono, with the box-drawing characters
uvx --with brotli --from fonttools pyftsubset JetBrainsMono-Regular.woff2 --unicodes="$U,U+2500-257F" --flavor=woff2 --output-file=assets/fonts/JetBrainsMono-Regular.woff2
```

## Deploy

A push to `main` runs [.github/workflows/deploy.yml](.github/workflows/deploy.yml). It can also be started by hand with `workflow_dispatch`.

1. **build** checks out the full history (no longer needed since the commit hashes left the site, but harmless). It sets up Erlang and Elixir from `.tool-versions`, restores the dependency and `_build` cache, then runs the format check, the tests, `site.verify` and `site.build` in `prod` mode. The `dist/` directory is uploaded as an artifact. No repo variable or token is needed: Cloudflare Web Analytics runs on automatic setup, so Cloudflare injects the beacon at the edge.
2. **deploy** runs only for `main`, in the `production` environment. It downloads `dist/`, runs `wrangler deploy` for the site, then for the redirect Worker, with a pinned wrangler version. The Cloudflare secrets are used only in this job.

`wrangler.jsonc` defines an assets-only Worker with `yoanfaure.com` as its custom domain. A second step deploys the redirect Worker in `redirect/`, after the site.

## Domains

- `yoanfaure.com` is the site: a Workers custom domain on the `yoanfaure` Worker.
- `yoanfau.re` and `www.yoanfaure.com` redirect (301, path and query kept) to `yoanfaure.com`. The redirect Worker in `redirect/` keeps the old Worker name `yoanfau-re`, so the old domain never detached. `www.yoanfau.re` goes to the `yoanfau.re` apex by a Redirect Rule, then on to `yoanfaure.com`.
- Both zones are on Cloudflare. Mail for `@yoanfau.re` stays on OVH (keep its MX and SPF records). `hi@yoanfaure.com` uses Cloudflare Email Routing.
- The API token in `CLOUDFLARE_API_TOKEN` must cover both zones.

Always Use HTTPS, Email Routing for `hi@yoanfaure.com` and DNSSEC on both zones are on (checked on 25 December 2026).

Owner steps still open:

1. In Cloudflare, check that **Email Address Obfuscation** is off for `yoanfaure.com`.
2. Optional, later: submit `yoanfaure.com` to the HSTS preload list, which requires the `preload` directive that the `Strict-Transport-Security` header in `_headers` does not have yet.

## Security

- The Content Security Policy is strict. Scripts come only from `'self'` and two hashed inline scripts (`assets/js/head.js` and the Speculation Rules), plus the Cloudflare Web Analytics beacon, which Cloudflare injects at the edge. There are no inline styles or event handlers.
- There are no third-party assets. The one exception is the Cloudflare Web Analytics beacon: the CSP always allows `static.cloudflareinsights.com` (scripts) and `cloudflareinsights.com` (connections), and the built pages carry no beacon tag.
- Commits are signed with an SSH key registered on GitHub as a signing key. Security headers are generated into `dist/_headers` at build time.
- Every third-party action is pinned to a full commit SHA, with the release version in a comment.
- The build is deterministic. `mix site.verify` checks it, and CI runs it before every deploy.
