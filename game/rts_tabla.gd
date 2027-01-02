extends Node
## La Tabla in the RTS: sends every solo match, finished or left halfway, to be played again and scored, keeps the ones that
## couldn't be sent, and brings today's fight, the boards and a friend's challenge.

signal changed()
## The host counted something that was waiting.
signal counted()
const Neighbors = preload("res://neighbors.gd")
const Score = preload("res://rts_score.gd")
const PlayerName = preload("res://player_name.gd")
## Each language has its own link, so the chat shows the challenge in the language of whoever sends it.
const SITE := "https://battleforlaroma.com/%splay/rts/?reto="
const KEEP := 6
const TRIES := 4

var path := "user://tabla.v1.json"
var name_path := PlayerName.PATH
var player := {}
var pending: Array = []  # {match_id, day, tries, recording}
var dailies := {}  # which matches were a fight of the day
var best := {}  # the last fight of the day sent from here: {day, run_id, score}
var left_at := {}  # match_id -> the tick at which it was last left and sent
var results := {}  # match_id -> the host's answer, or {"waiting": true}
var today := {}  # the board of today's fight, with its clubs
var weeks := {}  # "rts" and "all"
var challenge := {}
var problem := ""
var looking := false
var sending := false
var talk: Node

static func available() -> bool:
	return Neighbors.available_here()

func _ready() -> void:
	talk = Neighbors.new()
	add_child(talk)
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if saved is Dictionary:
		if saved.get("pending") is Array:
			pending = saved.pending.filter(func(entry: Variant) -> bool: return entry is Dictionary and entry.get("recording") is Dictionary and entry.get("match_id") is String)
		if saved.get("dailies") is Dictionary:
			dailies = saved.dailies
		if saved.get("left_at") is Dictionary:
			left_at = saved.left_at
		if saved.get("best") is Dictionary:
			best = saved.best
	player = PlayerName.mine(name_path)
	if available():
		_open_challenge()
		flush.call_deferred()

func _save() -> void:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"best": best, "pending": pending, "dailies": dailies, "left_at": left_at}))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))

func _who(more: Dictionary = {}) -> Dictionary:
	return {"install_id": player.id, "colonia": player.colonia}.merged(more)

## The match `id` is the fight of `day`.
func started_daily(id: String, day: String) -> void:
	dailies[id] = day
	while dailies.size() > 12:
		dailies.erase(dailies.keys()[0])
	_save()

func finished(game: RefCounted, id: String) -> void:
	if results.has(id) or not available() or not Score.counts(game) or Score.score(game) == 0:
		return
	_keep(game, id)
	left_at.erase(id)
	results[id] = {"waiting": true}
	_save()
	flush()

## Somebody left this match halfway. It counts a little until they finish it, and nothing if they hardly played.
func left(game: RefCounted, id: String) -> void:
	if not available() or results.has(id) or not Score.unfinished(game) or int(left_at.get(id, -1)) == game.tick_number or Score.score(game) == 0:
		return
	_keep(game, id)
	left_at[id] = game.tick_number
	while left_at.size() > 12:
		left_at.erase(left_at.keys()[0])
	_save()
	flush()

## One match waits once: what it was when it was left gives way to what it is now.
func _keep(game: RefCounted, id: String) -> void:
	pending = pending.filter(func(entry: Dictionary) -> bool: return entry.match_id != id)
	pending.append({"match_id": id, "day": str(dailies.get(id, "")), "tries": 0, "recording": Score.pack(game, id)})
	while pending.size() > KEEP:
		var halves := pending.filter(func(entry: Dictionary) -> bool: return entry.recording.has("unfinished"))
		pending.erase(pending[0] if halves.is_empty() else halves[0])

## One at a time, oldest first. Without a connection they stay for next time.
func flush() -> void:
	if sending:
		return
	sending = true
	var news := false
	while not pending.is_empty():
		var entry: Dictionary = pending[0]
		var half: bool = entry.recording.has("unfinished")
		talk.wait = 200.0  # the host plays the whole match again, after whoever sent theirs before
		var answer: Dictionary = await talk.post("/v1/match/pocket/submit", _who({"mode": "rts", "recording": entry.recording, "daily": entry.day != "", "day": entry.day}))
		if answer.get("reason") == "daily_mismatch" and entry.day != "":
			# That fight is over. The match still counts for the week.
			entry.day = ""
			continue
		entry.tries = int(entry.tries) + 1
		var later: bool = answer.get("reason") in ["offline", "verify_unavailable", "rate_limited", "service_unavailable", "closed"]
		if not half:
			results[entry.match_id] = answer
		if later and (answer.reason == "offline" or int(entry.tries) < TRIES):
			_save()
			break
		pending.erase(entry)
		_save()
		if answer.get("board") is Dictionary:
			today = answer.board
		if answer.get("ranked") == true and not half and (best.get("day") != entry.day or int(answer.score) > int(best.score)):
			best = {"day": entry.day, "run_id": str(answer.get("run_id", "")), "score": int(answer.score)}
			_save()
		news = true
		changed.emit()
	sending = false
	changed.emit()
	if news:
		counted.emit()

