extends RefCounted

# Mechanics tests isolate one rule at a time. This strips the opening crew,
# stockpile, neutral buildings, center lock and slow gathering from a new match, so a test about
# (say) contesting the hold does not depend on how a match opens. The opening
# itself is covered by newcomer_opening_test.gd.
static func strip(game: RefCounted) -> RefCounted:
	for side in game._sides():
		var kept := false
		for id in game.entities.keys():
			var unit: Dictionary = game.entities[id]
			if unit.side != side or unit.kind not in ["worker", "bicitaxi"]:
				continue
			if unit.kind == "worker" and not kept:
				kept = true
			else:
				game.entities.erase(id)
		for resource_id in game.RESOURCE_IDS:
			game._add_balance(side, resource_id, -game.balance(side, resource_id))
	for level in game.AI_LEVELS:
		game.content.objectives.hold_unlock_ticks[level] = 0
	for faction in game.content.factions:
		game.content.factions[faction].gather_ticks = 2 if faction == "oaxaquenos" else 3
	game.lots.clear()
	game.rebuild_navigation()
	return game
