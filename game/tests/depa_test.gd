extends SceneTree

# The apartment meta: stages, unlocks, cosmetics, the quincena chest and moving out,
# plus the locked market it feeds into Pleito and the server check of that list.
const Profile = preload("res://pocket/profile.gd")
const Depa = preload("res://pocket/depa.gd")
const Run = preload("res://pocket/pleito/run.gd")
const Bot = preload("res://pocket/pleito/bot.gd")
var failed := false

func _initialize() -> void:
	var path := "user://depa-test-%d.json" % Time.get_ticks_usec()
	var profile := Profile.new(path)
	var depa := Depa.new(profile)
	check(depa.stage() == 0 and depa.owns("skin_asfalto") and depa.owns("frame_sencillo"), "a new player starts in the rooftop room with the basics")
	check(Depa.STAGES.size() == Canon.data().ages.size(), "one apartment stage per canon age")
	var locked := depa.locked()
	var later: Array = Canon.data().archetypes.filter(func(who: Dictionary) -> bool: return who.unlock_age != Canon.data().ages[0].id).map(func(who: Dictionary) -> String: return str(who.id))
	locked.sort()
	later.sort()
	check(locked == later, "the rooftop room has met only the first age's people")
	var reward := depa.finished(false)
	check(reward.xp == Depa.XP_FINISHED and reward.items == ["decor_medallon"] and not reward.stage_up, "a finished match earns experience and the first decor")
	check(depa.finished(true, true).xp == Depa.XP_FINISHED + Depa.XP_WON + Depa.XP_DAILY and depa.owns("frame_chile"), "a daily win earns more and the first win ring")
	check(not depa.chest_ready(1796083200), "no chest before the Narvarte flat")
	var climbed := {}
	while depa.stage() < 2:
		climbed = depa.finished(false)
	check(climbed.stage_up and depa.owns("skin_banqueta") and depa.owns("decor_carrito") and depa.owns("skin_adoquin"), "moving up hands out each stage's gifts")
	check(depa.locked().is_empty() or depa.locked().all(func(id: String) -> bool: return depa.ages_index(id) > 2), "the Narvarte flat has met every age up to Godín")
	check(depa.equip("skin_banqueta") and depa.state.skin == "skin_banqueta" and not depa.equip("skin_parque"), "only owned looks can be used")
	check(depa.toggle_wall("decor_medallon") and depa.toggle_wall("decor_carrito") and "decor_carrito" in depa.state.wall, "decor hangs on the wall")
	# 2027-01-04 was a Monday in Mexico City; the Sunday before is the old week.
	var monday := 1799042400
	check(Depa.week(monday) == Depa.week(monday - 3600) + 1 and Depa.week(monday) == Depa.week(monday + 6 * 86400), "the quincena week turns on Monday in Mexico City")
	check(depa.chest_ready(monday), "a chest waits in the Narvarte flat")
	var pick := depa.chest_pick(monday)
	var got := depa.open_chest(monday)
	check(not got.is_empty() and got == pick and depa.owns(got) and not depa.chest_ready(monday + 86400) and depa.chest_ready(monday + 7 * 86400), "one chest a week, with something new")
	check(not depa.can_move_out() and not depa.move_out(), "you can only move out from the rooftop bar")
	while depa.stage() < 3:
		depa.finished(true)
	check(depa.owns("frame_oro") and depa.owns("skin_parque") and depa.locked().is_empty(), "the rooftop bar has met everyone")
	depa.toggle_wall("decor_jacaranda") if depa.owns("decor_jacaranda") else null
	check(depa.move_out() and depa.stage() == 0 and int(depa.state.moves) == 1 and depa.owns("frame_mudanza") and depa.locked().is_empty() and depa.state.wall.size() <= 2, "moving out keeps the collection and everyone you've met")
	# Saved, reloaded and imported progress keeps only well-formed apartment state.
	var again := Depa.new(Profile.new(path))
	check(again.state == depa.state, "the apartment survives a reload")
	check(not depa.earn_cibeles(4, 5) and not depa.owns("decor_cibeles"), "four days in a week isn't the fountain yet")
	check(depa.earn_cibeles(5, 5) and depa.owns("decor_cibeles") and not depa.earn_cibeles(7, 5), "five days earn the Cibeles fountain, once")
	check(Depa.clean(depa.state).owned.has("decor_cibeles"), "the fountain survives a reload")
	var forged := Depa.clean({"xp": -5, "owned": ["frame_oro", "nope", 3], "skin": "skin_parque", "frame": "frame_oro", "wall": ["frame_oro"], "best_stage": 99})
	check(forged.xp == 0 and forged.frame == "frame_oro" and forged.skin == "skin_asfalto" and forged.wall.is_empty() and forged.best_stage == 3, "a damaged or edited apartment is cleaned on load")
	# The locked market: never sells someone you haven't met, and checks out on the host.
	var lock := ["broker", "contadora", "influencer", "mirrey"]
	var run := Bot.play(4242, 2, {}, "", lock)
	var record := run.recording()
	check(record.locked == lock and Run.verify(record).ok, "a run with a locked market replays and verifies")
	var shown := []
	var fresh := Run.new(4242, {}, lock)
	for i in 40:
		shown.append_array(fresh.shop)
		fresh.act({"a": "reroll"}) if fresh.varos > 0 else null
	check(not shown.any(func(id: Variant) -> bool: return str(id) in lock), "locked people never come to the market")
	var tampered := record.duplicate(true)
	tampered.erase("locked")
	check(not Run.verify(tampered).ok, "dropping the locked list breaks the replay")
	for bad in [["taquero"], "broker", ["broker", "broker"], ["nobody"]]:
		var forged_record := record.duplicate(true)
		forged_record.locked = bad
		check(Run.verify(forged_record).get("reason") == "recording_invalid", "a bad locked list is refused: %s" % str(bad))
	check(not Run.new(9).recording().has("locked"), "a full market records nothing extra")
	_rooms()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if failed:
		quit(1)
	else:
		print("Depa checks passed")
		quit(0)

