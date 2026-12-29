# RTS street life release · 2026-12-28

The city passes by at its own hours on the pixel art board: garbage bell, gas truck, scrap truck, torta stand, a pesero's horn when Rush hour starts and a quesadilla stand at night, plus three more yellow dogs. [PR #261](https://github.com/danybgoode/aomx/pull/261), merge commit `156e1ce87689`. The owner approved the release. Client only: rules, content, saves and the match host are unchanged.

## Live

- First-party site: Pages production `919ea2c2`, after preview `0742ab20`. It serves `public-156e1ce87689` and `pocket-156e1ce87689`.
- RTS Web itch `#2948829`, ZIP SHA-256 `87e645da407a0bdd631ee5d4eb03e56920cefbd9051ca0594d759e389b5b550f`. Previous: `#2947490`.
- RTS macOS itch `#2948795`, ZIP SHA-256 `d263f544e3a2c234a58e2e72897969c5f64e4e0bbb75ead23f070026df1fdcb3`. Previous: `#2947493`.
- Pocket itch mirror `#2948794`, ZIP SHA-256 `9e547ae54629c4b8685d4895b64e3ccedb51e5dc0f8b4f767144c9ae1a1c2e4b`. No Pocket feature change.
- Unchanged: match host `1bd4c5d`, Meteoro `d7f8fe560637`.

## Verified

- CI on the PR and on the merge commit. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before and 7/7 after upload.
- The release's Web build in headless Chrome, clock sped up, at desktop and phone size: vendors come at their hours and it runs at about 60 frames a second.

## Not verified

- A physical phone, how loud the calls feel in a real match, the inside of the macOS app by eye, and the itch page by hand.

## Note

- The first itch Web upload failed before sending anything: zsh reads `$T:h` as a modifier. Write `"${T}:html5-public"`.
