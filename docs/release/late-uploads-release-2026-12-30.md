# A late upload no longer stops the daily readings · 2026-12-30

[PR #301](https://github.com/danybgoode/aomx/pull/301), merge commit `1fa15e2`. Server side only; the games are unchanged.

`aomx-publish.service` failed on 2026-12-29 and 2026-12-30 and sent nothing. Somebody who played offline on 2026-12-14 connected two weeks later, so that published day went from 1 new player to 2, and any changed day stopped the whole run. Now the other days are sent, a published value is never replaced, a day that only grew is listed in the log, and only a count that went down fails the run (after sending the rest).

It replaces the on-call PRs #295 and #296: both would have failed on every run from then on.

## Live

- Ingest `1fa15e2` (before: `ba7f761`) and operator code `/opt/aomx/releases/1fa15e2`. Match server stays on `ba7f761` and was not restarted. Restore drill passed.
- The daily job was run by hand once: success, five held-back readings sent (2026-12-21, 22, 28 and 29). 2026-12-14 keeps its published values.

## Know

- In Golden Frijoles 2026-12-14 stays at 1 new player and 100% first-match completion; our own database says 2 and 50%.

## Roll back

`deploy.sh ba7f761 ba7f761`. The daily job then fails again until the changed day is dealt with.
