# The Alebrije Catapult, the Battle Cook and Pocket's new menu · 2026-12-31

Slices 82 and 83. [PR #327](https://github.com/danybgoode/aomx/pull/327), merge commit `8a02a998295f`. Client only: the rules, the content files and the simulation hash (`6ee5ec46…`) didn't change, so the host stays on `4de87a1`.

## Live
- Pages production `ccde3766`, after preview `f5b03f67`: `public-8a02a998295f`, `pocket-8a02a998295f`, Meteoro `0bb3265d9861`.
- itch: Web #3006763, macOS #3006765, Android #3006768 (`android-8a02a998295f`), Pocket #3006770.

## Checked
- 91 game tests, 130 Node tests and the 12 checks on the pull request.
- `site:verify` 195/195 local, 200/200 preview, 204/204 production; `public:verify` 23/23; `pocket:verify` 7/7.
- Staged fights in both looks, desktop and phone size: the molcajete in the air, the cook healing, both as rivals.
- In production, in Chrome: a match started as the Oaxaqueños, Pocket's menu at phone size, and both fighters on the page in both languages.

## Worth knowing
- Our website floats two buttons over the top left corner of the games. Pocket's logo sits lower in browsers for that reason. A capture of the game alone doesn't show them.
- The crowd's shared picture is 2052 × 3622. Phones can hold 4096: one more character the size of the alebrije won't fit without splitting it.

## Not done
- A real phone. Installing the new Android build on a device.
- Reaching either fighter by playing a whole match in production; they were looked at in staged matches.
- Voices for their lines.
