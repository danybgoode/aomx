extends RefCounted

const MANIFEST_PATH := "res://assets/manifest.v0.1.json"
const CDMX_MANIFEST_PATH := "res://assets/cdmx-pack.json"
const BOARD_MANIFEST_PATH := "res://assets/board-pack.json"
const CANON_MANIFEST_PATH := "res://assets/canon-pack.json"

var records: Dictionary = {}
var textures: Dictionary = {}
var hit_images: Dictionary = {}
var tops: Dictionary = {}

func load_manifest(include_pilot: bool = false) -> void:
	records.clear()
	textures.clear()
	hit_images.clear()
	tops.clear()
	for manifest_path in [MANIFEST_PATH, CDMX_MANIFEST_PATH, BOARD_MANIFEST_PATH, CANON_MANIFEST_PATH]:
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
			var texture: Resource = ResourceLoader.load(record.path)
			assert(texture is Texture2D, "Missing art texture: " + record.path)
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

func texture(id: String) -> Texture2D:
	assert(textures.has(id), "Unknown art asset: " + id)
	return textures[id] as Texture2D

func frame(id: String, pose: String) -> Texture2D:
	return textures.get("%s/%s" % [id, pose], textures.get(id)) as Texture2D

func faces_left(id: String) -> bool:
	return records[id].get("faces", "right") == "left"

func pivot(id: String) -> Vector2:
	assert(records.has(id), "Unknown art asset: " + id)
	var value: Array = records[id].pivot
	return Vector2(float(value[0]), float(value[1]))

func top(id: String) -> int:
	# First row with visible pixels, so overlays can sit on the sprite itself.
	if not tops.has(id):
		tops[id] = (hit_images[id] as Image).get_used_rect().position.y
	return tops[id]

func hit_test(id: String, pixel: Vector2, padding: int = 4) -> bool:
	assert(hit_images.has(id), "Unknown art asset: " + id)
	var bitmap: Image = hit_images[id]
	var px := roundi(pixel.x)
	var py := roundi(pixel.y)
	for y in range(maxi(0, py - padding), mini(bitmap.get_height() - 1, py + padding) + 1):
		for x in range(maxi(0, px - padding), mini(bitmap.get_width() - 1, px + padding) + 1):
			if bitmap.get_pixel(x, y).a > 0.2:
				return true
	return false
