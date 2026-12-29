# RTS menus and icons in pixel release · 2026-12-28

Every icon, club crest, salsa, campaign picture, map card and menu box of the RTS as whole pixels, with the Glorieta de Cibeles behind the menus. [PR #263](https://github.com/danybgoode/aomx/pull/263), merge commit `fd13a8b2984b`. The owner approved the release. Client only: rules, content, saves and the match host are unchanged.

## Live

- First-party site: Pages production `ce1dd118`, after preview `86533404`. It serves `public-fd13a8b2984b` and `pocket-fd13a8b2984b`.
- RTS Web itch `#2949588`, ZIP SHA-256 `5b76f6fa1d4993f3cb2bd5addf4493e09af9e4c1bc8b06b3a47f6c2b55a727bb`. Previous: `#2948829`.
- RTS macOS itch `#2949590`, ZIP SHA-256 `16e6a0113dccf0f79ab30d61720d262b8d9513df782bdfa3fbc9e9bdd2ae93dc`. Previous: `#2948795`.
- Pocket itch mirror `#2949591`, ZIP SHA-256 `78006242e3f8d4856d22f7dadaa7f78e43a42d4952925f529dbf57c705a71c9d`. No Pocket feature change.
- Unchanged: match host `1bd4c5d`, Meteoro `d7f8fe560637`.

## Verified

- CI on the PR. `site:verify` 81/81 local, 84/84 on preview and production; `public:verify` 14/14 before and 18/18 after upload; `pocket:verify` 4/4 before and 7/7 after upload.
- The production page played in headless Chrome at about 61 frames a second.

## Not verified

- A physical phone, the macOS app by eye, and the itch page by hand.

## Note

- The first production check ran seconds after the deploy and still got old files; it passed when run again. Wait a little before checking.
