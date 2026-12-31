class_name Canon
extends RefCounted
## The one place every mode reads its lore from: archetypes, traits, city events,
## ages, rivals and bosses. No mode hard-codes any of them.
##
## Numbers are whole: health and damage in points, time in milliseconds, speed and
## radius in thousandths of a tile. English strings are message ids; translate them
## with tr() or GameText where they are shown.

const PATH := "res://content/canon.v1.json"
const CLASSES := ["foraneo", "godin", "activista", "hipster", "mirrey"]
const FACTIONS := ["regios", "poblanos", "oaxaquenos", "veracruzanos"]
const AGES := ["foranea", "universitaria", "godin", "gentrificacion"]
const RTS_BUILDINGS := ["command_post", "barracks", "depot", "housing", "registry", "talavera", "bocina"]
const MODES := ["pleito", "hora_pico", "bronca", "turnos", "rts"]
const ROLES := ["tank", "raider", "skirmisher", "finisher", "ranged", "control", "healer", "splash", "economy", "aura", "siege"]
## A club can field its own person in an RTS role: same numbers, same rules, their name, look and words.
const CLUB_UNITS := {"poblanos": {"melee": {"name": "Taquero", "archetype": "taquero",
	"plain": "Cheap front-line fighter: the Poblanos' own, as strong as an Asambleísta and treated like one by every rule. Good against Brokers.",
	"joke": "Open when you leave the party. That's a public service."},
	"support": {"id": "cocinera", "name": "Battle Cook", "archetype": "cocinera",
	"plain": "The Poblanos' own: she heals like a Barista and every rule treats her like one. Spoon-feeds the most hurt person nearby. Does not fight, so keep her behind your crew.",
	"joke": "Twenty-three ingredients. She'll tell you three.",
	"barks": {"select": ["Have you eaten?", "Sit down, I'm serving you.", "The recipe? Over my dead body.", "That's not spicy.", "Don't call it chocolate sauce.", "Nobody leaves without seconds.", "My mother-in-law's is better. Says her.", "Who touched my pot?"],
		"order": ["Coming. Don't let it stick.", "Move, it's hot!", "Turn the flame down, I'll be back.", "Who's hungry?"],
		"ability": ["Open wide.", "One spoonful and back to work.", "Broken rib? More mole.", "There, there. Eat.", "That's not blood, it's mole."],
		"defeat": ["Turn off the stove!", "The recipe goes with me.", "Don't let it burn…", "Nobody touches my pot."]}}},
	"oaxaquenos": {"siege": {"id": "alebrije", "name": "Alebrije Catapult", "archetype": "alebrije",
	"plain": "The Oaxaqueños' own: as strong as a Broker, and every rule treats it like one. Long range and slow. Knocks down buildings from half a block away. Needs protection.",
	"joke": "Jaguar body, stag horns and a tail that throws molcajetes, the stone bowls the salsa comes in.",
	"barks": {"select": ["Grandma painted me. Show some respect.", "Somebody dreamed me with a fever.", "Don't touch, the paint's fresh.", "I'm not a piñata. Ask the last guy.", "Handmade. No haggling.", "Three generations and one hangover.", "Certificate of authenticity? I bite.", "Jaguar, stag, dragon. All me."],
		"order": ["Slowly. With style.", "Watch the horns.", "Loading the molcajete.", "Show me that loft."],
		"ability": ["Salsa's here!", "Three kilos of volcanic rock!", "Lovely terrace you had.", "Incoming!"],
		"defeat": ["I'm hand-carved, you animals!", "Careful, that's folk art.", "There go three months of work.", "Put me in the museum shop."]}}},
	"veracruzanos": {"siege": {"id": "trajinera", "name": "Assault Trajinera", "archetype": "trajinera",
	"plain": "The Veracruzanos' own: as strong as a Broker, and every rule treats it like one. The only one that takes the canals of Xochimilco; on the street it goes on wheels. Long range and slow. Needs protection.",
	"joke": "A live trio, three speakers and a painted awning. It won't leave until somebody asks for \"El Rey\".",
	"barks": {"select": ["Five hundred an hour. Songs are extra.", "Any requests?", "Beer's in the cooler.", "We know three songs. All of them loud.", "Don't lean, it tips.", "Yes, it has wheels. Don't ask.", "A permit? The flowers are the permit.", "The chairs are from a wedding."],
		"order": ["Push off!", "Slowly, there's food on board.", "Duck, bridge!", "Next stop: your neighbor."],
		"ability": ["This one goes out to the whole block!", "One, two, three… ajúa!", "Louder, they can still think!", "And now, the same one again!"],
		"defeat": ["Save the speakers!", "Every man for his guitar!", "We hadn't even played \"El Rey\"!", "There goes the deposit."]}}}}
