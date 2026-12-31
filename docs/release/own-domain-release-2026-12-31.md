# battleforlaroma.com · 2026-12-31

[PR #319](https://github.com/danybgoode/aomx/pull/319), [#320](https://github.com/danybgoode/aomx/pull/320), [#321](https://github.com/danybgoode/aomx/pull/321) and [meteoro#5](https://github.com/danybgoode/meteoro/pull/5). No change to the rules or the database.

## Live
- Pages production `2a70aa40`: `public-373df3ace03a`, `pocket-373df3ace03a`, Meteoro `0bb3265d9861`.
- Host and ingest `4de87a1` (the shared-run page now has the full name). Meteoro's server `0bb3265`.
- itch: RTS Web #3004095, macOS #3004098 and Pocket #3004096, all `07b8d53dbe04` (same games). Android stays on `7d3a95c36dd8`: its links go through the redirect.

## How it is set up
- Zone `battleforlaroma.com` in the same Cloudflare account: proxied CNAMEs for the bare domain and `www` to the Pages project, Always Use HTTPS, and a redirect rule from `www`.
- Accepted origins: `AOMX_MATCH_WEB_ORIGINS` in `/opt/aomx/match.env` and `AOMX_ALLOWED_ORIGINS` in `/opt/aomx/ingest.env` (previous files: `*.before-domain`), and `ALLOWED_ORIGINS` in Meteoro's compose file.
- `battle-for-la-roma.pages.dev` answers 301 for pages through `landing/static/_worker.js`. An account Bulk Redirect list, as Cloudflare documents, had no effect in ten minutes and was removed.
- Phones with an offline copy at the first address: `landing/src/old-address-worker.js`. Saved games stay behind; the owner accepted it.

## Checked
- `site:verify` 124/124 in production, with the redirects; `public:verify` 23/23 and `pocket:verify` 7/7.
- In Chrome on the new domain: the three games open and reach their servers. Two profiles with an offline copy from the first address landed on the new one, one with its challenge code.

## Afterwards, same day
- Search Console: `https://battleforlaroma.com/` verified with a DNS TXT record (keep it), sitemap read with 5 pages, indexing requested for all five.
- The itch page's description and install instructions link to the new domain.

## Not done
- A full online match from the new domain, and a real phone.
