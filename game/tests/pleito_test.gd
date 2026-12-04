extends SceneTree

const Battle = preload("res://pocket/pleito/battle.gd")
const Run = preload("res://pocket/pleito/run.gd")
const Bot = preload("res://pocket/pleito/bot.gd")
const FIXTURE := "res://tests/fixtures/pleito-hashes.v1.json"
var failed := false

func _initialize() -> void:
	_battle_rules()
	_market()
	_economy()
	_recordings()
	_runs()
	_hashes()
	if not failed:
		print("Pleito checks passed")
	quit(1 if failed else 0)

func u(id: String, col: int, row: int, star: int = 1) -> Dictionary:
	return {"id": id, "star": star, "col": col, "row": row}

func _battle_rules() -> void:
	var a := Battle.new([u("foraneo", 3, 3), u("godin", 3, 5)], [u("ciclista", 3, 2)], "", 7)
	var b := Battle.new([u("foraneo", 3, 3), u("godin", 3, 5)], [u("ciclista", 3, 2)], "", 7)
	a.run()
	b.run()
	check(a.state_hash() == b.state_hash() and a.winner == 0, "the same fight ends the same way")
	var stunned := Battle.new([u("asambleista", 3, 3)], [u("mirrey", 3, 2)], "", 3)
	while stunned.fighters[1].stun == 0 and stunned.winner == -1:
		stunned.step()
	check(stunned.fighters[1].stun > 1000, "the Asambleísta's first hit stuns")
	var sneaky := Battle.new([u("bicitaxista", 3, 5)], [u("foraneo", 3, 2), u("godin", 1, 0)], "", 3)
	check(sneaky.fighters[0].y < 1500, "the Bicitaxista starts behind the back line")
	var weak := Battle.new([u("repartidor", 3, 3)], [u("mirrey", 3, 2), u("barista", 6, 0)], "", 3)
	weak.step()
	check(weak.fighters[0].target == 2, "the Repartidor hunts whoever is weakest")
	var plain := Battle.new([u("mirrey", 3, 3)], [u("foraneo", 3, 2)], "", 3)
	var grill := Battle.new([u("mirrey", 3, 3), u("influencer", 3, 5)], [u("foraneo", 3, 2)], "", 3)
	check(grill.fighters[0].damage == plain.fighters[0].damage * 120 / 100, "two Regios deal 20% more damage")
	var copies := Battle.count_traits([u("godin", 1, 5), u("godin", 2, 5)])
	check(copies.godin == 1, "two copies of one person are still one person")
	var dark := Battle.new([u("godin", 3, 5)], [u("godin", 3, 0)], "se_fue_la_luz", 3)
	check(dark.fighters[0].damage == 25 and dark.fighters[1].damage == 25, "an event treats both sides the same")
	var drill := Battle.new([u("foraneo", 3, 3)], [u("foraneo", 3, 2)], "simulacro", 3)
	for i in 40:
		drill.step()
	check(drill.fighters[0].health == drill.fighters[0].max, "nobody hits during the drill")
	var boss := Battle.new([u("foraneo", 2, 3), u("foraneo", 3, 3), u("foraneo", 6, 5)], [{"id": "broker", "star": 1, "col": 3, "row": 0, "boss": "desarrollador"}], "", 3)
	check(boss.fighters[3].max == 650, "a boss is two and a half times as tough")
	var seen := {}
	while boss.winner == -1:
		boss.step()
		for event in boss.events:
			seen[event.kind] = true
	check(seen.has("blast"), "the Developer drops something heavy")
	var stall := Battle.new([u("barista", 3, 5, 3)], [u("barista", 3, 0, 3)], "se_fue_el_agua", 3)
	stall.run()
	check(stall.tick <= Battle.MAX_TICKS, "every fight ends")

func _market() -> void:
	var run := Run.new(11)
	check(run.shop.size() == 5 and run.shop.all(func(id: String) -> bool: return int(Canon.archetype(id).cost) <= 2), "only cheap people at the first market")
	run.varos = 50
	run.shop = ["foraneo", "foraneo", "foraneo", "godin", "taquero"]
	for i in 3:
		check(run.act({"a": "buy", "i": i}).is_empty(), "buying copy %d" % i)
	check(run._places_with("foraneo", 2) == ["b0"] and run.bench[1] == null, "three copies merge into one two-star")
	check(run.act({"a": "buy", "i": 0}) != "", "a sold stall stays empty")
	check(run.act({"a": "move", "from": "b0", "to": "3,3"}).is_empty() and run.at("3,3").star == 2, "someone walks onto the street")
	check(run.act({"a": "move", "from": "3,3", "to": "3,1"}) != "", "nobody starts on the rival's side")
	check(run.act({"a": "move", "from": "3,3", "to": "b9"}) != "" and run.act({"a": "move", "from": "3,3", "to": "x"}) != "", "places off the board are refused")
	var before := run.varos
	check(run.act({"a": "sell", "at": "3,3"}).is_empty() and run.varos == before + 3, "a two-star sells for what the copies cost")
	check(run.act({"a": "fight"}) != "", "an empty street can't fight")
	for i in 6:
		run.bench[i] = {"id": "taquero", "star": 1} if i < 2 else {"id": ["godin", "barista", "repartidor", "ciclista"][i - 2], "star": 1}
	run.shop = ["taquero", "asambleista", "", "", ""]
	check(run.act({"a": "buy", "i": 1}) != "", "a full bench refuses a stranger")
	check(run.act({"a": "buy", "i": 0}).is_empty() and run._places_with("taquero", 2).size() == 1, "a full bench still takes the third copy")
	for i in 4:
		run.street["%d,4" % i] = {"id": "ciclista", "star": 1}
	check(run.act({"a": "move", "from": "b3", "to": "5,5"}) != "", "the street has a limit per round")

