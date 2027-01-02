---
kind: north-star
status: draft
updated: 2027-01-01
---

# North Star — Battle for La Roma

## The game

Attention, counted in finished battles and never in minutes: our player has little time, so keeping them longer is not a win. (your words)

## Launch goal

**Goal for `return_to_match`:** At least 15% of first-match completers finish another eligible match on a different UTC date within seven days; this is a launch target chosen for planning, not an observed baseline or a directly comparable industry benchmark. (your words)
**Baseline:** Measure the first launch cohort after its seven-day return window closes; report the numerator, denominator, and rate, leaving the baseline unknown until then. (assumed)
**Read point:** Review the goal 30 days after the first playable launch, with at least 100 first-match completers whose seven-day windows have closed; if fewer qualify, report the rate as directional and review again when 100 qualify. (assumed)

## Launch funnel

The funnel must be part of the first playable build, before inviting players, so the first cohorts have complete event histories. (your words)

| Stage | Signal | Definition |
|---|---|---|
| 1 · First open | `game_opened` | First observed open for a stable, pseudonymous `player_id`; retain the first timestamp for cohort assignment. (assumed) |
| 2 · First match start | `match_started` | First eligible match started by that player within seven days of first open. (assumed) |
| 3 · First match finish | `match_completed` and `first_match_completed` | First eligible match with a terminal result for that player within seven days of first open. (assumed) |
| 4 · Later-day return | `game_opened` | An open on a later UTC date after first completion, within seven days of that completion. (assumed) |
| 5 · Later-day match start | `match_started` | An eligible match started on a later UTC date, within seven days of first completion. (assumed) |
| 6 · Later-day match finish | `match_completed` and `later_day_match_completed` | An eligible match finished on a later UTC date, within seven days of first completion; each player enters this stage once. (assumed) |

An eligible match is a real playable solo or multiplayer match that starts and reaches a terminal result; tutorials, abandoned matches, bots, and developer or test accounts do not count. (assumed)
**La Roma Pocket counts (D5, decided 2026-12-13).** A finished Pocket match (Pleito, Hora Pico, 30 Turnos, La Mudanza) is an eligible match like an RTS one, so Pocket players can be returning commanders. Because a Pocket match is minutes long, every report also splits returning commanders per game (RTS · Pocket), so a busy Pocket can't hide an RTS nobody returns to. (your words)
`match_started` and `match_completed` enter public measurement only after the product backend accepts them. For offline solo play, the backend must validate the version, identity, match transition, local sequence, time confidence and available integrity evidence; until versioned replay exists, accepted results are explicitly labelled `client_reported`. A client button press or an unsynced local result alone cannot prove a start or completion. Quarantined and rejected results never count. (approved offline policy; no playable client yet)
Each event needs an event ID, claimed event time in UTC, stable pseudonymous installation ID as the initial player proxy, match ID when relevant, local sequence, game and content version, mode, faction, and test-account and bot markers; completed matches also need the terminal result. Keep server receipt time separately. Reinstalls and cross-device play may split one person, so the first cohort is not verified distinct humans. (approved launch policy)
Deduplicate by event ID and by player ID plus match ID plus event type; one match can contribute once for each human participant. (assumed)
Use mature seven-day cohorts for conversion rates, and show the count at every stage so a small launch cannot hide behind percentages. (assumed)
The North Star counts distinct eligible players with completions on two distinct UTC dates inside one rolling seven-day window, after deduplication and test traffic exclusion. (assumed)
Calculate the three input rates from those deduplicated events and send one daily numeric reading for each through Golden Frijoles `external_push`; use percentage points from 0 to 100 and keep the raw event stream for stage counts and audits. (assumed)
Date cohort readings by the first-open or first-completion date, and publish their seven-day rates only after that cohort's full window closes; show “pending” instead of zero for immature cohorts. (assumed)
Calculate the North Star's unique-player count from the same data and show it alongside the rates, so a rising percentage cannot conceal a falling player count. (assumed)

**First-build check:** Exercise a first open, a completed match, a later-day completed match, an abandoned match, and a duplicate completion; inspect the raw events and dashboard to confirm the first player enters each eligible stage once, the abandoned match does not finish, and the duplicate does not raise any count. (assumed)

## North Star statement

Our path to sustainable growth is a function of our ability to give someone with little time a battle they finish, that makes them laugh, and that they come back another day to rematch. (your words)

## North Star metric

**Returning commanders**: The number of distinct human players who finish at least two eligible matches on different UTC dates within a rolling seven-day window. (your words)

| Player | Counts | Right? |
|---|---|---|
| Finishes one on Tuesday and one on Friday | Yes | Yes |
| Plays six in one night and never returns | No | Yes |
| Opens it daily and never finishes | No | Yes |
| Plays Pocket on Monday and the RTS on Thursday | Yes | Yes |
| Plays every other Sunday | No | Missed, knowingly: a week lets us learn quickly |

## Input metrics

In the order we work on them: finishing the first battle, coming back, finishing when they return, more people arriving. (your words)

| Key | Input | Lever | How it is measured |
|---|---|---|---|
| `new_players` | New players | Breadth | Distinct stable player IDs with their first `game_opened` on the UTC day; one daily count through `external_push`. (assumed) |
| `first_match_completion` | First match completion rate | Depth | Percentage of a mature first-open cohort who finish an eligible match within seven days; one daily 0–100 reading through `external_push`. (assumed) |
| `return_to_match` | Later-day match completion rate | Frequency | Percentage of a mature first-match-completer cohort who finish another eligible match on a different UTC date within seven days; one daily 0–100 reading through `external_push`. (assumed) |
| `match_completion` | Match completion rate | Efficiency | Percentage of eligible player-match starts on a UTC day, after the player's first match, that reach a terminal result within 24 hours; one daily 0–100 reading through `external_push` after that window closes. Until the daily reading is changed it still includes first matches. (your words) |

## Lagging indicators

Player retention beyond seven days and revenue, if a revenue model is chosen, are lagging indicators to define after early playtests. (assumed)

## Sync payload

The metric and its inputs in the shape the Golden Frijoles engine takes; daily aggregation sends the values because raw event occurrence counts cannot represent unique-player counts or conversion rates. (assumed)

```json
{
  "metric": {
    "key": "returning_commanders",
    "name": "Returning commanders",
    "description": "The number of distinct human players who finish at least two eligible matches on different UTC dates within a rolling seven-day window."
  },
  "inputs": [
    { "key": "new_players", "name": "New players", "valueSource": "external_push" },
    { "key": "first_match_completion", "name": "First match completion rate", "valueSource": "external_push" },
    { "key": "return_to_match", "name": "Later-day match completion rate", "valueSource": "external_push" },
    { "key": "match_completion", "name": "Match completion rate", "valueSource": "external_push" }
  ]
}
```
