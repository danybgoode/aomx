---
epic: con-permiso
sprint: 2
title: "Three small boards at 40×40"
stories_total: 2
---

# Con permiso: units give way and small boards get room · Sprint 2: Three small boards at 40×40

**Status:** ✅ Live 2026-12-22 with sprint 1 ([record](../../../docs/release/con-permiso-release-2026-12-22.md))

## Stories

### S2.1 More room to scout

As a player, La Roma, Narvarte and Copilco are 40×40 with bases in opposite corners. Done means routes, resources, Metro stations and the center are reachable and fair from both sides.

### S2.2 A beginner can still win

As a new player, I can win on a small board. Done means the scripted beginner wins and loses at about today's rates against each difficulty, and matches still fit a short session.

## As built

- La Roma, Narvarte and Copilco are 40×40. Homes sit in opposite corners, and walls, hills, avenues, sources and Metro stations are an exact reflection, so neither corner is better. Cibeles (or the plaza) is in the middle. A test checks the reflection tile by tile and that no open tile is cut off.
- The food stall moved one tile off the Vecindad's doorstep: gathering and delivering used to share one square, and on the new boards that alone held people up a fifth of the time.
- The rival keeps one lookout near the center instead of sending everybody. A fighter whose destination gets taken now stops nearby; before, it could give up its march. The easy rival no longer rushes out to contest your hold.
- Tuning: easy sends its army at 7:30 and 10:00 with 3 fighters; standard at 7:00 and 9:30 with 5, and its center opens at 4:45 (was 6:00). Challenger is unchanged. These timings also apply to the medium and large boards.
- The match opens on the whole Vecindad with Cibeles below it. Jacarandas and flowers grow on the closed blocks of all three boards. The board pictures in match setup are baked again.
- Content `la-roma-world-10`, rules `skirmish-16` (never released before this sprint).

## Measured

48 full matches per row (3 boards, 16 faction pairs), a scripted beginner, old game against new:

| Beginner | Old wins | New wins | New average length |
|---|---|---|---|
| Easy, sends fighters when the center opens | 44 | 48 | 7:14 |
| Easy, reacts only when the rival takes the center | 40 | 40 | 9:56 |
| Standard, sends fighters when the center opens | 47 | 34 | 8:58 |
| Challenger, sends fighters when the center opens | 45 | 31 | 6:20 |

Easy keeps today's rate. **Standard and challenger are harder for a beginner than before**, so they miss the "about today's rates" line of S2.2 on purpose: on the old boards the rival spent half its time stuck, so even challenger lost 45 of 48. A beginner who never goes to the center used to win most easy matches (37 of 48) and now loses, because the center is no longer next door; the timer and the alerts are what tell them to go.

Walking time held up by others, full matches: 44–52% before, 10–21% now. An idle player still loses every match, between 5:46 and 8:48.
