extends RefCounted
## What La Roma Pocket remembers on this device: play record, choices and the last
## runs. Pseudonymous: the only identity is a random install id. Saved atomically,
## and exported or imported as one checked JSON file.

const PATH := "user://pocket-profile.v1.json"
const FORMAT := "la-roma-pocket-profile"
const MODES := ["pleito", "hora_pico", "bronca", "turnos", "mudanza"]
const KEEP_RUNS := 12

var path := PATH
var data: Dictionary = {}
var problem := ""

func _init(file: String = PATH) -> void:
	path = file
	if FileAccess.file_exists(path):
		var checked := check(JSON.parse_string(FileAccess.get_file_as_string(path)))
		if checked.ok:
			data = checked.data
			return
		# Never overwrite something we can't read; keep it beside the new profile.
		problem = "Your saved progress could not be read. A copy was kept on this device."
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".unreadable"))
	data = fresh()
	save()

static func fresh() -> Dictionary:
	var modes := {}
	for mode in MODES:
		modes[mode] = {"started": 0, "finished": 0, "won": 0, "best": 0, "seen_help": false}
	return {"format": FORMAT, "schema": 1, "install_id": Crypto.new().generate_random_bytes(16).hex_encode(),
		"settings": {"speed": 1, "sound": true, "music": true, "reduced_motion": false, "maqueta": true, "ilustrado": false}, "modes": modes, "runs": [], "days": [], "extra": {}}

static func check(value: Variant) -> Dictionary:
	if not value is Dictionary or value.get("format") != FORMAT or int(value.get("schema", 0)) != 1:
		return {"ok": false, "reason": "This is not a Battle for La Roma Pocket save."}
	if not value.get("install_id") is String or value.install_id.length() != 32 or not value.install_id.is_valid_hex_number() or not value.get("modes") is Dictionary or not value.get("settings") is Dictionary or not value.get("runs") is Array or not value.get("days") is Array or not value.get("extra") is Dictionary:
		return {"ok": false, "reason": "This save is damaged."}
	var clean := fresh()
	clean.install_id = value.install_id
	for mode in MODES:
		if value.modes.get(mode) is Dictionary:
			for key in clean.modes[mode]:
				var saved: Variant = value.modes[mode].get(key)
				if clean.modes[mode][key] is bool:
					clean.modes[mode][key] = saved is bool and saved
				elif saved is float or saved is int:
					clean.modes[mode][key] = maxi(0, int(saved))
	clean.settings.speed = 2 if int(value.settings.get("speed", 1)) == 2 else 1
	for key in ["sound", "music", "reduced_motion", "maqueta", "ilustrado"]:
		clean.settings[key] = value.settings.get(key) if value.settings.get(key) is bool else clean.settings[key]
	clean.runs = value.runs.filter(func(run: Variant) -> bool: return run is Dictionary and str(run.get("mode")) in MODES).slice(0, KEEP_RUNS)
	clean.days = value.days.filter(func(day: Variant) -> bool: return day is String and day.length() == 10).slice(-60)
	clean.extra = value.extra
	return {"ok": true, "data": clean}

func save() -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	var file := FileAccess.open(absolute + ".tmp", FileAccess.WRITE)
	if file == null:
		problem = "Progress could not be saved. Check this device's storage."
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(absolute + ".tmp", absolute) == OK

func started(mode: String) -> void:
	data.modes[mode].started += 1
	save()

func finished(mode: String, won: bool, score: int, recording: Dictionary) -> bool:
	var record: Dictionary = data.modes[mode]
	record.finished += 1
	record.won += 1 if won else 0
	var best: bool = score > int(record.best)
	record.best = maxi(int(record.best), score)
	data.runs.push_front({"mode": mode, "won": won, "score": score, "day": today(), "recording": recording})
	data.runs = data.runs.slice(0, KEEP_RUNS)
	if today() not in data.days:
		data.days.append(today())
	save()
	return best

func set_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	save()

static func today() -> String:
	return Time.get_date_string_from_system(true)

func export_text() -> String:
	return JSON.stringify(data)

func import_text(text: String) -> String:
	var checked := check(JSON.parse_string(text))
	if not checked.ok:
		return checked.reason
	data = checked.data
	return "" if save() else problem