const CLUB_TRICKS := {"oaxaquenos": {"render": {"id": "render", "name": "Community mural", "joke": "You can't evict a mural. People have tried.",
	"plain": "In 12 seconds an enemy building becomes yours, for 14 Varos of paint. Never their Vecindad. Hit the Alebrije Catapult and the paint never dries. Ready again in 90 seconds."}},
	"veracruzanos": {"render": {"id": "render", "name": "Block party", "joke": "Nobody shuts down a party with a live band. They ask for one more song.",
	"plain": "In 12 seconds an enemy building becomes yours, for 14 Varos for the band. Never their Vecindad. Hit the Assault Trajinera and the party's over. Ready again in 90 seconds."}},
	"poblanos": {"planton": {"id": "planton", "name": "Set up the stand", "joke": "Three stools, one trompo, no permit.",
	"plain": "He sets up on an avenue and closes the street around him for 20 seconds. Enemies wait or go around; Bicitaxistas slip through. Ready again in 90 seconds."}}}
const RTS_ROLES := ["worker", "scout", "melee", "ranged", "armored", "siege", "support", "none"]
const BARKS := ["select", "order", "ability", "defeat"]
const ABILITIES := {"none": [], "thick_skin": ["armor"], "shortcut": [], "hunt_weakest": [], "opening_stun": ["ms"],
	"brew": ["heal"], "splash": ["percent", "radius"], "payday": ["varos"], "live": ["percent"],
	"rent_due": ["every_ms", "damage"], "demolition": ["every_ms", "damage", "radius"]}
const EFFECTS := {"scale": ["stat", "percent", "target"], "add": ["stat", "amount", "target"], "armor": ["amount", "target"],
	"periodic_stun": ["every_ms", "ms"], "opening_slow": ["percent", "ms"], "opening_hold": ["ms"], "regen": ["per_second"],
	"win_varos": ["varos"], "on_ally_fall_heal": ["amount"], "varos": ["amount"], "rent": ["amount"], "free_reroll": ["amount"]}
const STATS := ["health", "damage", "attack_speed", "move", "range", "healing"]
const TARGETS := ["all", "ranged", "melee"]

static var _data: Dictionary = {}
static var _index: Dictionary = {}
static var _rts: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var loaded := load_path(PATH)
		assert(loaded.ok, "Canon is invalid: " + str(loaded.get("reason", "")))
		_data = loaded.data
		for section in ["archetypes", "buildings", "traits", "events", "ages", "cards", "city", "verbs", "tricks", "rivals", "bosses"]:
			for entry in _data[section]:
				_index["%s/%s" % [section, entry.id]] = entry
	return _data

