---
epic: la-roma-en-30-turnos
sprint: 2
title: "Play with friends"
stories_total: 2
---

# La Roma en 30 Turnos: the micro turn-based 4X · Sprint 2: Play with friends

**Status:** 🟦 In review

## Stories

### ✅ S2.1 Pass-and-play

As a group, two to four of us can share one phone.

### ✅ S2.2 Async online

As friends, we play async games through room codes on the match host. Each turn is submitted and validated by the server, and nudges are in-app.

## Build notes

- **Pass the phone.** Two to four people on one phone, each with their own side. A curtain names who plays next before the board is theirs. The first side is picked; the rest follow in faction order.
- **Rooms.** One person makes a room for two to four people and gets a six-character code (no I, O, 0 or 1). Friends join with it and take the free seats. Every turn goes to `POST /v1/match/pocket/room/turn` with the room's version. The match host replays everything before it with headless Godot (`Game.check_turn`) and accepts only one whole, legal turn by the seat whose move it is, ending in `end`. A turn sent on an old version gets the room as it is now.
- **Nudges are in-app.** `room/mine` lists your rooms with whose move it is. The hub's 30 Turnos tile says "Your move in a friend's game", and the Online screen lists your games. There are no push notifications.
- **Storage.** `db/008_pocket_rooms.sql` adds `alpha_private.pocket_rooms` (code, seed, seats, member install hashes, moves). Retention removes a room 30 days after its last move, or with any member's deletion request.
- **Release.** The flag `pocket.turnos_enabled` (created off) opens the room routes. The owner applies migration 008 before `deploy.sh`.
- **Not built.** Leaving or kicking from a room, and a turn timer. A room whose friend never plays just waits.
