extends RefCounted
## Tells the page that a match started, for tally's "Started a match". Only on the Web, and only if its counter loaded.
## The funnel outbox keeps its own, stricter record: this one also counts every campaign mission.
## How a mission's link does: who arrived, and who got to the end.
static func mission(what: String, key: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.tally && window.tally('mission_%s', %s)" % [what, JSON.stringify({"mission": key})], true)

static func match_started(game: String, mode: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.tally && window.tally('match_start', %s)" % JSON.stringify({"game": game, "mode": mode}), true)
