# Links worth tapping · 2026-12-30

Slice 80. [PR #309](https://github.com/danybgoode/aomx/pull/309), merge commit `d604abfac35b`. Website only: no change to the rules, the host or the database.

## Live
- Pages production `d9134f56`, after preview `46e490ef`: `public-d604abfac35b`, `pocket-d604abfac35b`, Meteoro `d7f8fe560637`.
- itch (Web, macOS, Android, Pocket) stays on `7d3a95c36dd8`: the only file that changed under `game/` is the Web page around the RTS, with the same game inside.

## Checked
- All 12 checks on the pull request. `site:verify` 105/105 local, 110/110 preview and production.
- In production, the page as WhatsApp's reader gets it: `/` in Spanish, `/en` in English and a challenge link, each with its own picture. The readers of Facebook, X, Google, ChatGPT, Claude and Perplexity get 200 for the page and the picture.
- `/robots.txt`, `/sitemap.xml` and `/llms.txt` are real files; a wrong address answers 404.
- The RTS and Pocket open in Chrome from production.

## Not checked
- The preview inside a real chat or network. Chats keep old previews for days.
- Google Search Console and Bing: they need the owner's account.
