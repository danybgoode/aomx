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
	# hora-pico-4 (slices 19 and 20): visitors arrive before they act, offers you can take
	# before the wave, each street's regular, and critters with one small effect each.
	var path0: Array = content.maps[0].path
	var walker := {"id": "valet", "health": 3000, "move": 1000, "armor": 0, "reward": 1, "lives": 1}
	var truck := Wave.new(path0, [], [walker], [{"kind": "actor", "actor": "gas", "does": "stop", "tick": 2, "ticks": 30, "lead": 5, "deal": "", "push": 500, "attack_speed": 100, "target": "", "percent": 0, "amount": 0}])
	var announced := -1
	var arrived := -1
	for i in 12:
		truck.step()
		if truck.events.any(func(ev: Dictionary) -> bool: return ev.kind == "actor") and announced < 0:
			announced = truck.tick
		if truck.events.any(func(ev: Dictionary) -> bool: return ev.kind == "actor_act") and arrived < 0:
			arrived = truck.tick
	check(announced == 2 and arrived == 7 and truck.enemies[0].d == 600, "the gas truck is announced, arrives five ticks later, and only then stops the street (%d, %d, %d)" % [announced, arrived, truck.enemies[0].d])
	var honked := Wave.new(path0, [], [walker], [{"kind": "actor", "actor": "gas", "does": "stop", "tick": 2, "ticks": 30, "lead": 6, "deal": "honk", "push": 500, "attack_speed": 100, "target": "", "percent": 0, "amount": 0}])
	for i in 8:
		honked.step()
	check(honked.enemies[0].d == 800 - 500 and honked.stopped_until == 0, "with a honk the truck pushes the leader back half a block and doesn't stop the street")
	var crew := [{"slot": 0, "col": 2, "row": 1, "id": "taquero", "star": 1}]
	var snack := Wave.new(path0, crew, [walker], [{"kind": "actor", "actor": "tamalero", "does": "stop", "tick": 1, "ticks": 20, "lead": 2, "deal": "tamales", "push": 0, "attack_speed": 120, "target": "", "percent": 0, "amount": 0}])
	for i in 3:
		snack.step()
	check(int(snack.towers[0].speed) == 120, "tamales make the crew work 20% faster from the moment he parks")
	var lying := Wave.new(path0, [], [walker], [{"kind": "critter", "critter": "tlacuache", "does": "stop_front", "tick": 3, "ticks": 10, "amount": 0}])
	for i in 8:
		lying.step()
	check(lying.enemies[0].d == 200, "the tlacuache plays dead and the leader stops behind it")
	var thief := Wave.new(path0, [], [walker], [{"kind": "critter", "critter": "ardilla", "does": "varos", "tick": 2, "ticks": 0, "amount": 1}])
	thief.step()
	thief.step()
	check(thief.earned == 1, "the ardilla brings you a Varo")
	var guard := Wave.new(path0, [], [{"id": "valet", "health": 3000, "move": 20000, "armor": 0, "reward": 1, "lives": 2}, {"id": "valet", "health": 3000, "move": 20000, "armor": 0, "reward": 1, "lives": 2}], [{"kind": "critter", "critter": "xolo", "does": "leak_discount", "tick": 1, "ticks": 0, "amount": 1}])
	guard.run()
	check(guard.leaked == 3, "the Xolo spares one patience on the next one who gets in, once (%d)" % guard.leaked)
	var axolotl := Wave.new(path0, [], [walker], [{"kind": "critter", "critter": "ajolote", "does": "lives", "tick": 1, "ticks": 0, "amount": 2}])
	axolotl.step()
	check(axolotl.healed == 2, "the Ajolote gives two patience back")
	# The offer: only with a visitor who has one, only before the wave, once, and paid for.
	var none := Run.new(3, "roma")
	none.act({"a": "pick", "i": 0})
	none.actor = ""
	check(not none.act({"a": "deal"}).is_empty(), "no visitor, no offer")
	var seen := {}
	var tamales := 0
	for n in 400:
		var r := Run.new(n * 31 + 5, "roma")
		r.wave = 2
		r._roll_event()
		if not r.actor.is_empty():
			seen[r.actor] = int(seen.get(r.actor, 0)) + 1
		if r.actor == "tamalero" and tamales == 0:
			tamales = n * 31 + 5
	check(int(seen.get("tamalero", 0)) > int(seen.get("gas", 0)) * 2, "Roma's regular, the tamalero, comes by more often than the others (%s)" % str(seen))
	var buyer := Run.new(tamales, "roma")
	buyer.wave = 2
	buyer._roll_event()
	buyer.phase = "build"
	buyer.varos = 10
	check(buyer.actor == "tamalero" and buyer.act({"a": "deal"}).is_empty() and buyer.varos == 7 and buyer.deal, "buying tamales costs three Varos")
	check(not buyer.act({"a": "deal"}).is_empty(), "the offer is taken once")
	check(buyer.effects().any(func(effect: Dictionary) -> bool: return effect.kind == "actor" and effect.deal == "tamales"), "the wave knows you bought tamales")
	# A whole run where the bot takes every offer still checks out.
	var taker := Run.new(4242, "roma")
	while taker.phase != "over":
		if taker.phase == "pick":
			taker.act({"a": "pick", "i": 0})
			continue
		if taker.phase == "card":
			taker.act({"a": "card", "i": 0})
			continue
		Bot.spend(taker, 1)
		taker.act({"a": "deal"})
		taker.act({"a": "wave"})
	var took: Dictionary = JSON.parse_string(JSON.stringify(taker.recording()))
	check(took.actions.any(func(action: Dictionary) -> bool: return action.a == "deal") and Run.verify(took).ok, "a run that takes offers records them and checks out")
	# Critters come by their own rules: the ajolote only in the rain and once a run.
	var rainy := 0
	for n in 300:
		var r := Run.new(n * 4 + 3, "roma") # seed % 4 == 3: rain
		var met := 0
		for w in range(1, 11):
			r.wave = w
			r._roll_event()
			met += 1 if r.critter == "ajolote" else 0
		check(met <= 1, "the Ajolote comes at most once a run")
		rainy += met
		var dry := Run.new(n * 4 + 1, "roma") # rush hour
		for w in range(1, 11):
			dry.wave = w
			dry._roll_event()
			check(dry.critter != "ajolote" and dry.critter != "xolo", "no Ajolote without rain, no Xolo by day")
	check(rainy > 0, "the Ajolote does come in the rain")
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
	_check_mid_wave_hires()
	_check_glyphs()
	_check_bits()
	if failed:
		quit(1)
	else:
		print("Hora Pico checks passed")
		quit(0)

