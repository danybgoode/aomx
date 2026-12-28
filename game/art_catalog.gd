extends RefCounted

const MANIFEST_PATH := "res://assets/manifest.v0.1.json"
const CDMX_MANIFEST_PATH := "res://assets/cdmx-pack.json"
const BOARD_MANIFEST_PATH := "res://assets/board-pack.json"
const CANON_MANIFEST_PATH := "res://assets/canon-pack.json"
const MAQUETA_MANIFEST_PATH := "res://assets/maqueta-pack.json"
const ILUSTRADO_MANIFEST_PATH := "res://assets/ilustrado-pack.json"
const PIXEL_MANIFEST_PATH := "res://assets/pixel-pack.json"
const MAQUETA_BLOCKS := 6

## "classic" draws the first sprites; "pixel" draws those plus the finished pixel characters (px_<id>,
## picked by the match) until everything is redrawn; "maqueta" swaps every id that has a Maqueta version (mq_<id>).
var style := "classic"
var aliases: Dictionary = {}
## Ilustrado CDMX (Hora Pico, owner call 2026-12-11): on top of Maqueta, every id that has an
## Ilustrado version (il_<id>) draws it instead. Hora Pico turns it on while it's open.
var ilustrado := false

var records: Dictionary = {}
var textures: Dictionary = {}
var hit_images: Dictionary = {}
var tops: Dictionary = {}

func load_manifest(include_pilot: bool = false) -> void:
	records.clear()
	textures.clear()
	hit_images.clear()
	tops.clear()
	aliases.clear()
	for manifest_path in [MANIFEST_PATH, CDMX_MANIFEST_PATH, BOARD_MANIFEST_PATH, CANON_MANIFEST_PATH, MAQUETA_MANIFEST_PATH, ILUSTRADO_MANIFEST_PATH, PIXEL_MANIFEST_PATH]:
		var source := FileAccess.get_file_as_string(manifest_path)
		assert(not source.is_empty(), "Art manifest is missing: " + manifest_path)
		var data: Variant = JSON.parse_string(source)
		assert(data is Dictionary and data.get("schema_version", 0) == 1, "Art manifest schema mismatch.")
		for record in data.assets:
			if record.get("runtime_use", "match") == "pilot" and not include_pilot:
				continue
			var id: String = record.id
			assert(not records.has(id), "Duplicate art asset: " + id)
			records[id] = record
			# An export may leave out art it never draws (Pocket skips the RTS's Maqueta units).
			if (str(record.id).begins_with("mq_") or str(record.id).begins_with("il_") or str(record.id).begins_with("px_")) and not ResourceLoader.exists(record.path):
				continue
			var texture: Resource = ResourceLoader.load(record.path)
			assert(texture is Texture2D, "Missing art texture: " + record.path)
			if int(record.get("scale", 1)) > 1:
				_load_scaled(id, record, (texture as Texture2D).get_image())
				continue
			if record.has("frames"):
				# A strip: the first frame stands for the sprite, the rest answer frame().
				var strip: Image = (texture as Texture2D).get_image()
				var size := Vector2i(int(record.canvas[0]), int(record.canvas[1]))
				for index in record.frames.size():
					var pose := strip.get_region(Rect2i(Vector2i(size.x * index, 0), size))
					textures["%s/%s" % [id, record.frames[index]]] = ImageTexture.create_from_image(pose)
					if index == 0:
						hit_images[id] = pose
				textures[id] = textures["%s/%s" % [id, record.frames[0]]]
				continue
			textures[id] = texture
			hit_images[id] = (texture as Texture2D).get_image()

# Maqueta sprites are drawn at 2x: keep the full image with mipmaps but report the 1x size, so every
# draw call, pivot and hit test keeps working in game pixels while the art stays sharp when zoomed in.
func _load_scaled(id: String, record: Dictionary, image: Image) -> void:
	if image.is_compressed():
		image.decompress()
	var scale := int(record.scale)
	var size := Vector2i(int(record.canvas[0]), int(record.canvas[1]))
	var poses: Array = record.get("frames", [""])
	for index in poses.size():
		var pose := image.get_region(Rect2i(Vector2i(size.x * index, 0), size))
		var hit := pose.duplicate() as Image
		hit.resize(size.x / scale, size.y / scale, Image.INTERPOLATE_BILINEAR)
		pose.generate_mipmaps()
		var tex := ImageTexture.create_from_image(pose)
		tex.set_size_override(size / scale)
		tex.set_meta("maqueta", true)
		var key: String = id if poses[index] == "" else "%s/%s" % [id, poses[index]]
		textures[key] = tex
		if index == 0:
			hit_images[id] = hit
			textures[id] = tex

