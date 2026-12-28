extends Node
## The live line to the match host: one WebSocket, JSON messages both ways.

signal message(data: Dictionary)
signal dropped

const PATH := "/v1/match/pocket/duel"

var socket: WebSocketPeer
var hello: Dictionary = {}
var greeted := false

func open(endpoint: String, first: Dictionary) -> void:
	shut()
	hello = first
	greeted = false
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = 262144 # coming back late means the whole list of plays
	if socket.connect_to_url(endpoint.replace("https://", "wss://").replace("http://", "ws://") + PATH) != OK:
		socket = null
		dropped.emit.call_deferred()

func shut() -> void:
	if socket != null:
		socket.close()
	socket = null

func send(data: Dictionary) -> void:
	if socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify(data))

func _process(_delta: float) -> void:
	if socket == null:
		return
	var line := socket
	line.poll()
	if line.get_ready_state() == WebSocketPeer.STATE_OPEN and not greeted:
		greeted = true
		send(hello)
	while line == socket and line.get_available_packet_count() > 0:
		var data: Variant = JSON.parse_string(line.get_packet().get_string_from_utf8())
		if data is Dictionary:
			message.emit(data)
	# A handler may have hung up or dialled again.
	if line == socket and line.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		socket = null
		dropped.emit()

func _exit_tree() -> void:
	shut()