## Slice 25 (hora-pico-5): neighbors hired during a wave join at their tick, are paid from
## what you had plus what the wave paid so far, and the run checks out on the host.
func _check_mid_wave_hires() -> void:
	var fresh := func() -> Run:
		var r := Run.new(4242, "roma", 1)
		r.act({"a": "pick", "i": 0})
		r.act({"a": "build", "slot": 0, "id": "taquero"})
		return r
	var free_slot := func(r: Run) -> int:
		for slot in r.street().slots.size():
			if not r.towers.has(slot):
				return slot
		return -1
	# What the screen does: play the wave, hire at tick 15, settle at the end.
	var live: Run = fresh.call()
	var slot: int = free_slot.call(live)
	var funds := live.wave_funds()
	var price := int(Run.defender("bicitaxista").price)
	check(funds >= price, "the test run can afford a Bicitaxista mid-wave")
	var screen = live.make_wave()
	while screen.tick < 15:
		screen.step()
	var at: Array = live.street().slots[slot]
	screen.hire({"slot": slot, "col": int(at[0]), "row": int(at[1]), "id": "bicitaxista", "star": 1})
	screen.run()
	var hires := [{"tick": 15, "slot": slot, "id": "bicitaxista"}]
	check(live.act({"a": "wave", "hires": hires}).is_empty(), "a hire during the wave is legal")
	check(live.towers.has(slot) and live.towers[slot].id == "bicitaxista", "the mid-wave hire stays for the next waves")
	check(int(live.report.ticks) == int(screen.tick) and int(live.report.evicted) == int(screen.evicted) and int(live.report.leaked) == int(screen.leaked), "the rules replay the hire at its tick: same wave as on screen")
	var without: Run = fresh.call()
	without.act({"a": "wave"})
	check(int(without.report.evicted) <= int(live.report.evicted), "an extra neighbor never evicts fewer (%d vs %d)" % [int(without.report.evicted), int(live.report.evicted)])
	# Illegal hires change nothing.
	var poor: Run = fresh.call()
	var before_varos := poor.varos
	check(poor.act({"a": "wave", "hires": [{"tick": 1, "slot": slot, "id": "taquero"}, {"tick": 2, "slot": free_slot.call(poor) + 1, "id": "taquero"}, {"tick": 3, "slot": free_slot.call(poor) + 2, "id": "taquero"}, {"tick": 4, "slot": free_slot.call(poor) + 3, "id": "taquero"}]}) == "Not enough Varos.", "you can't hire what you can't pay for yet")
	check(poor.phase == "build" and poor.varos == before_varos and poor.towers.size() == 1, "a refused wave changes nothing")
	check(poor.act({"a": "wave", "hires": [{"tick": 5, "slot": 0, "id": "godin"}]}) == "Nobody can stand there.", "a taken corner can't be hired mid-wave")
	check(poor.act({"a": "wave", "hires": [{"tick": 9, "slot": slot, "id": "godin"}, {"tick": 4, "slot": slot + 1, "id": "godin"}]}) == "Unknown move.", "hires must come in tick order")
	check(poor.act({"a": "wave", "hires": [{"tick": 99999, "slot": slot, "id": "godin"}]}) == "The wave was over by then.", "no hires after the wave is over")
	check(not poor.act({"a": "wave", "hires": [{"tick": 2.5, "slot": slot, "id": "godin"}]}).is_empty(), "a tick is a whole number")
	# The whole run, with the mid-wave hire, checks out on the host.
	const HPBot = preload("res://pocket/hora_pico/bot.gd")
	while live.phase != "over":
		if live.phase == "card":
			live.act({"a": "card", "i": 0})
			continue
		HPBot.spend(live, 1)
		live.act({"a": "wave"})
	var verdict := Run.verify(JSON.parse_string(JSON.stringify(live.recording())))
	check(verdict.ok, "a run with a mid-wave hire verifies after a JSON round trip: %s" % str(verdict))

