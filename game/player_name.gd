extends RefCounted
## One name for every game. It comes from a random id made on the device; the host turns it into words.
## The RTS and Pocket keep their files in the same place, so on our site one browser is one player.
## Another device takes the name with a code (rts_tabla.gd).

const PATH := "user://player.v1.json"
const POCKET := "user://pocket-profile.v1.json"

static func valid(id: Variant) -> bool:
	return id is String and id.length() == 32 and id.is_valid_hex_number() and id == id.to_lower()

static func _read(path: String) -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return value if value is Dictionary else {}

## {id, colonia, linked}, or nothing. `linked` says somebody brought this name with a code.
static func kept(path: String = PATH) -> Dictionary:
	var found := _read(path)
	if not valid(found.get("id")) or not found.get("colonia") is String:
		return {}
	return {"id": found.id, "colonia": found.colonia, "linked": found.get("linked") == true}

static func keep(id: String, colonia: String, linked: bool = false, path: String = PATH) -> void:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"id": id, "colonia": colonia, "linked": linked}))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))

## The name to play with: the one kept, else the one Pocket already has here, else a new one.
static func mine(path: String = PATH, pocket: String = POCKET) -> Dictionary:
	var known := kept(path)
	if known.is_empty():
		var other := _read(pocket)
		var id: String = other.install_id if valid(other.get("install_id")) else Crypto.new().generate_random_bytes(16).hex_encode()
		var extra: Variant = other.get("extra")
		var colonia := str(extra.get("colonia", "")) if extra is Dictionary else ""
		known = {"id": id, "colonia": first_colonia(id) if colonia.is_empty() else colonia, "linked": false}
		keep(known.id, known.colonia, false, path)
	return known

static func colonias() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://content/colonias.v1.json")).colonias

## The same pick Pocket makes, so a name starts in the same colonia in every game.
static func first_colonia(id: String) -> String:
	var list := colonias()
	return str(list[absi(id.hash()) % list.size()].id)

static func colonia_name(id: String) -> String:
	for entry in colonias():
		if entry.id == id:
			return str(entry.name)
	return id
