extends SceneTree
## A mission's own link: the moment comes within half a minute, both sides start alike, and the match saves, replays and
## scores like any other. Ordinary matches don't change.

const Skirmish = preload("res://skirmish.gd")
const Save = preload("res://skirmish_persistence.gd")
const Replay = preload("res://skirmish_replay.gd")
const Score = preload("res://rts_score.gd")
const MissionLinks = preload("res://mission_links.gd")
const RulesContent = preload("res://rules_content.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + text)

func _match(map: String, level: String = "learner", moment: bool = true) -> RefCounted:
	return Skirmish.new("regios", {}, 7, level, map, "poblanos", "", "la_roma", false, true, 0, moment)

func _run() -> void:
	for key: String in MissionLinks.ALL:
		var link: Dictionary = MissionLinks.ALL[key]
		check(RulesContent.HAPPENINGS[link.map] == link.event, "%s is played where it happens" % key)
		for level in RulesContent.AI_LEVELS:
			_moment(key, link, level)
		_history(key, link)
	# Nothing else changes, and a moment needs its map.
	var plain := _match("insurgentes", "standard", false)
	check(not plain.snapshot().has("moment") and plain.city_tick() == 0 and not plain.is_timed(), "an ordinary match says nothing about moments")
	check(MissionLinks.of(plain) == "", "and is no mission")
	check(not Skirmish.moment_allowed("la_roma", "", "la_roma", false, true) and not Skirmish.moment_allowed("insurgentes", "", "conquest", false, true), "no moment without its map or in Conquest")
	await _client()
	print("mission links: %s" % ("ok" if failures == 0 else "%d failures" % failures))
	quit(1 if failures else 0)

func _moment(key: String, link: Dictionary, level: String) -> void:
	var game := _match(link.map, level)
	check(MissionLinks.of(game) == key, "the match knows its mission")
	var fighters := [0, 0]
	for e in game.entities.values():
		if e.kind in Skirmish.COMBAT_KINDS:
			fighters[e.side] += 1
	check(fighters[0] == 3 and fighters[1] == 3, "%s: three fighters each (%s)" % [key, fighters])
	check(game.is_visible(Skirmish.HUMAN, game._point(game.content.map.district_min)), "%s: the center is in sight" % key)
	var began := -1
	while game.tick_number < 400 and game.result == "":
		game.tick()
		var event: Dictionary = game.city_event()
		check(event.is_empty() or event.id == link.event, "%s: nothing else comes first (%s)" % [key, event.get("id", "")])
		if began == -1 and event.get("left", 0) > 0:
			began = game.tick_number
	check(began == RulesContent.MOMENT_LEAD, "%s at %s: it starts at %d" % [key, level, began])

func _history(key: String, link: Dictionary) -> void:
	var game := _match(link.map)
	for turn in 700:
		game.tick()
		if turn == 50:
			for id in game.entities.keys():
				if game.entities[id].side == Skirmish.HUMAN and game.entities[id].kind in Skirmish.COMBAT_KINDS:
					game.issue(Skirmish.HUMAN, "attack_move", id, game._point(game.content.map.district_min))
	# Saved half way and opened again, it goes on just the same.
	var kept: Variant = JSON.parse_string(JSON.stringify(Save.capture(game, "solo_" + "a".repeat(32))))
	var opened := Save.restore(kept)
	check(opened.ok, "%s: a saved match opens (%s)" % [key, opened.get("reason", "")])
	if not opened.ok:
		return
	check(opened.game.moment and opened.game.time_left() == game.time_left(), "%s: on the same clock" % key)
	for turn in 300:
		game.tick()
		opened.game.tick()
	check(opened.game.state_hash() == game.state_hash(), "%s: and plays the same" % key)
	while game.result == "":
		game.tick()
	check(game.tick_number <= int(game.content.objectives.draw_tick) - game.head_start, "%s: the clock ends it" % key)
	check(Replay.verify(JSON.parse_string(JSON.stringify(Replay.record(game)))).ok, "%s: the replay agrees" % key)
	var packed := Score.pack(game, "solo_" + "b".repeat(32))
	check(packed.get("moment") == true and Score.verify(packed).get("ok") == true, "%s: the host scores it" % key)
	packed.erase("moment")
	check(Score.verify(packed).get("reason") == "header_mismatch", "%s: nobody passes it off as an ordinary match" % key)
	var wrong: Dictionary = kept.duplicate(true)
	wrong.state.moment = false
	check(Save.restore(wrong, true, false).get("reason") == "state_moment_invalid", "%s: a save can't half say it" % key)

func _client() -> void:
	var client = load("res://skirmish_main.tscn").instantiate()
	client.autosave_path = "user://mission-links-test.json"
	root.add_child(client)
	await process_frame
	client.mission_link = "emos"
	client._press_start()
	await process_frame
	check(client.sim.moment and client.sim.map_id == "insurgentes" and not client.choosing_faction, "the link starts its mission")
	check(client.sim.ai_difficulty == "learner" or client.learned, "a first battle is a kind one")
	check(client.selected_ids.size() == 3, "your people are already picked")
	check(not client.hud_ui.lesson.teaching(), "no lessons in the middle of it")
	client._restart_match()
	check(client.sim.moment and client.sim.map_id == "insurgentes", "try again is the same mission")
	client._show_setup()
	client.mission_link = "ajolote"
	client._setup_navigation_action("quick")
	check(client.mission_link == "", "choosing something else forgets the link")
	client.queue_free()
	await process_frame