## The id actually drawn for `id` in the current style. Classic ids keep working; in Maqueta every id
## with a Maqueta version resolves to it (dropping the old "cdmx" set name), and unknown ids fall back.
func resolve(id: String) -> String:
	if id.begins_with("il_"):
		return id if textures.has(id) else resolve("mq_" + id.trim_prefix("il_"))
	var found := _resolve_maqueta(id)
	if ilustrado and found.begins_with("mq_") and textures.has("il_" + found.trim_prefix("mq_")):
		return "il_" + found.trim_prefix("mq_")
	return found

func _resolve_maqueta(id: String) -> String:
	if style != "maqueta" or id.begins_with("mq_"):
		return id
	if aliases.has(id):
		return aliases[id]
	var found := id
	var direct := "mq_" + id.replace("_cdmx_", "_")
	if textures.has(direct):
		found = direct
	elif id.begins_with("unit_"):
		var parts := id.split("_")
		var kind: String = parts[2] if parts[1] == "cdmx" else parts[1]
		var color: String = parts[parts.size() - 1] if parts[parts.size() - 1] in ["blue", "red"] else "blue"
		if textures.has("mq_unit_%s_%s_t1" % [kind, color]):
			found = "mq_unit_%s_%s_t1" % [kind, color]
	elif id.begins_with("building_command_post_") or id.begins_with("building_concept_command_post_"):
		found = "mq_building_roma_command_post"
	elif id.begins_with("building_barracks_"):
		found = "mq_building_barracks"
	elif id.begins_with("prop_block_"):
		found = "mq_prop_block_%d" % (absi(id.hash()) % MAQUETA_BLOCKS)
	elif id.begins_with("prop_cdmx_resource_"):
		found = "mq_prop_site_" + id.trim_prefix("prop_cdmx_resource_")
	elif id.begins_with("terrain_"):
		for kind in ["grass", "sidewalk", "asphalt", "plaza"]:
			if id.contains(kind):
				found = "mq_terrain_%s_%d" % [kind, int(id.right(1)) if id.right(1).is_valid_int() else 0]
	if not textures.has(found):
		found = id
	aliases[id] = found
	return found

## A unit sprite at its star tier (Pocket's merges): Maqueta has ★★ and ★★★ looks, Classic has one.
func tiered(id: String, star: int) -> String:
	var base := resolve(id)
	if star > 1 and (base.begins_with("mq_") or base.begins_with("il_")) and textures.has("%s_t%d" % [base, mini(star, 3)]):
		return "%s_t%d" % [base, mini(star, 3)]
	return id

## Which sprite to draw for a walker heading `direction` (screen space), and whether to mirror it.
## Maqueta has front and back views for walking down and up; sprites face right, so left mirrors.
func facing(id: String, direction: Vector2) -> Dictionary:
	if absf(direction.y) > absf(direction.x) * 1.2:
		var view := resolve(id + ("_front" if direction.y > 0.0 else "_back"))
		if view.begins_with("mq_") or view.begins_with("il_"):
			return {"id": view, "flip": false}
	return {"id": id, "flip": direction.x < -0.01}

func is_maqueta(id: String) -> bool:
	var drawn := resolve(id)
	return drawn.begins_with("mq_") or drawn.begins_with("il_")

func texture(id: String) -> Texture2D:
	id = resolve(id)
	assert(textures.has(id), "Unknown art asset: " + id)
	return textures[id] as Texture2D

func frame(id: String, pose: String) -> Texture2D:
	id = resolve(id)
	return textures.get("%s/%s" % [id, pose], textures.get(id)) as Texture2D

func faces_left(id: String) -> bool:
	return records[resolve(id)].get("faces", "right") == "left"

func pivot(id: String) -> Vector2:
	id = resolve(id)
	assert(records.has(id), "Unknown art asset: " + id)
	var value: Array = records[id].pivot
	return Vector2(float(value[0]), float(value[1]))

func top(id: String) -> int:
	# First row with visible pixels, so overlays can sit on the sprite itself.
	id = resolve(id)
	if not tops.has(id):
		tops[id] = (hit_images[id] as Image).get_used_rect().position.y
	return tops[id]

func hit_test(id: String, pixel: Vector2, padding: int = 4) -> bool:
	id = resolve(id)
	assert(hit_images.has(id), "Unknown art asset: " + id)
	var bitmap: Image = hit_images[id]
	var px := roundi(pixel.x)
	var py := roundi(pixel.y)
	for y in range(maxi(0, py - padding), mini(bitmap.get_height() - 1, py + padding) + 1):
		for x in range(maxi(0, px - padding), mini(bitmap.get_width() - 1, px + padding) + 1):
			if bitmap.get_pixel(x, y).a > 0.2:
				return true
	return false
