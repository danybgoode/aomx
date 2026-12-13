extends Node
## Sends a funnel outbox to the public ingest, oldest pending event first, one at a time.
## Used by public builds (the RTS on the site and itch, and La Roma Pocket). No invite and no key:
## the server accepts public play by origin, and the event carries only the random installation ID.
## Offline or refused, events stay saved on the device and the next kick retries them.

const AlphaConfig = preload("res://alpha_config.gd")
const RETRY_SECONDS := 30.0

signal synced(receipt: Dictionary)

var outbox: RefCounted
# A test or a local check can point a desktop client at its own ingest.
var endpoint: String = OS.get_environment("AOMX_FUNNEL_ENDPOINT") if OS.has_environment("AOMX_FUNNEL_ENDPOINT") else (AlphaConfig.ENDPOINT if AlphaConfig.CHANNEL == "public" else "")
var busy := false
var request: HTTPRequest

func _ready() -> void:
	request = HTTPRequest.new()
	request.timeout = 10.0
	add_child(request)
	request.request_completed.connect(_on_completed)
	var timer := Timer.new()
	timer.wait_time = RETRY_SECONDS
	timer.autostart = true
	timer.timeout.connect(kick)
	add_child(timer)
	kick.call_deferred()

func enabled() -> bool:
	return endpoint.begins_with("https://") or endpoint.begins_with("http://127.0.0.1")

## Sends the next pending event, if any. Safe to call any time.
func kick() -> void:
	if busy or not enabled() or outbox == null or request == null:
		return
	var event: Dictionary = outbox.first_pending()
	if event.is_empty():
		return
	busy = request.request(endpoint, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(event)) == OK

func _on_completed(result_code: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	if result_code != HTTPRequest.RESULT_SUCCESS or response_code not in [200, 422]:
		return
	var receipt: Variant = JSON.parse_string(body.get_string_from_utf8())
	if receipt is Dictionary and outbox.apply_receipt(receipt):
		synced.emit(receipt)
		kick()
