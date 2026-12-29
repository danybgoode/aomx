# RTS morning to night release · 2026-12-28

The match clock moves the light on the pixel art board: morning, noon, golden hour as Cibeles opens, sunset, night by 8:00 and dawn as the 15:00 limit nears. [PR #259](https://github.com/danybgoode/aomx/pull/259), merge commit `7c4a84c3b30e`. The owner approved the night and the release. Client only: rules, content, saves and the match host are unchanged.

## Live

- First-party site: Pages production `d6169212`, after preview `1589ee25`. It serves `public-7c4a84c3b30e` and `pocket-7c4a84c3b30e`.
- RTS Web itch `#2947490`, ZIP SHA-256 `f1b247093759adaf32ee42b6c6b7bb25353fc86d93fa8c6670b8d9ac650295c6`. Previous: `#2945236`.
- RTS macOS itch `#2947493`, ZIP SHA-256 `6563bbc19dbaf8e1cd2ce7a61860bd756db1b5ee535fd0414709399351ce9c86`. Previous: `#2945238`.
- Pocket itch mirror `#2947495`, ZIP SHA-256 `c4d737ce1c69dd39243f4db8cd7ad3550f5e5977ffd879f980b3cdc93a741e72`. No Pocket feature change.
- Unchanged: match host `1bd4c5d`, Meteoro `d7f8fe560637`.

## Verified

- CI on the PR and on the merge commit. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before and 7/7 after upload.
- The release's Web build in headless Chrome, clock sped up, from morning into the night at desktop and phone size: about 60 frames a second, and the blackout turns every light off. On production a match starts at both sizes.

## Not verified

- A physical phone, the inside of the macOS app by eye, the itch page by hand, and the frame rate of a crowded night battle in a browser.

## Note

- The first RTS export stopped when Godot crashed inside its own import worker (segmentation fault). The same commit exported cleanly on the second try. A preview deployed after that failure (`7556e9b9`) only held the previous build.