func _economy() -> void:
	var run := Run.new(5)
	run.varos = 12
	run.round = 4
	run.event_id = "puente"
	run.street = {"3,3": {"id": "mirrey", "star": 3}, "2,3": {"id": "broker", "star": 3}, "3,5": {"id": "contadora", "star": 2}}
	run.rival = {"name": "x", "boss": "", "ghost": false, "board": [u("ciclista", 3, 2)]}
	check(run.act({"a": "fight"}).is_empty() and run.phase == "report" and run.report.won, "a strong crew wins")
	var rows := {}
	for row in run.report.rows:
		rows[row[0]] = row[1]
	check(rows["Base pay"] == 5 and rows["You won the round"] == 1 and rows["Tanda: 1 for every 5 saved"] == 2 and rows["Contadora's payday"] == 2 and rows["Mirreyes put it on the card"] == 3, "every source of income shows: " + str(rows))
	check(rows["Rent"] == -2, "rent belongs to the next age")
	run.event_id = "subio_la_renta"
	check(run.rent() == 2, "an event can raise the rent")
	var loser := Run.new(5)
	loser.street = {"3,3": {"id": "ciclista", "star": 1}}
	loser.rival = {"name": "x", "boss": "", "ghost": false, "board": [u("mirrey", 3, 2, 3), u("broker", 2, 0, 3)]}
	loser.act({"a": "fight"})
	check(not loser.report.won and loser.lives == 7, "a loss costs one plus everyone left standing")

func _recordings() -> void:
	var run := Bot.play(42)
	var record: Dictionary = JSON.parse_string(JSON.stringify(run.recording()))
	var checked := Run.verify(record)
	check(checked.ok and checked.score == run.score(), "a recorded run rebuilds from JSON: " + str(checked))
	var tampered := record.duplicate(true)
	tampered.result.score = 99999
	check(Run.verify(tampered).get("reason") == "result_mismatch", "a claimed score must match")
	tampered = record.duplicate(true)
	tampered.seed = 43
	check(not Run.verify(tampered).ok, "another seed is another run")
	tampered = record.duplicate(true)
	tampered.actions = tampered.actions.slice(0, 5)
	check(Run.verify(tampered).get("reason") == "unfinished", "half a run never ranks")
	tampered = record.duplicate(true)
	tampered.actions.insert(0, {"a": "gift", "varos": 99})
	check(Run.verify(tampered).get("reason") == "illegal_action", "made-up actions are refused")
	var ghosts := {"2": {"name": "Vecina 12", "board": [{"id": "foraneo", "star": 2, "col": 1, "row": 3}]}}
	var haunted := Run.new(9, ghosts)
	haunted.street = {"3,3": {"id": "mirrey", "star": 3}}
	haunted.act({"a": "fight"})
	haunted.act({"a": "next"})
	check(haunted.rival.ghost and haunted.rival.board[0].col == 5 and haunted.rival.board[0].row == 2, "a neighbour's board faces ours")
	check(Run.check_ghosts({"2": {"name": "x", "board": [{"id": "dragon", "star": 1, "col": 1, "row": 3}]}}) == "ghost_invalid", "a made-up ghost is refused")

func _runs() -> void:
	var won := [0, 0, 0]
	var rounds := [0, 0, 0]
	var ticks := 0
	var fights := 0
	for skill in 3:
		for seed in range(1, 41):
			var run := Bot.play(seed * 977, skill)
			won[skill] += 1 if run.won else 0
			rounds[skill] += run.round
			check(Run.verify(run.recording()).ok if seed % 20 == 0 else true, "bot run %d verifies" % seed)
	print("Bot wins of 40 by skill: ", won, " average round ", rounds.map(func(value: int) -> float: return value / 40.0))
	check(won[2] > won[0] and won[2] >= 8 and won[2] <= 34, "playing well pays, and the run is neither free nor hopeless")

func _hashes() -> void:
	var cases := {}
	for seed in [1, 77, 4242]:
		cases[str(seed)] = Bot.play(seed).state_hash()
	if OS.get_environment("GENERATE_PLEITO_HASHES") == "1":
		print("PLEITO_HASH_JSON=", JSON.stringify({"rules": Run.RULES_VERSION, "canon": Canon.data().canon_id, "cases": cases}))
		return
	var fixture: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	check(fixture is Dictionary and fixture.get("rules") == Run.RULES_VERSION and fixture.get("cases") == cases, "runs hash the same on every platform (update the fixture and RULES_VERSION together)")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
