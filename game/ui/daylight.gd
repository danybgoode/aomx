extends RefCounted
## Morning to night over the pixel art board, read from the match clock, so everyone in a match
## sees the same hour. View only: nothing here reaches the simulation.

## Seconds of match: sunlight, colour of the shadows, how much of it, how dark it is.
## A match lasts about eight minutes. Cibeles opens at 4:45, in the golden hour. At 15:00 a match is
## a draw, so the sky warns you first.
const HOURS := [
	[0.0, Color(0.95, 0.92, 1.0), Color("4a3a78"), 0.16, 0.0],
	[60.0, Color(1.0, 0.99, 0.97), Color("3c285a"), 0.0, 0.0],
	[200.0, Color(1.0, 1.0, 1.0), Color("3c285a"), 0.0, 0.0],
	[285.0, Color(1.07, 0.96, 0.80), Color("601e60"), 0.16, 0.0],
	[360.0, Color(1.06, 0.80, 0.66), Color("601e60"), 0.30, 0.3],
	[420.0, Color(0.78, 0.63, 0.86), Color("341c5e"), 0.32, 0.7],
	[480.0, Color(0.52, 0.55, 0.90), Color("1c1648"), 0.30, 1.0],
	[800.0, Color(0.52, 0.55, 0.90), Color("1c1648"), 0.30, 1.0],
	[860.0, Color(0.80, 0.66, 0.86), Color("4a2a66"), 0.28, 0.45],
	[900.0, Color(1.0, 0.86, 0.80), Color("5a3468"), 0.18, 0.1],
]
const CELLS := 2  # light samples per tile
const MARGIN := 4  # tiles of light kept outside the map

static func at(seconds: float) -> Dictionary:
	var next := 1
	while next < HOURS.size() - 1 and seconds > float(HOURS[next][0]):
		next += 1
	var a: Array = HOURS[next - 1]
	var b: Array = HOURS[next]
	var t := smoothstep(float(a[0]), float(b[0]), seconds)
	return {"sun": (a[1] as Color).lerp(b[1], t), "shade": (a[2] as Color).lerp(b[2], t),
		"haze": lerpf(a[3], b[3], t), "dark": lerpf(a[4], b[4], t)}

## Light on the ground. `spots` holds Vector3(tile x, tile y, reach in tiles).
static func light_map(size: Vector2i, spots: Array) -> Image:
	var cells := (size + Vector2i.ONE * MARGIN * 2) * CELLS
	var values := PackedFloat32Array()
	values.resize(cells.x * cells.y)
	for spot: Vector3 in spots:
		var center := (Vector2(spot.x, spot.y) + Vector2.ONE * (MARGIN + 0.5)) * CELLS - Vector2.ONE * 0.5
		var reach := spot.z * CELLS
		for y in range(maxi(0, floori(center.y - reach)), mini(cells.y, ceili(center.y + reach) + 1)):
			for x in range(maxi(0, floori(center.x - reach)), mini(cells.x, ceili(center.x + reach) + 1)):
				var fall := 1.0 - center.distance_to(Vector2(x, y)) / reach
				if fall > 0.0:
					values[y * cells.x + x] = minf(1.0, values[y * cells.x + x] + fall * 1.15)
	var bytes := PackedByteArray()
	bytes.resize(values.size())
	for i in values.size():
		bytes[i] = roundi(values[i] * 255.0)
	return Image.create_from_data(cells.x, cells.y, false, Image.FORMAT_L8, bytes)