static func load_path(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var problem := validate(parsed)
	return {"ok": problem.is_empty(), "reason": problem, "data": parsed}

static func archetype(id: String) -> Dictionary:
	return _entry("archetypes", id)

static func trait_of(id: String) -> Dictionary:
	return _entry("traits", id)

static func event(id: String) -> Dictionary:
	return _entry("events", id)

static func age(id: String) -> Dictionary:
	return _entry("ages", id)

## A card picked with an RTS age: {name, plain, joke, art.icon}.
static func card(id: String) -> Dictionary:
	return _entry("cards", id)

## The city's own rules in the RTS: rent, payday, rush_hour, metro.
static func city(id: String) -> Dictionary:
	return _entry("city", id)

## What only one club does in the RTS: tequio, mole, exchange.
static func verb(id: String) -> Dictionary:
	return _entry("verbs", id)

## The street trick of a fighter: junta, planton, tarjetazo, render.
static func trick(id: String, club: String = "") -> Dictionary:
	return CLUB_TRICKS.get(club, {}).get(id, _entry("tricks", id))

static func boss(id: String) -> Dictionary:
	return _entry("bosses", id)

static func rival(id: String) -> Dictionary:
	return _entry("rivals", id)

static func has(section: String, id: String) -> bool:
	data()
	return _index.has("%s/%s" % [section, id])

static func ids(section: String) -> Array[String]:
	var out: Array[String] = []
	for entry in data()[section]:
		out.append(str(entry.id))
	return out

## The archetype that fills an RTS role, for example "worker" -> foraneo.
static func for_rts(role: String) -> Dictionary:
	for entry in data().archetypes:
		if entry.rts_role == role:
			return entry
	return {}

## What the RTS calls one of its unit or building ids, with the plain rule and the joke:
## {name, plain, joke}, in the words of `club` when it fields its own person. Empty for anything that isn't one. Source text; translate when shown.
static func rts(id: String, club: String = "") -> Dictionary:
	if CLUB_UNITS.get(club, {}).has(id):
		return CLUB_UNITS[club][id]
	if _rts.is_empty():
		for entry in data().archetypes:
			if entry.has("rts"):
				var role: String = "bicitaxi" if entry.rts_role == "scout" else entry.rts_role
				_rts[role] = {"name": entry.rts.name, "plain": entry.rts.plain, "joke": entry.joke, "archetype": entry.id}
		for entry in data().buildings:
			_rts[entry.id] = {"name": entry.name, "plain": entry.plain, "joke": entry.joke}
	return _rts.get(id, {})

## One translated line of what someone says. The caller owns the variety: pass any
## growing number and lines rotate without repeating back to back.
static func bark(source: Dictionary, moment: String, turn: int) -> String:
	var lines: Array = source.get("barks", {}).get(moment, [])
	return "" if lines.is_empty() else String(TranslationServer.translate(str(lines[posmod(turn, lines.size())])))

## Lines already played, per speaker and moment: every line plays once before any repeats.
static var _bags: Dictionary = {}

## A fresh line for this moment: shuffled, never the same line twice in a row. Looks only,
## so it doesn't need to be the same on every device.
static func fresh(source: Dictionary, moment: String) -> String:
	var lines: Array = source.get("barks", {}).get(moment, [])
	return String(TranslationServer.translate(str(pick("%s/%s" % [source.get("id", ""), moment], lines)))) if not lines.is_empty() else ""

## The next line from a shuffle bag kept under `key`.
static func pick(key: String, lines: Array) -> Variant:
	if lines.is_empty():
		return ""
	var bag: Array = _bags.get(key, [])
	if bag.is_empty():
		var last: int = _bags.get(key + "#last", -1)
		for i in lines.size():
			bag.append(i)
		bag.shuffle()
		if bag.size() > 1 and bag[-1] == last:
			bag.reverse()
	var index: int = bag.pop_back()
	_bags[key] = bag
	_bags[key + "#last"] = index
	return lines[mini(index, lines.size() - 1)]

static func _entry(section: String, id: String) -> Dictionary:
	data()
	assert(_index.has("%s/%s" % [section, id]), "Unknown canon %s: %s" % [section, id])
	return _index["%s/%s" % [section, id]]

## Empty when the canon is sound, otherwise the first problem found.
static func validate(value: Variant) -> String:
	if not value is Dictionary or value.get("schema_version") != 1.0 or not value.get("canon_id") is String:
		return "canon_schema"
	var d: Dictionary = value
	var seen := {}
	for rule in [["archetypes", 12], ["buildings", 7], ["traits", 9], ["events", 12], ["ages", 4], ["cards", 6], ["city", 11], ["verbs", 3], ["tricks", 4], ["rivals", 24], ["bosses", 2]]:
		if not d.get(rule[0]) is Array or d[rule[0]].size() < rule[1]:
			return "too_few_" + rule[0]
		for entry in d[rule[0]]:
			if not entry is Dictionary or not _text(entry.get("id")) or not _text(entry.get("name")) or seen.has("%s/%s" % [rule[0], entry.id]):
				return "entry_%s_%s" % [rule[0], entry.get("id", "?") if entry is Dictionary else "?"]
			seen["%s/%s" % [rule[0], entry.id]] = true
			# A joke never stands alone: the plain rule sits beside it.
			if rule[0] != "rivals" and (not _text(entry.get("joke")) or not _text(entry.get("plain")) or entry.joke == entry.plain):
				return "missing_plain_rule_%s" % entry.id
	if not d.get("star_percent") is Array or d.star_percent.size() != 3:
		return "star_percent"
	var members := {}
	for a in d.archetypes:
		if a.get("class") not in CLASSES or a.get("faction") not in FACTIONS or a.get("role") not in ROLES or a.get("rts_role") not in RTS_ROLES or a.get("unlock_age") not in AGES:
			return "archetype_reference_" + a.id
		if not _whole(a.get("cost"), 1) or not a.get("stats") is Dictionary:
			return "archetype_stats_" + a.id
		for stat in ["health", "damage", "range", "attack_ms", "move"]:
			if not _whole(a.stats.get(stat), 1):
				return "archetype_stats_" + a.id
		if not _whole(a.stats.get("armor"), 0) or not _ability(a.get("ability")):
			return "archetype_ability_" + a.id
		if not _barks(a.get("barks"), 2):
			return "archetype_barks_" + a.id
		if not a.get("art") is Dictionary or not _text(a.art.get("portrait")) or not _text(a.art.get("sprite")):
			return "archetype_art_" + a.id
		if a.rts_role != "none" and (not a.get("rts") is Dictionary or not _text(a.rts.get("name")) or not _text(a.rts.get("plain"))):
			return "archetype_rts_" + a.id
		for group in [a["class"], a.faction]:
			members[group] = int(members.get(group, 0)) + 1
	for id in RTS_BUILDINGS:
		if not seen.has("buildings/" + id):
			return "building_missing_" + id
	for t in d.traits:
		if t.get("kind") == "faction" and (not t.get("rts") is Dictionary or not _text(t.rts.get("verb")) or not _text(t.rts.get("plain"))):
			return "trait_rts_" + t.id
		if t.get("kind") not in ["class", "faction"] or t.id not in (CLASSES if t.kind == "class" else FACTIONS):
			return "trait_reference_" + t.id
		if not _whole(t.get("needs"), 1) or int(members.get(t.id, 0)) < int(t.needs) or not _effects(t.get("effects"), seen) or t.effects.is_empty():
			return "trait_rules_" + t.id
	for group in CLASSES + FACTIONS:
		if not seen.has("traits/" + group):
			return "trait_missing_" + group
	for e in d.events:
		if not _whole(e.get("weight"), 1) or not e.get("modes") is Dictionary:
			return "event_rules_" + e.id
		for mode in MODES:
			if not _effects(e.modes.get(mode), seen) or e.modes[mode].is_empty():
				return "event_effects_%s_%s" % [e.id, mode]
	var rent := -1
	for i in AGES.size():
		var age_entry: Dictionary = d.ages[i]
		if age_entry.id != AGES[i] or not _whole(age_entry.get("rent"), 0) or int(age_entry.rent) <= rent or not _whole(age_entry.get("max_cost"), 1) or not age_entry.get("rounds") is Array:
			return "age_rules_" + str(age_entry.id)
		rent = int(age_entry.rent)
	for c in d.cards:
		if c.get("age") not in AGES or not c.get("art") is Dictionary or not _text(c.art.get("icon")):
			return "card_rules_" + c.id
	for b in d.bosses:
		if not seen.has("archetypes/" + str(b.get("archetype"))) or not _whole(b.get("health_percent"), 100) or not _whole(b.get("damage_percent"), 100) or not _ability(b.get("ability")) or not _barks(b.get("barks"), 1):
			return "boss_rules_" + b.id
	return ""

static func _ability(value: Variant) -> bool:
	if not value is Dictionary or not ABILITIES.has(value.get("id")):
		return false
	return ABILITIES[value.id].all(func(key: String) -> bool: return _whole(value.get(key), 1))

static func _barks(value: Variant, least: int) -> bool:
	return value is Dictionary and BARKS.all(func(moment: String) -> bool:
		return value.get(moment) is Array and value[moment].size() >= least and value[moment].all(_text))

static func _effects(value: Variant, seen: Dictionary) -> bool:
	if not value is Array:
		return false
	for effect in value:
		if not effect is Dictionary or not EFFECTS.has(effect.get("kind")):
			return false
		for key in EFFECTS[effect.kind]:
			if not effect.has(key):
				return false
			if key == "stat":
				if effect.stat not in STATS:
					return false
			elif key == "target":
				if effect.target not in TARGETS and not (str(effect.target).begins_with("class:") and str(effect.target).trim_prefix("class:") in CLASSES):
					return false
			elif not _whole(effect[key], -100):
				return false
		for id in effect.get("except", []):
			if not seen.has("archetypes/" + str(id)):
				return false
	return true

static func _text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()

static func _whole(value: Variant, least: int) -> bool:
	return (value is int or value is float) and float(value) == float(int(value)) and int(value) >= least
