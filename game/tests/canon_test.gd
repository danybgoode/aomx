extends SceneTree

var failed := false

func _initialize() -> void:
	var loaded := Canon.load_path(Canon.PATH)
	check(loaded.ok, "the shipped canon is valid: " + str(loaded.reason))
	var d: Dictionary = loaded.data
	check(d.archetypes.size() == 12 and d.traits.size() == 9 and d.events.size() >= 12 and d.rivals.size() >= 24 and d.bosses.size() == 2, "the roster has its promised size")
	for role in ["worker", "scout", "melee", "ranged", "armored", "siege", "support"]:
		check(not Canon.for_rts(role).is_empty(), "an archetype fills the RTS role " + role)
	broken("a missing plain rule", func(c: Dictionary) -> void: c.archetypes[0].plain = "")
	broken("a joke repeated as the rule", func(c: Dictionary) -> void: c.events[0].plain = c.events[0].joke)
	broken("an unknown faction", func(c: Dictionary) -> void: c.archetypes[0].faction = "tapatios")
	broken("an unknown ability", func(c: Dictionary) -> void: c.archetypes[1].ability = {"id": "fly"})
	broken("an ability without its number", func(c: Dictionary) -> void: c.archetypes[5].ability = {"id": "opening_stun"})
	broken("an event that skips a mode", func(c: Dictionary) -> void: c.events[2].modes.erase("rts"))
	broken("an event that names a stranger", func(c: Dictionary) -> void: c.events[0].modes.pleito[0]["except"] = ["nobody"])
	broken("a trait nobody can reach", func(c: Dictionary) -> void: c.traits[0].needs = 9)
	broken("a boss built on nobody", func(c: Dictionary) -> void: c.bosses[0].archetype = "nobody")
	broken("a rent that stops rising", func(c: Dictionary) -> void: c.ages[3].rent = 2)
	broken("a duplicate id", func(c: Dictionary) -> void: c.archetypes[1].id = c.archetypes[0].id)
	broken("a silent archetype", func(c: Dictionary) -> void: c.archetypes[3].barks.ability = ["one line"])
	var foraneo := Canon.archetype("foraneo")
	check(Canon.bark(foraneo, "select", 0) != Canon.bark(foraneo, "select", 1), "barks rotate")
	var heard := {}
	for i in foraneo.barks.select.size():
		heard[Canon.fresh(foraneo, "select")] = true
	check(heard.size() == foraneo.barks.select.size(), "every line plays once before any repeats")
	for entry in d.archetypes:
		check(entry.barks.has("merge") and entry.barks.select.size() >= 8, "%s has a fresh pile of lines" % entry.id)
	TranslationServer.set_locale("es")
	check(Canon.bark(foraneo, "select", 0) == "¿Aquí sigue siendo la Roma?", "barks speak Spanish")
	# Both languages carry both lines of everything a player can read.
	for section in ["archetypes", "traits", "events", "ages", "bosses"]:
		for entry in d[section]:
			for key in ["joke", "plain"]:
				check(TranslationServer.translate(entry[key]) != entry[key], "%s has a Spanish %s line" % [entry.id, key])
	var art = preload("res://art_catalog.gd").new()
	art.load_manifest()
	for entry in d.archetypes:
		check(art.records.has(entry.art.portrait), "portrait for " + entry.id)
		for team in ["blue", "red"]:
			var sprite: String = "%s_%s" % [entry.art.sprite, team]
			check(art.records.has(sprite) and art.texture(sprite).get_size() == Vector2(64, 64), "sprite for " + sprite)
			check(art.frame(sprite, "attack") != art.frame(sprite, "idle"), "animated frames for " + sprite)
	if not failed:
		print("Canon checks passed: %d archetypes, %d events" % [d.archetypes.size(), d.events.size()])
	quit(1 if failed else 0)

func broken(label: String, damage: Callable) -> void:
	var copy: Dictionary = Canon.load_path(Canon.PATH).data.duplicate(true)
	damage.call(copy)
	check(not Canon.validate(copy).is_empty(), "rejects " + label)

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)
