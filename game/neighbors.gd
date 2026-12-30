extends Node
## Talks to the match host's pocket service: real neighbours' boards, the daily run
## and the verified boards. Every call can fail; the caller then plays offline.

const AlphaConfig = preload("res://alpha_config.gd")
const TIMEOUT := 6.0
var wait := TIMEOUT

# The integration test points a desktop client at its own host; Web builds have no environment.
var endpoint: String = OS.get_environment("AOMX_POCKET_ENDPOINT") if OS.has_environment("AOMX_POCKET_ENDPOINT") else AlphaConfig.MATCH_ENDPOINT

func available() -> bool:
	return endpoint.begins_with("https://") or endpoint.begins_with("http://127.0.0.1")

static func available_here() -> bool:
	var probe := new()
	var ok := probe.available()
	probe.free()
	return ok

## Returns the answer, or {"ok": false, "reason": "offline"} when the host can't be reached.
func post(path: String, body: Dictionary) -> Dictionary:
	if not available() or not is_inside_tree():
		return {"ok": false, "reason": "offline"}
	var request := HTTPRequest.new()
	request.timeout = wait
	add_child(request)
	if request.request(endpoint + path, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		request.queue_free()
		return {"ok": false, "reason": "offline"}
	var reply: Array = await request.request_completed
	request.queue_free()
	var answer: Variant = JSON.parse_string((reply[3] as PackedByteArray).get_string_from_utf8())
	if reply[0] != HTTPRequest.RESULT_SUCCESS or not answer is Dictionary:
		return {"ok": false, "reason": "offline"}
	return answer
