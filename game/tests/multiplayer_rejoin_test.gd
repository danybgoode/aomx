extends SceneTree

# Coming back to a room over a real network: the answer to a question asked with the old token arrives after the new one.
const Client = preload("res://multiplayer_client.gd")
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
	if not failed:
		print("multiplayer_rejoin_test PASS")
	quit(1 if failed else 0)

func check(passed: bool, label: String) -> void:
	if not passed:
		failed = true
		printerr("FAIL: " + label)
