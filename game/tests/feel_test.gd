extends "res://tests/touch_hands_test.gd"
## Feel: a fight is seen, heard and felt, it is drawn cheaply, and none of it touches the match.

func _run() -> void:
	root.size = Vector2i(844, 390)
	await _blows()
	await _plain()
	await _orders()
	await _switch()
	await _cheap()
	if not failed:
		print("Feel checks passed")
	quit(1 if failed else 0)

func _start() -> void:
	await _open()
	client._set_hands(true)
	client.feel.vibration = true
	client._set_reduced_effects(false)
	client.reduced_motion = false

## Two of each side, face to face, in the middle of the screen.
func _face_off() -> Array[int]:
	var sim = client.sim
	var ids: Array[int] = []
	var spots := _free_spots(sim.entities[sim._find(Skirmish.HUMAN, "command_post")].pos + Vector2i(5, 5), 4)
	for i in 4:
		ids.append(sim._add_entity(i % 2, "melee", spots[i]))
	sim._refresh_visibility()
	client._navigate_minimap(spots[0])
	client._step_feel()
	return ids

func _blows() -> void:
	await _start()
	var feel = client.feel
	var ids := _face_off()
	var sim = client.sim
	check(feel.blows.is_empty() and feel.heard.is_empty(), "nothing lands before the first blow")
	var before: int = feel.buzzes
	sim.entities[ids[1]].hp -= 3
	sim.tick_number += 1
	client._step_feel()
	check(feel.blows.size() == 1 and "golpe" in feel.heard, "a blow you land is seen and heard")
	check(feel.buzzes == before, "your hand only buzzes for your own people")
	sim.entities[ids[0]].hp -= 3
	sim.tick_number += 1
	client._step_feel()
	check(feel.buzzes == before + 1, "a blow you take is felt")
	sim.entities[ids[2]].hp -= 3
	sim.tick_number += 1
	client._step_feel()
	check(feel.buzzes == before + 1, "a brawl doesn't buzz without a rest")
	sim.entities.erase(ids[1])
	sim.tick_number += 1
	client._step_feel()
	check(feel.heard[0] == "cae" and feel.shake == 0.0, "somebody going down is heard first and the street stays still")
	var post: int = sim._find(Skirmish.HUMAN, "command_post")
	sim.entities[post].hp -= 5
	sim.tick_number += 1
	client._step_feel()
	check("muro" in feel.heard, "a wall sounds like a wall")
	sim.tick_number -= 5
	for id in [ids[0], ids[2]]:
		sim.entities[id].hp += 3
	sim.entities[post].hp += 5
	var whole: String = sim.state_hash()
	client._step_feel()
	check(sim.state_hash() == whole, "feeling a fight never changes it")
	# Loading or rewinding is not a massacre.
	sim.entities[ids[0]].hp -= 10
	sim.tick_number += 500
	client._step_feel()
	check(feel.heard.is_empty(), "a jump in time makes no noise")
	# Somebody who takes the Metro has not fallen.
	var rider: Dictionary = sim.entities[ids[0]]
	sim.metro_riders.append({"entity": rider, "arrival": sim.tick_number + 100, "exit": rider.pos})
	sim.entities.erase(ids[0])
	sim.tick_number += 1
	client._step_feel()
	check("cae" not in feel.heard, "taking the Metro is not falling")
	client.queue_free()

func _plain() -> void:
	await _start()
	var ids := _face_off()
	client._set_reduced_effects(true)
	client.sim.entities[ids[1]].hp -= 3
	client.sim.tick_number += 1
	client._step_feel()
	check(client.feel.blows.is_empty() and "golpe" in client.feel.heard, "with fewer effects a blow only sounds")
	client.sim.entities.erase(client.sim._find(Skirmish.HUMAN, "command_post"))
	client.sim.tick_number += 1
	client._step_feel()
	check(client.feel.shake == 0.0 and client.position == Vector2.ZERO, "with fewer effects the street never shakes")
	client.queue_free()

func _orders() -> void:
	await _start()
	var ids := _face_off()
	client._set_selection([ids[0], ids[2]] as Array[int])
	var before: int = client.feel.buzzes
	var there: Vector2i = client.sim.entities[ids[0]].pos + Vector2i(2, 0)
	check(client._issue_order("move", there, there).ok, "they accept the order")
	check(client.feel.buzzes == before + 1, "an order is felt once, however many people take it")
	check(client.order_dust.size() == 2, "each of them kicks up dust")
	client._issue_order("move", Vector2i(-1, -1), there)
	check(client.feel.buzzes == before + 2, "an order they can't follow is felt too")
	client.feel.vibration = false
	client._issue_order("move", there, there)
	check(client.feel.buzzes == before + 2, "switched off, nothing buzzes")
	client.queue_free()

func _switch() -> void:
	await _start()
	client.hud_ui.vibration_choice.button_pressed = not client.hud_ui.vibration_choice.button_pressed
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(client.ui_settings_path))
	check(kept is Dictionary and kept.vibration == client.feel.vibration, "the choice is kept")
	check(not client.hud_ui.vibration_choice.get_parent().visible, "a computer is not offered vibration")
	check(not client.home.rail.stations.has("full"), "a computer is not offered the phone's full screen")
	client.queue_free()

## A crowd is only cheap to draw while everybody shares one picture.
func _cheap() -> void:
	await _start()
	var ids := _face_off()
	client._step_pixel_life(0.016)
	var sheet: Texture2D = client.pixel_actor.together
	check(sheet != null and sheet.get_width() <= 4096 and sheet.get_height() <= 4096, "the crowd fits on one sheet a phone can hold")
	for id in ids:
		var e: Dictionary = client.sim.entities[id]
		var pose: Dictionary = client._pixel_pose(e, client._actor_art_id(e))
		check(pose.texture.atlas == sheet, "%s comes from the crowd's sheet" % e.kind)
	for name: String in ["white", "ours", "theirs", "chosen"]:
		check(client.pixel_actor.mark[name].atlas == sheet, "so does the mark %s" % name)
	var ground: Dictionary = {}
	for id: String in client.art.textures:
		if id.begins_with("px_terrain_"):
			ground[client.art.textures[id].atlas if client.art.textures[id] is AtlasTexture else client.art.textures[id]] = true
	check(ground.size() == 1, "the ground is one sheet, not %d" % ground.size())
	client.queue_free()
