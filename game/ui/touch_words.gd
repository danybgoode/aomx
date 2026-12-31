extends RefCounted
## What the game says to a finger. The keys are the words for a mouse.

const WORDS := {
	"Move: click a clear ground tile. Esc cancels.": "Tap where they should go.",
	"Advance: click clear ground; fighters engage visible enemies.": "Tap where to advance. They fight whoever they see.",
	"Gather: click a Comida, Materiales, Varos or Terrenos source. Esc cancels.": "Tap Food, Materials, Varos or Land.",
	"Plant field: click clear ground or a depleted field. Costs 4 Materiales and 2 Varos.": "Tap clear ground or an empty field. It costs 4 Materials and 2 Varos.",
	"Build %s: click a clear 2×2 site. Esc cancels.": "Tap a clear spot for the %s.",
	"Repair: click a damaged building to fix it, or an unfinished one to help. Esc cancels.": "Tap a building to fix it or help finish it.",
	"Attack: click an enemy unit or post. Esc cancels.": "Tap a rival or their building.",
	"Steal: click an enemy worker. Esc cancels.": "Tap a rival worker.",
	"Meeting: click where the people are. Esc cancels.": "Tap where the people are.",
	"Taco stand: click a spot on an avenue. Esc cancels.": "Tap a spot on an avenue for the stand.",
	"Sit-in: click a spot on an avenue. Esc cancels.": "Tap a spot on an avenue for the sit-in.",
	"Daddy's card: click an empty building. Esc cancels.": "Tap an empty building.",
	"Render: click an enemy building. Esc cancels.": "Tap a rival building.",
	"Block party: click an enemy building. Esc cancels.": "Tap a rival building.",
	"Mural: click an enemy building. Esc cancels.": "Tap a rival building.",
	"Meet at: click ground or a resource. Click the building itself to clear it.": "Tap the ground or a resource. Tap the building itself to clear it.",
	"Click a labeled resource source.": "Tap a resource.",
	"Click a friendly building.": "Tap one of your buildings.",
	"Click an enemy unit or post.": "Tap a rival or their building.",
	"Click an enemy worker.": "Tap a rival worker.",
	"1. Click a person": "1. Tap a person",
	"2. Right-click food": "2. Tap the food",
	"On a phone, tap where it says click. To look around, drag the board, push the edge of the screen or click the little map.": "Hold and draw a circle to pick several people. Drag to look around, pinch to get closer."}

## A phone or tablet, by what the machine says before anybody touches it.
static func on_phone() -> bool:
	# Android also says it is Linux, so it is asked first.
	return DisplayServer.is_touchscreen_available() and (OS.has_feature("web_android") or OS.has_feature("web_ios") or not (OS.has_feature("web_windows") or OS.has_feature("web_linuxbsd") or OS.has_feature("windows") or OS.has_feature("linux")))

static func say(words: String, by_finger: bool) -> String:
	return WORDS.get(words, words) if by_finger else words
