---
epic: del-cuarto-al-rooftop
sprint: 2
title: "The idle layer"
stories_total: 2
---

# Del cuarto de azotea al rooftop: the meta and the idle layer · Sprint 2: The idle layer

**Status:** 🟦 In review

## Stories

### ✅ S2.1 Rooms that work while I'm away

As a player, my kitchen, living room and rooftop produce meta Varos offline, capped at 8 hours. I spend them on apartment upgrades, with rent as the sink. They are never spendable inside a run.

### ✅ S2.2 The check-in loop

As a player, a one-minute visit lets me collect, upgrade and jump straight into today's Chamba. Reminders are in-app only until push arrives in #37.

## Build notes

- Rooms: the kitchen (from stage I, 4 an hour a level), the living room (stage II, 6) and the rooftop (stage III, 10), each up to level 5. They fill for 8 hours, then stop. An upgrade costs 6 times the room's rate times its level, banks what the room has made first, and counts 15 toward moving up. Apartment Varos live in `extra.depa` and never reach a run.
- Rent is the sink: 0, 10, 25 or 50 by stage, charged at the first collection of each Mexico City week. The landlord never takes more than you have.
- A clock moved backwards restarts the rooms and pays nothing. A clock moved forwards earns at most 8 hours per collection. That only buys looks and stage progress, never power, so the device clock is trusted that far.
- The check-in is the top of "Your place": collect, then "Today's chamba", which opens Pleito straight into the daily. The hub tile calls you back with one line: rooms full, chest ready, today's chamba waiting, or Varos waiting. Reminders stay in the app until #37 brings push.
