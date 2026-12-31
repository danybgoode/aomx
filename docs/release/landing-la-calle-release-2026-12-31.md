# The website is the street · 2026-12-31

Slice 81. [PR #325](https://github.com/danybgoode/aomx/pull/325), merge commit `32859d9c10fa`. Website only: no change to the games, the rules, the host or the database. Roadmap ideas for what the page advertises: [PR #324](https://github.com/danybgoode/aomx/pull/324).

## Live
- Pages production `ccf525d0`, after preview `94905081`: `public-32859d9c10fa`, `pocket-32859d9c10fa`, Meteoro `0bb3265d9861`.
- itch stays on `07b8d53dbe04` (Web, macOS, Pocket) and Android on `7d3a95c36dd8`: same games.

## Checked
- All 12 checks on the pull request. `site:verify` 195/195 local, 200/200 preview, 204/204 production.
- In Chrome, on the preview and in production, desktop and phone size, both languages: every character, club and sound, films, the motion button, reduced motion, the language notice and switch, the iPhone and install steps. No page errors, no sideways scroll. First screen: about 320 KB.
- In production the page's buttons open the three games. Chat and search readers get the right picture per language, with the new one for Pocket.

## Worth knowing
- Icons are cached for a year, so the page asks for them with `?v=2`. The plain addresses kept the old triangle at the edge until those four files were purged from the zone's cache.
- `public:verify` and `pocket:verify` report the itch builds as older. Expected on a website-only release.

## Not done
- A real phone. The new Pocket picture inside a real chat: chats keep old previews for days.
- Pocket's own menu still opens with the old painting.