## Slice 32 (hora-pico-7): the Airbnb host stops for a selfie, the Valet cuts through a parking lot
## unless a Bicitaxista is watching, and the Broker's SE VENDE board blocks a corner until a hire covers it.
func _check_bits() -> void:
	var path := [[0, 0], [0, 6]]
	var walker := func(id: String) -> Dictionary: return {"id": id, "health": 5000, "move": 1000, "armor": 0, "reward": 1, "lives": 1}
	var selfie := Wave.new(path, [], [walker.call("airbnb")], [])
	var posed := -1
	while not selfie.done and posed < 0:
		selfie.step()
		if selfie.events.any(func(event: Dictionary) -> bool: return event.kind == "selfie"):
			posed = int(selfie.enemies[0].d)
	var still := true
	for i in Wave.SELFIE_TICKS - 1:
		selfie.step()
		still = still and int(selfie.enemies[0].d) == posed
	selfie.step()
	selfie.step()
	check(posed >= 2700 and still and int(selfie.enemies[0].d) > posed, "an Airbnb host stops for a selfie partway down the street, then walks on")
	var cut := Wave.new(path, [], [walker.call("valet")], [])
	var jump: Dictionary = {}
	while not cut.done and jump.is_empty():
		cut.step()
		for event in cut.events:
			if event.kind == "shortcut":
				jump = event
	check(not jump.is_empty() and int(jump.to) - int(jump.from) == Wave.SHORTCUT, "a Valet with nobody watching cuts two tiles through a parking lot")
	var watched := Wave.new(path, [{"slot": 0, "col": 1, "row": 2, "id": "bicitaxista", "star": 1}], [walker.call("valet")], [])
	var blocked := false
	var skipped := false
	while not watched.done:
		watched.step()
		blocked = blocked or watched.events.any(func(event: Dictionary) -> bool: return event.kind == "shortcut_blocked")
		skipped = skipped or watched.events.any(func(event: Dictionary) -> bool: return event.kind == "shortcut")
	check(blocked and not skipped, "a Bicitaxista in reach stops the Valet's shortcut")
	var lot := Wave.new(path, [{"slot": 1, "col": 1, "row": 3, "id": "taquero", "star": 1}], [walker.call("broker")], [], [[5, 3], [1, 3]])
	var idle := true
	var planted := -1
	while not lot.done:
		lot.step()
		for event in lot.events:
			if event.kind == "board":
				planted = int(event.slot)
			elif event.kind == "shot" and planted == 1 and lot.boards.has(1):
				idle = false
	check(planted == 1 and idle, "a Broker plants SE VENDE on the corner he passes, not one across the street, and whoever stands there stops working")
	var fought := Wave.new(path, [{"slot": 1, "col": 1, "row": 5, "id": "godin", "star": 3}], [{"id": "broker", "health": 300, "move": 1000, "armor": 0, "reward": 1, "lives": 1}], [], [[1, 3], [1, 5]])
	var raised := -1
	var lowered := -1
	while not fought.done:
		fought.step()
		for event in fought.events:
			if event.kind == "board":
				raised = fought.tick
			elif event.kind == "board_down":
				lowered = fought.tick
	check(raised > 0 and lowered > raised and lowered - raised < Wave.BOARD_TICKS and fought.evicted == 1, "sending the Broker home takes his board down early")
	var stubborn := Wave.new(path, [], [walker.call("broker")], [], [[1, 3]])
	var up := -1
	var gone := -1
	while not stubborn.done:
		stubborn.step()
		for event in stubborn.events:
			if event.kind == "board":
				up = stubborn.tick
			elif event.kind == "board_down":
				gone = stubborn.tick
	check(up > 0 and gone - up == Wave.BOARD_TICKS, "a board comes down on its own after two seconds")
	var run := Run.new(5, "roma")
	run.act({"a": "pick", "i": 0})
	var fight := run.make_wave()
	fight.boards = [0]
	check(fight.boards.has(0) and run.make_wave().boards.is_empty(), "boards don't outlast their wave")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error("FAIL: " + label)

## Slice 27: browsers give Godot no system font, so every symbol Hora Pico draws must ship in one
## of ours (the street entry's "▼" and the stat lines' "▲" showed as boxes on the Web).
func _check_glyphs() -> void:
	var fonts: Array[Font] = [load("res://assets/fonts/noto-symbols-subset.woff2"), load("res://assets/fonts/anton-latin.woff2"), ThemeDB.fallback_font]
	for file in ["res://pocket/hora_pico/field.gd", "res://pocket/hora_pico/hora_pico.gd", "res://content/hora_pico.v1.json"]:
		var missing := {}
		for line in FileAccess.get_file_as_string(file).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for i in line.length():
				var c := line.unicode_at(i)
				if c >= 0x2000 and not fonts.any(func(font: Font) -> bool: return font.has_char(c)):
					missing[char(c)] = true
		check(missing.is_empty(), "%s only uses symbols our fonts have (missing: %s)" % [file.get_file(), "".join(missing.keys())])
