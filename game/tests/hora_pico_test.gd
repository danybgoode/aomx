extends SceneTree

# Hora Pico: the content holds together, waves are deterministic, results can be
# checked, and the plain bots land where the balance wants them.
const Run = preload("res://pocket/hora_pico/run.gd")
const Wave = preload("res://pocket/hora_pico/wave.gd")
const Bot = preload("res://pocket/hora_pico/bot.gd")
var failed := false

func _initialize() -> void:
	var content := Run.content()
	var art = load("res://art_catalog.gd").new()
	art.load_manifest()
	var colonias: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/colonias.v1.json")).colonias.map(func(entry: Dictionary) -> String: return str(entry.id))
	for map_entry in content.maps:
		var path: Array = map_entry.path
		var tiles := {}
		var straight := true
		for i in range(1, path.size()):
			var a := Vector2i(int(path[i - 1][0]), int(path[i - 1][1]))
			var b := Vector2i(int(path[i][0]), int(path[i][1]))
			straight = straight and (a.x == b.x) != (a.y == b.y)
			var at := a
			while true:
				tiles[at] = true
				if at == b:
					break
				at += Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		check(straight, "%s: the street only turns at corners" % map_entry.id)
		check(path[-1][0] >= 0 and path[-1][0] < content.cols and path[-1][1] < content.rows, "%s: the flat is on the map" % map_entry.id)
		check(not map_entry.has("colonia") or map_entry.colonia in colonias, "%s: a street's colonia is a listed one" % map_entry.id)
		check(not map_entry.has("decor") or art.records.has(map_entry.decor), "%s: its decor has art" % map_entry.id)
		for slot in map_entry.slots:
			var here := Vector2i(int(slot[0]), int(slot[1]))
			var beside := tiles.keys().any(func(t: Vector2i) -> bool: return absi(t.x - here.x) <= 1 and absi(t.y - here.y) <= 1)
			check(not tiles.has(here) and beside and here.x >= 0 and here.x < content.cols and here.y >= 0 and here.y < content.rows, "%s: corner %s is beside the street, not on it" % [map_entry.id, str(here)])
	for entry in content.defenders:
		check(Canon.has("archetypes", entry.id), "defender %s comes from the canon" % entry.id)
	for entry in content.enemies + content.bosses:
		check(art.records.has(entry.sprite + "_red"), "gentrifier %s has art" % entry.id)
	for entry in content.cards:
		for effect in entry.effects:
			check(effect.kind != "event" or Canon.has("events", effect.event), "card %s names a real city event" % entry.id)
	# Determinism and checking.
	var a := Bot.play(4242, "doctores")
	var b := Bot.play(4242, "doctores")
	check(a.state_hash() == b.state_hash() and a.score() == b.score(), "the same seed and moves give the same run")
	var record: Dictionary = JSON.parse_string(JSON.stringify(a.recording()))
	check(Run.verify(record).ok and int(Run.verify(record).score) == a.score(), "a recorded run replays and checks out after a JSON round trip")
	var forged: Dictionary = record.duplicate(true)
	forged.result.score = int(forged.result.score) + 50
	check(Run.verify(forged).reason == "result_mismatch", "a changed score is caught")
	var moved: Dictionary = record.duplicate(true)
	moved.map = "roma"
	check(not Run.verify(moved).ok, "a run can't claim another street")
	var fresh := Run.new(9, "roma")
	check(fresh.phase == "pick" and not fresh.act({"a": "wave"}).is_empty() and fresh.kit.size() == 2 and fresh.kit[0] != fresh.kit[1], "a run starts by choosing one of two triques")
	var tupper := Run.new(9, "roma")
	tupper.kit = ["tupper", "diablito"]
	check(tupper.act({"a": "pick", "i": 0}).is_empty() and tupper.lives == int(content.start.lives) + 5 and tupper.phase == "build", "a trique does what it says")
	fresh.act({"a": "pick", "i": 1}) if fresh.kit[1] != "diablito" else fresh.act({"a": "pick", "i": 0})
	check(not fresh.act({"a": "build", "slot": 99, "id": "taquero"}).is_empty() and not fresh.act({"a": "build", "slot": 0, "id": "broker"}).is_empty(), "only listed neighbors, only on corners")
	check(fresh.act({"a": "build", "slot": 0, "id": "taquero"}).is_empty() and not fresh.act({"a": "build", "slot": 0, "id": "godin"}).is_empty(), "one neighbor per corner")
	var before_sell := fresh.varos
	check(fresh.act({"a": "sell", "slot": 0}).is_empty() and fresh.varos == before_sell + 5, "sending someone home returns half")
	check(not fresh.act({"a": "card", "i": 0}).is_empty(), "no cards before a wave")
	check(fresh.event_id.is_empty(), "the first wave is a normal afternoon")
	# A wave always ends, even with nobody defending.
	var empty := Run.new(5, "roma")
	empty.act({"a": "pick", "i": 0})
	empty.act({"a": "wave"})
	check(empty.report.evicted == 0 and empty.lives == int(content.start.lives) + (5 if empty.trique == "tupper" else 0) - int(empty.report.leaked) and empty.report.leaked == empty.spawns().size(), "with nobody on the corners every gentrifier walks in")
	var lone := Wave.new(content.maps[0].path, [], [{"id": "airbnb", "health": 10, "move": 1, "armor": 0, "reward": 1, "lives": 1}], [])
	lone.run()
	check(lone.done and lone.tick <= Wave.MAX_TICKS and lone.leaked == 1, "a wave that drags on ends at the time limit")
	# Every city event that comes up in Hora Pico does something here.
	for entry in Canon.data().events:
		if Run.matters(entry):
			check(not entry.modes.hora_pico.is_empty(), "%s does something on the street" % entry.id)
	# hora-pico-3: levels, waves called early, the barrio director, surprise actors, more bosses.
	for entry in content.mid_bosses.pool + content.finals:
		check(art.records.has(entry.sprite + "_red") and not entry.arrive.is_empty(), "boss %s has art and something to say" % entry.id)
	for map_entry in content.maps:
		check(not map_entry.has("final") or content.finals.any(func(f: Dictionary) -> bool: return f.id == map_entry.final), "%s: its final boss exists" % map_entry.id)
	var hard := Bot.play(4242, "roma")
	var nightmare := Run.new(4242, "roma", 3)
	check(nightmare.lives == int(content.levels[3].lives) and nightmare.spawns_for(4).reduce(func(sum: int, e: Dictionary) -> int: return sum + int(e.health), 0) > hard.spawns_for(4).reduce(func(sum: int, e: Dictionary) -> int: return sum + int(e.health), 0), "Pesadilla de Renta starts with less patience and tougher gentrifiers")
	var easy := Run.new(77, "roma", 0)
	var same := Run.new(77, "roma", 3)
	for r in [easy, same]:
		r.cleared = 4
		r.lives = 10
		r.varos = 20
	check(same.score() == easy.score() * 2, "Pesadilla de Renta scores twice what Tranqui does for the same run")
	var levelled: Dictionary = JSON.parse_string(JSON.stringify(Bot.play(31, "narvarte", 1, 2).recording()))
	check(int(levelled.level) == 2 and Run.verify(levelled).ok, "a run on Chilango records its level and checks out")
	var cheated: Dictionary = levelled.duplicate(true)
	cheated.level = 9
	check(Run.verify(cheated).reason == "recording_invalid", "a level that doesn't exist is refused")
	var rush := Run.new(11, "roma")
	rush.act({"a": "pick", "i": 0})
	Bot.spend(rush, 1)
	check(rush.can_call_early() and rush.act({"a": "wave", "early": true}).is_empty(), "the first two waves can come together")
	check(rush.report.early and (rush.phase == "over" or (rush.wave == 2 and rush.cleared == 2 and rush.streak == 1)), "two waves at once count as two and start a streak")
	var boss_eve := Run.new(11, "roma")
	boss_eve.wave = 4
	boss_eve.phase = "build"
	check(not boss_eve.can_call_early() and not boss_eve.act({"a": "wave", "early": true}).is_empty(), "nobody calls a boss wave early")
	var stacked := Run.new(5, "roma")
	stacked.act({"a": "pick", "i": 0})
	stacked.varos = 100
	for slot in 3:
		stacked.act({"a": "build", "slot": slot, "id": "taquero"})
	stacked.act({"a": "wave"})
	if stacked.phase == "card":
		stacked.forced_event = ""
		stacked.act({"a": "card", "i": 0 if not Run.card(stacked.offer[0]).effects.any(func(e: Dictionary) -> bool: return e.kind == "event") else 1})
		check(stacked.twist == "inspeccion" or stacked.twist == "predial" or not stacked.event_id.is_empty(), "the director answers three Taqueros")
	var crossing := Wave.new(content.maps[0].path, [], [{"id": "valet", "health": 300, "move": 1000, "armor": 0, "reward": 1, "lives": 1}], [{"kind": "actor", "actor": "gas", "does": "stop", "tick": 3, "ticks": 30, "target": "", "percent": 0, "amount": 0}])
	for i in 10:
		crossing.step()
	check(crossing.enemies[0].d == 200 and crossing.tick == 10, "the gas truck stops the street: two steps, then nothing")
	var dog := Wave.new(content.maps[0].path, [], [{"id": "valet", "health": 300, "move": 1000, "armor": 0, "reward": 1, "lives": 1}], [{"kind": "actor", "actor": "perro", "does": "hurt", "tick": 2, "ticks": 0, "target": "valet", "percent": 34, "amount": 0}])
	dog.step()
	dog.step()
	check(dog.enemies[0].health == 300 - 102, "the street dog chases the Valet")
	# Balance band: the plain mixing bot holds the gentlest street most of the time and
	# the others about half the time; a bot that only hires Bicitaxistas never wins.
	for map_entry in content.maps:
		var won := 0
		var cheap := 0
		var runs := 40
		for i in runs:
			won += 1 if Bot.play((i + 1) * 7919, map_entry.id).won else 0
			cheap += 1 if Bot.play((i + 1) * 7919, map_entry.id, 0).won else 0
		var rate := float(won) / runs
		print("hora pico %s: mixed bot %d%%, cheap bot %d%%" % [map_entry.id, int(rate * 100), cheap * 100 / runs])
		var band: Array = [[0.5, 0.92], [0.3, 0.8], [0.15, 0.65]][int(map_entry.get("tier", 1)) - 1]
		check(rate >= band[0] and rate <= band[1], "%s: the mixed bot wins %d%%, inside its tier's band %s" % [map_entry.id, int(rate * 100), str(band)])
		check(cheap * 100 / runs <= 10, "%s: spamming the cheapest neighbor doesn't win" % map_entry.id)
	if failed:
		quit(1)
	else:
		print("Hora Pico checks passed")
		quit(0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error("FAIL: " + label)
