# RTS on the phone, stage 1: Hands · 2026-12-29

Slice 67. [PR #285](https://github.com/danybgoode/aomx/pull/285), merge commit `4182b9562d0e`. Client only: no rules, save format, host or database change.

## Live

- First-party site: Pages production `e9691dc0`, after preview `231bcfe2`.
- RTS Web itch `#2969825`, ZIP SHA-256 `d540f67f2b6b4326f874d1a03a586e52dc365459da0120a7e7a1c3f471b8ce55`. Previous: `#2966514`.
- RTS macOS itch `#2969828`, ZIP SHA-256 `e16354bb96f567d0adb0355f8687d8a5f00a8140a561ffd53fd19916b73ed257`. Previous: `#2966515`.
- Pocket itch mirror `#2969824`, ZIP SHA-256 `126202ec26275faf73bbd375fbfde21034cf12aae39d7f56b96747b22014a21f`. No Pocket feature change. Previous: `#2966513`.
- Match host stays at `fe89450`.

## Verified

- 76 RTS Godot tests and `npm test` (115 pass, 5 skipped) locally; CI, with the Pocket suite, on the PR and the merge commit.
- `touch_hands_test` at 844×390 and 390×844: every worker gathers after two touches, every fighter attacks after two, no swipe leaves the city, the pinch stays under the fingers, a match resumes at the same tick.
- Exported Web build played with emulated touch in both orientations: orders, circle, pinch, swipes to the edges, and a page closed mid-match and resumed. The two-touch order again on the preview and the live site.
- `site:verify` 81/81 local, 84/84 preview and production; `public:verify` 14/14 and 18/18; `pocket:verify` 4/4 and 7/7. Production needed a few minutes to serve every new file.
- At 1510×917 the computer version keeps its screen and controls.

## Not verified

- A physical phone, vibration, a full match by touch, and online by touch.
- Five new players giving their first order without help.
- The macOS app by eye.

## Known limits

- With something selected the city still keeps only about half of a phone screen (50 to 60% sideways, 49% upright). That is stage 2.
- On phones narrower than 700 pixels sideways, messages still sit under the goal, over the street.

## Roll back

Upload the previous builds. Automatic saves live in their own file; the previous build ignores it.