## Everything the menu's page shows.
func look(which: String) -> void:
	if looking:
		return
	looking = true
	problem = ""
	changed.emit()
	talk.wait = 8.0
	var board: Dictionary = await talk.post("/v1/match/pocket/board", _who({"mode": "rts", "seen": "today"}))
	var week: Dictionary = await talk.post("/v1/match/pocket/tabla", _who({"mode": which, "window": "week", "seen": "week"}))
	if board.get("ok") == true:
		today = board
	if week.get("ok") == true:
		weeks[which] = week
	if board.get("ok") != true or week.get("ok") != true:
		problem = "The leaderboard needs a connection. The matches you finish are kept and count when you have one."
	looking = false
	changed.emit()
	flush()

func _open_challenge() -> void:
	if not OS.has_feature("web"):
		return
	var id: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('reto') || ''", true)
	if not id is String or id.length() != 16:
		return
	var answer: Dictionary = await talk.post("/v1/match/pocket/challenge", {"id": id, "install_id": player.id})
	if answer.get("ok") == true and answer.get("me") != true:
		challenge = answer
		changed.emit()

## What the result card says about this match, or nothing.
func words(id: String) -> String:
	if not results.has(id):
		return ""
	var answer: Dictionary = results[id]
	if answer.get("waiting") == true:
		return tr("Counting your points…")
	if answer.get("status") == "verified" and answer.get("points") is Dictionary:
		var points: Dictionary = answer.points
		var said := tr("+%d points") % int(points.earned)
		if points.get("counted") is Array and int(points.earned) not in points.counted.map(func(n: Variant) -> int: return int(n)):
			said = tr("%d points. Your two best today are still the ones that count.") % int(points.earned)
		elif points.get("rank") != null:
			said += " · " + tr("#%d this week") % int(points.rank)
		if answer.get("ranked") == true and answer.get("board") is Dictionary and answer.board.get("mine") is Dictionary:
			said += "\n" + tr("Today's fight: %s, place %d of %d") % [GameText.number(int(answer.score)), int(answer.board.mine.rank), int(answer.board.players)]
		return said
	if answer.get("status") == "quarantined" or answer.get("reason") == "recording_invalid":
		return tr("This match couldn't be checked, so it doesn't count.")
	if answer.get("reason") == "duplicate":
		return tr("This match was already sent.")
	if answer.get("reason") == "closed":
		return ""
	return tr("Saved. It counts when you have a connection.")

## Your best of today's fight is what a friend has to beat.
func can_share() -> bool:
	return str(best.get("run_id", "")).length() == 16 and best.get("day") == today.get("day")

func challenge_link() -> String:
	return SITE % ("" if TranslationServer.get_locale().begins_with("es") else "en/") + str(best.run_id)

## Hands the challenge to WhatsApp or whatever the phone offers. Says what happened, if the player has to know.
func share() -> String:
	return hand_over(tr("I made %s in today's fight in Battle for La Roma. Same clubs, same streets. Beat that:") % GameText.number(int(best.score)), challenge_link(), "Challenge copied. Paste it in the group chat.")

static func hand_over(text: String, link: String, copied: String) -> String:
	if OS.has_feature("web") and JavaScriptBridge.eval("!!navigator.share && navigator.maxTouchPoints > 0", true) == true:
		JavaScriptBridge.eval("navigator.share({text:%s,url:%s}).catch(function(){})" % [JSON.stringify(text), JSON.stringify(link)], true)
		return ""
	if OS.has_feature("mobile"):
		OS.shell_open("https://wa.me/?text=" + (text + " " + link).uri_encode())
		return ""
	DisplayServer.clipboard_set(text + " " + link)
	return copied

## A code for another device, or {"ok": false}.
func give_name() -> Dictionary:
	talk.wait = 8.0
	return await talk.post("/v1/match/pocket/name/give", _who())

func take_name(code: String) -> Dictionary:
	talk.wait = 8.0
	var answer: Dictionary = await talk.post("/v1/match/pocket/name/take", {"install_id": player.id, "code": code})
	if answer.get("ok") == true and PlayerName.valid(answer.get("install_id")):
		player = {"id": answer.install_id, "colonia": str(answer.colonia), "linked": true}
		PlayerName.keep(player.id, player.colonia, true, name_path)
		today = {}
		best = {}
		weeks.clear()
		_save()
		changed.emit()
	return answer
