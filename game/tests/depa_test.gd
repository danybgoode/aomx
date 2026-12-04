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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if failed:
		quit(1)
	else:
		print("Depa checks passed")
		quit(0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error("FAIL: " + label)
