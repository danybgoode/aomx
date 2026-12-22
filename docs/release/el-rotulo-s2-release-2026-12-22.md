# El rótulo sprint 2 release · 2026-12-22

The new RTS HUD: fixed order places and keys, the line on its own button, what is missing to age up, and one place for messages. [PR #239](https://github.com/danybgoode/aomx/pull/239), merge commit `9ce491aebe16`. The owner approved production. Client only: rules, content, saves and the match host are unchanged.

## Live

- First-party site: Pages production `2533f0f3`, after preview `8b23bf7a`. It serves `public-9ce491aebe16` and `pocket-9ce491aebe16`.
- RTS Web `public-9ce491aebe16` itch `#2829420`, ZIP SHA-256 `65ace84154306714951b77020ad54b462384da1f38985084d3a572bfd27bedd4`.
- RTS macOS `public-9ce491aebe16` itch `#2829422`, ZIP SHA-256 `0149fb83280a141ece32f913aa79c22547063ea59f2fce3023d81d8ccd364084`.
- Unchanged: match host `0cadd50`, the Pocket itch mirror `pocket-0cadd50807c3`, Meteoro `d7f8fe560637`.

## Fixed

- Group portraits were black silhouettes since sprint 1's `public-fdca3c6d841c`.

## Verified

- CI on the PR and on `main`. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before upload.
- A Web export of the same code, played in headless Chrome with the new keys before the merge.

## Notes

- The first `public:verify` after upload failed on macOS because itch was still processing the build. It passed about half a minute later.
- The match image job failed once on a registry upload error (`unknown blob`) and passed on a re-run. The host was not deployed.
- Known: in Spanish the idle-worker label is cut off. Sprint 3 shortens it.

## Not verified

- The Mac app by eye, a physical phone, and the itch-served page by hand.
