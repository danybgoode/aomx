---
epic: el-rotulo
sprint: 2
title: "The HUD"
stories_total: 3
---

# El rótulo: brand kit, HUD and home · Sprint 2: The HUD

**Status:** ✅ Live 2026-12-22 as `public-9ce491aebe16` ([record](../../../docs/release/el-rotulo-s2-release-2026-12-22.md)). Owner look owed.

## Stories

### ✅ S2.1 Top bar and messages

As a player, I read resources, people, age and time at a glance: picture and number, words on hover. Messages get one place, and rush hour is a countdown by the clock. Done means desktop and phone captures in ES and EN.

### ✅ S2.2 Command bar with fixed slots

As a player, each action has its own slot and key, and the queue shows on its button. Done means no slot moves between selections or queue states, on desktop and touch.

### ✅ S2.3 What is missing to age up

As a player, I see what I lack as bars and a building picture, with a button to go build it. Done means every blocked age-up reason has a readable state.

## As built

- **Top bar:** picture and number for each resource, people, age (`2/4`), rent, payday or rush hour, and the clock. The words are on hover, or one tap on a phone. An order you can't pay for blinks the counters that came up short.
- **One place for messages:** news first, then what the game is waiting for you to click.
- **Twelve fixed places:** what you make goes on top (Q W E R T Y), what you tell people to do below (A S D F G), Cancel last (Esc). The bar keeps one size for every selection, on desktop and phone. The approved mockup had eight places; the Cantina recruits six kinds of people and a worker has more orders than fit in eight.
- **Workers build straight from the bar.** B still opens the cards with descriptions.
- **The line lives on the button:** a count and a progress strip. Right-click or long press takes the last one out, with the same refund rules as before.
- **Repair and Assist are one button:** an unfinished building gets help, a finished one gets repaired. Workers no longer show Hold.
- **Age up** opens what is missing: a bar per resource, a picture per building or study, and a button to go and do it.
- **Keys changed:** letters now follow the place, so A is Move for people, not Attack. M, H, P and 1 to 3 are gone. R no longer leaves a running match.
- **Reset** moved into the menu, in red.
- **Also fixed:** portraits of a selected group were black silhouettes, live since sprint 1.
- **Test:** `game/tests/el_rotulo_hud_test.gd` checks places, sizes, the line and every blocked age-up reason, in both languages, at six window sizes and two interface sizes.
