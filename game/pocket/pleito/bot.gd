extends RefCounted
## A plain, greedy player for balance reports and tests. It buys pairs and traits,
## puts sturdy people in front and spends down to a small cushion.

const Run = preload("res://pocket/pleito/run.gd")

## `focus` names a trait group (a class or faction) the bot builds toward, for the balance report.
static func play(seed: int, skill: int = 2, ghosts: Dictionary = {}, focus: String = "", locked: Array = []) -> Run:
	var run := Run.new(seed, ghosts, locked)
	while run.phase != "over":
		if run.phase == "report":
			run.act({"a": "next"})
			continue
		shop_round(run, skill, focus)
		run.act({"a": "fight"})
	return run

static func shop_round(run: Run, skill: int, focus: String = "") -> void:
	var rerolls: int = [0, 1, 3][skill]
	while true:
		var bought := true
		while bought:
			bought = false
			var best := -1
			var best_value := 0
			for i in Run.SHOP:
				if str(run.shop[i]).is_empty() or int(Canon.archetype(run.shop[i]).cost) > run.varos:
					continue
				var value := _worth(run, run.shop[i], skill, focus)
				if value > best_value:
					best = i
					best_value = value
			if best != -1:
				bought = run.act({"a": "buy", "i": best}).is_empty()
		_arrange(run)
		if rerolls <= 0 or run.varos < 1 + (5 if run.round < 5 else 0):
			break
		rerolls -= 1
		run.act({"a": "reroll"})

static func _worth(run: Run, id: String, skill: int, focus: String = "") -> int:
	var who := Canon.archetype(id)
	var value := int(who.cost) * 2 + 1
	if not focus.is_empty() and focus in [who["class"], who.faction]:
		value += 9
	if skill == 0:
		return value
	var copies := run._places_with(id, 1).size()
	var owned := copies + run._places_with(id, 2).size()
	value += copies * 5 + owned * 2
	if owned == 0:
		for group in [who["class"], who.faction]:
			if int(run.traits().get(group, 0)) == 1:
				value += 4
	if run.bench.find(null) == -1 and copies < 2:
		return 0
	return value if run.street.size() < run.street_cap() or copies > 0 or run.varos > 8 or int(who.cost) >= 3 else 0

static func _arrange(run: Run) -> void:
	# Strongest people play; sturdy ones stand in front, ranged ones behind.
	var everyone: Array = []
	for slot in Run.BENCH:
		if run.bench[slot] != null:
			everyone.append(["b%d" % slot, run.bench[slot]])
	for cell in run.street:
		everyone.append([cell, run.street[cell]])
	everyone.sort_custom(func(a: Array, b: Array) -> bool:
		var va := _strength(a[1])
		var vb := _strength(b[1])
		return va > vb if va != vb else a[0] < b[0])
	var chosen := everyone.slice(0, run.street_cap())
	for entry in everyone.slice(run.street_cap()):
		if not str(entry[0]).begins_with("b"):
			var slot := run.bench.find(null)
			run.act({"a": "move", "from": entry[0], "to": "b%d" % slot} if slot != -1 else {"a": "sell", "at": entry[0]})
	for entry in chosen:
		if str(entry[0]).begins_with("b"):
			var row := 5 if int(Canon.archetype(entry[1].id).stats.range) >= 3 else 3
			for col in [3, 2, 4, 1, 5, 0, 6]:
				var cell := "%d,%d" % [col, row]
				if not run.street.has(cell):
					run.act({"a": "move", "from": entry[0], "to": cell})
					break
	# Clear dead weight so the bench never blocks a merge.
	for slot in Run.BENCH:
		if run.bench[slot] != null and run.bench.find(null) == -1 and run._places_with(run.bench[slot].id, run.bench[slot].star).size() < 2:
			run.act({"a": "sell", "at": "b%d" % slot})

static func _strength(unit: Dictionary) -> int:
	return int(Canon.archetype(unit.id).cost) * [0, 10, 22, 50][int(unit.star)] + int(unit.star)