## The idle layer: rooms fill while you're away, stop at 8 hours, pay for upgrades and rent.
func _rooms() -> void:
	var path := "user://depa-rooms-%d.json" % Time.get_ticks_usec()
	var depa := Depa.new(Profile.new(path))
	var t := 1799042400 + 3600 # a Monday morning in Mexico City
	depa.start_clock(t)
	check(depa.per_hour() == 4 and depa.pending(t + 1800) == 2, "a new kitchen makes 4 an hour")
	check(depa.pending(t + 20 * 3600) == 32 and depa.full(t + 9 * 3600) and not depa.full(t + 3600), "rooms stop filling at 8 hours")
	check(depa.collect(t + 20 * 3600).got == 32 and int(depa.state.varos) == 32 and depa.pending(t + 20 * 3600) == 0, "collecting banks it and restarts the rooms")
	check(depa.collect(t).got == 0 and depa.pending(t + 3600) == 4, "a clock moved back pays nothing and restarts the rooms")
	check(depa.upgrade("sala", t + 3600).is_empty(), "the living room waits for the flat with roommates")
	var xp := int(depa.state.xp)
	check(not depa.upgrade("cocina", t + 3600).is_empty() and int(depa.state.rooms.cocina) == 2 and int(depa.state.varos) == 32 + 4 - 24 and int(depa.state.xp) == xp + Depa.UPGRADE_XP, "an upgrade banks the room first, costs Varos and moves you up")
	check(depa.upgrade("cocina", t + 3600).is_empty(), "no upgrade without the Varos")
	check(not depa.owns("decor_medallon"), "upgrades don't count as matches")
	while depa.stage() < 1:
		depa.finished(false)
	depa.state.varos = 100
	var paid := depa.collect(t + 7 * 86400)
	check(paid.got == 64 and paid.rent == Depa.RENT[1] and int(depa.state.varos) == 100 + 64 - Depa.RENT[1], "rent is charged at the first collection of a new week")
	check(depa.collect(t + 7 * 86400 + 60).rent == 0, "rent is charged once a week")
	depa.state.varos = 5
	depa.state.collected_at = t + 14 * 86400
	var short := depa.collect(t + 14 * 86400)
	check(short.got == 0 and short.rent == 5 and short.rent_due == Depa.RENT[1] and int(depa.state.varos) == 0, "the landlord never takes more than you have")
	var day := t + 3 * 86400
	depa.finished(true, true, day)
	check(depa.daily_done(day) and not depa.daily_done(day + 86400), "today's chamba is marked as played for the Mexico City day")
	check(Depa.cdmx_day(1799042400) == "2027-01-04" and Depa.cdmx_day(1799042400 - 1) == "2027-01-03", "the day turns at midnight in Mexico City")
	var forged := Depa.clean({"varos": -9, "rooms": {"cocina": 0, "sala": 99, "azotea": "x"}, "daily_day": 7})
	check(forged.varos == 0 and forged.rooms.cocina == 1 and forged.rooms.sala == Depa.MAX_LEVEL and forged.rooms.azotea == 0 and forged.daily_day == "", "edited rooms are cleaned on load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error("FAIL: " + label)
