extends SceneTree

# Coming back to a room over a real network: the answer to a question asked with the old token arrives after the new one.
const Client = preload("res://multiplayer_client.gd")
const Skirmish = preload("res://skirmish.gd")
const Save = preload("res://skirmish_persistence.gd")
const NOWHERE := "http://127.0.0.1:9"
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var client: Node = Client.new()
	root.add_child(client)
	client.endpoint = NOWHERE
	client.poll_timer.stop()
	client.invite_code = "code"
	client.player_id = "player0001"
	client.token = "old"
	client.status = "playing"
	client._poll()
	check(client.polling, "a question is on its way")
	client.joining = true
	client.polling = false
	client._poll()
	check(not client.polling, "nothing is asked while rejoining")
	client.joining = false
	client.polling = true
	client.ordering = true
	client.pending_orders.append({"sequence": 1})
	client.status = "waiting"
	client._accept_join({"match_id": "m", "side": 1, "token": "new", "status": "waiting"})
	client.poll_timer.stop()
	check(client.token == "new" and not client.ordering, "the new token starts clean")
	check(client.pending_orders.size() == 1, "an order that was not answered is kept to send again")
	check(client.polling, "and the first question goes out with it at once")
	_refusals(client)
	_same_eyes()
	if not failed:
		print("multiplayer_rejoin_test PASS")
	quit(1 if failed else 0)

func _answer(client: Node, code: int, body: Dictionary) -> void:
	client.ordering = true
	client._on_order(HTTPRequest.RESULT_SUCCESS, code, [], JSON.stringify(body).to_utf8_buffer(), client.request_generation)

## One refused order used to throw the player out of the room for good.
func _refusals(client: Node) -> void:
	client.reconnecting = false
	client.joining = false
	client.status = "waiting"  # nothing is sent from here
	client.next_sequence = 7
	client.pending_orders.assign([{"sequence": 7}, {"sequence": 8}])
	_answer(client, 409, {"ok": false, "reason": "sequence_mismatch", "next_sequence": 5})
	check(not client.reconnecting and client.pending_orders.map(func(o: Dictionary) -> int: return o.sequence) == [5, 6], "the host says where to count from, and nobody leaves the room")
	_answer(client, 429, {"ok": false, "reason": "rate_limited"})
	check(client.pending_orders.size() == 2 and client.next_sequence == 5, "an order the host was too busy for is kept")
	for refusal in [[429, "rate_limited"], [503, "service_unavailable"], [502, ""]]:
		client.reconnecting = true
		client.joining = true
		client.reconnect_started_ms = Time.get_ticks_msec()
		client._on_join(HTTPRequest.RESULT_SUCCESS, refusal[0], [], JSON.stringify({"ok": false, "reason": refusal[1]}).to_utf8_buffer(), client.request_generation)
		check(client.reconnecting and client.status != "error", "keeps trying after %d" % refusal[0])
	client.joining = true
	client._on_join(HTTPRequest.RESULT_SUCCESS, 404, [], JSON.stringify({"ok": false, "reason": "room_not_found"}).to_utf8_buffer(), client.request_generation)
	check(not client.reconnecting and client.status == "error", "a room that is gone is gone")

## The short way to rebuild a board from the host has to see exactly what the long way sees.
func _same_eyes() -> void:
	for setup in [["insurgentes", true], ["la_roma", false]]:
		var game = Skirmish.new(Skirmish.REGIOS, {}, 3, "standard", setup[0], Skirmish.POBLANOS, "", "conquest" if setup[1] else "la_roma", setup[1], true)
		for step in 4:
			for tick in 60:
				game.tick()
			var state: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
			var loaded: Dictionary = Save.restore_network(state, "online_" + "a".repeat(32))
			check(loaded.ok, "%s loads: %s" % [setup[0], loaded.get("reason", "")])
			if not loaded.ok:
				return
			var quick = loaded.game
			var seen := [quick.visible_tiles.duplicate(true), quick.visibility_counts.duplicate(true), quick.explored_tiles.duplicate(true), quick.building_tiles.duplicate(), quick.last_seen.duplicate(true)]
			quick.rebuild_navigation()
			check(seen == [quick.visible_tiles, quick.visibility_counts, quick.explored_tiles, quick.building_tiles, quick.last_seen], "%s sees the same at %d" % [setup[0], game.tick_number])
			check(JSON.parse_string(JSON.stringify(quick.snapshot())) == state, "%s is the same board at %d" % [setup[0], game.tick_number])

func check(passed: bool, label: String) -> void:
	if not passed:
		failed = true
		printerr("FAIL: " + label)
