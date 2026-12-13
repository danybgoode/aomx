extends RefCounted
## Del cuarto de azotea al rooftop: the apartment every mode feeds. Finished matches earn
## city experience; the apartment climbs four stages that follow the canon's ages.
## Stages unlock pocket archetypes and cosmetics, never stat power. Lives in the
## profile's `extra.depa`, so it travels with "Copy my progress".

const STAGES := [
	{"name": "Rooftop room", "rent": "Rent: $1,800 and the gas tank is yours", "xp": 0},
	{"name": "Flat with roommates", "rent": "Rent: $6,500, split four ways, paid by one", "xp": 60},
	{"name": "Flat in the Narvarte", "rent": "Rent: $14,000, deposit, guarantor and a letter from your boss", "xp": 180},
	{"name": "Rooftop bar, reservations only", "rent": "Rent: yes", "xp": 400},
]
const XP_FINISHED := 10
const XP_WON := 10
const XP_DAILY := 5
## Mexico City has kept UTC-6 all year since 2022; the week turns on Monday there.
const CDMX_OFFSET := -6 * 3600
const CHEST_STAGE := 2

## Everything you can earn. `how` is what the collection says while it's locked.
const ITEMS := [
	{"id": "skin_asfalto", "kind": "skin", "name": "Worn asphalt", "how": "Yours from the start", "base": "50555a", "mine": "4d85c7", "theirs": "cc4d4d"},
	{"id": "skin_adoquin", "kind": "skin", "name": "Roma cobblestones", "how": "Move into the flat with roommates", "base": "6b5a4c", "mine": "6fa6d8", "theirs": "d0644f"},
	{"id": "skin_banqueta", "kind": "skin", "name": "Narvarte sidewalk", "how": "Move into the Narvarte flat", "base": "62615b", "mine": "4f8fc0", "theirs": "c25a4a"},
	{"id": "skin_parque", "kind": "skin", "name": "Parque México lawn", "how": "Open the rooftop bar", "base": "3f6a3c", "mine": "5aa0d6", "theirs": "d06a5a"},
	{"id": "frame_sencillo", "kind": "frame", "name": "Plain ring", "how": "Yours from the start", "color": "63b3ee", "rings": 1},
	{"id": "frame_jacaranda", "kind": "frame", "name": "Jacaranda ring", "how": "Move into the flat with roommates", "color": "a58be8", "rings": 1},
	{"id": "frame_chile", "kind": "frame", "name": "Chile de árbol ring", "how": "Win your first match", "color": "ff6b5e", "rings": 1},
	{"id": "frame_talavera", "kind": "frame", "name": "Talavera ring", "how": "Comes in a quincena chest", "color": "3d6fd6", "rings": 2},
	{"id": "frame_oro", "kind": "frame", "name": "Gold ring", "how": "Open the rooftop bar", "color": "f1c765", "rings": 2},
	{"id": "frame_mudanza", "kind": "frame", "name": "Moving-day ring", "how": "Move out of the rooftop bar once", "color": "f6ecd6", "rings": 3},
	{"id": "decor_medallon", "kind": "decor", "name": "Plaza medallion", "how": "Finish your first match", "art": "prop_plaza_medallion"},
	{"id": "decor_carrito", "kind": "decor", "name": "Tamale cart", "how": "Move into the Narvarte flat", "art": "prop_gold_cart"},
	{"id": "decor_jacaranda", "kind": "decor", "name": "Potted jacaranda", "how": "Comes in a quincena chest", "art": "prop_jacaranda"},
	{"id": "decor_barricada", "kind": "decor", "name": "Road-works barrier", "how": "Comes in a quincena chest", "art": "prop_barricade"},
	{"id": "decor_cibeles", "kind": "decor", "name": "Cibeles fountain", "how": "Show up for your colonia on 5 days in one week", "art": "prop_cdmx_cibeles"},
]
## Rooms that earn apartment Varos while you're away. Never spendable inside a run.
const ROOMS := [
	{"id": "cocina", "name": "Kitchen", "stage": 0, "rate": 4, "line": "Tamales to order. The neighbors pay in cash."},
	{"id": "sala", "name": "Living room", "stage": 1, "rate": 6, "line": "Your roommate rents out the sofa on weekends."},
	{"id": "azotea", "name": "Rooftop", "stage": 2, "rate": 10, "line": "The neighbors' clothesline, at a fair price."},
]
const MAX_LEVEL := 5
## Rooms stop filling after 8 hours away.
const CAP_SECONDS := 8 * 3600
## Each upgrade also counts toward moving up.
const UPGRADE_XP := 15
## Charged at the first collection of each Mexico City week; it grows with the stage.
const RENT := [0, 10, 25, 50]
const STAGE_GIFTS := [[], ["skin_adoquin", "frame_jacaranda"], ["skin_banqueta", "decor_carrito"], ["skin_parque", "frame_oro"]]
const CHEST_ITEMS := ["frame_talavera", "decor_jacaranda", "decor_barricada"]

var profile: RefCounted
var state: Dictionary

func _init(owner: RefCounted) -> void:
	profile = owner
	state = clean(profile.data.extra.get("depa"))
	profile.data.extra.depa = state

## Whatever a save holds, only well-formed apartment state survives.
static func clean(value: Variant) -> Dictionary:
	var out := {"xp": 0, "best_stage": 0, "moves": 0, "owned": ["skin_asfalto", "frame_sencillo"], "skin": "skin_asfalto", "frame": "frame_sencillo", "wall": [], "chest_week": -1,
		"varos": 0, "rooms": {"cocina": 1, "sala": 0, "azotea": 0}, "collected_at": 0, "rent_week": -1, "daily_day": ""}
	if not value is Dictionary:
		return out
	for key in ["xp", "moves", "chest_week", "varos", "collected_at", "rent_week"]:
		if value.get(key) is float or value.get(key) is int:
			out[key] = maxi(-1 if key in ["chest_week", "rent_week"] else 0, int(value[key]))
	if value.get("rooms") is Dictionary:
		for room in ROOMS:
			var level: Variant = value.rooms.get(room.id)
			if level is float or level is int:
				out.rooms[room.id] = clampi(int(level), 1 if room.id == "cocina" else 0, MAX_LEVEL)
	if value.get("daily_day") is String and value.daily_day.length() == 10:
		out.daily_day = value.daily_day
	if value.get("best_stage") is float or value.get("best_stage") is int:
		out.best_stage = clampi(int(value.best_stage), 0, STAGES.size() - 1)
	if value.get("owned") is Array:
		for id in value.owned:
			if id is String and has_item(id) and id not in out.owned:
				out.owned.append(id)
	for key in ["skin", "frame"]:
		var id: Variant = value.get(key)
		if id is String and id in out.owned and item(id).kind == key:
			out[key] = id
	if value.get("wall") is Array:
		for id in value.wall:
			if id is String and id in out.owned and item(id).kind == "decor" and id not in out.wall:
				out.wall.append(id)
	out.best_stage = maxi(out.best_stage, stage_for(out.xp))
	return out

static func has_item(id: String) -> bool:
	return ITEMS.any(func(entry: Dictionary) -> bool: return entry.id == id) or (id.begins_with("poster_") and Canon.has("archetypes", id.trim_prefix("poster_")))

static func item(id: String) -> Dictionary:
	for entry in ITEMS:
		if entry.id == id:
			return entry
	if id.begins_with("poster_") and Canon.has("archetypes", id.trim_prefix("poster_")):
		var who := Canon.archetype(id.trim_prefix("poster_"))
		return {"id": id, "kind": "decor", "name": "%s poster", "who": who.name, "how": "Comes in a quincena chest once you've met them", "art": who.art.portrait}
	return {}

## Posters exist for everyone in the canon; they join the collection as you meet people.
static func all_items() -> Array:
	var out: Array = ITEMS.duplicate()
	for who in Canon.data().archetypes:
		out.append(item("poster_" + str(who.id)))
	return out

static func stage_for(xp: int) -> int:
	var at := 0
	for i in STAGES.size():
		if xp >= int(STAGES[i].xp):
			at = i
	return at

func stage() -> int:
	return stage_for(int(state.xp))

func age() -> Dictionary:
	return Canon.data().ages[stage()]

## Progress toward the next stage, 0..1, or 1 at the top.
func progress() -> float:
	var at := stage()
	if at == STAGES.size() - 1:
		return 1.0
	return float(int(state.xp) - int(STAGES[at].xp)) / float(int(STAGES[at + 1].xp) - int(STAGES[at].xp))

## People you've met: the canon unlocks each archetype at an age, and your apartment's
## best stage so far decides which ages you've reached. Moving out never forgets anyone.
func met(id: String) -> bool:
	return ages_index(id) <= int(state.best_stage)

func ages_index(id: String) -> int:
	var ages: Array = Canon.data().ages.map(func(entry: Dictionary) -> String: return str(entry.id))
	return ages.find(str(Canon.archetype(id).unlock_age))

func locked() -> Array:
	var out: Array = []
	for who in Canon.data().archetypes:
		if not met(str(who.id)):
			out.append(str(who.id))
	out.sort()
	return out

func owns(id: String) -> bool:
	return id in state.owned

## Records a finished match in any mode. Returns what changed, for the result screen.
func finished(won: bool, daily: bool = false, unix: int = 0) -> Dictionary:
	if daily and unix > 0:
		state.daily_day = cdmx_day(unix)
	return _gain(XP_FINISHED + (XP_WON if won else 0) + (XP_DAILY if daily else 0), won, true)

func _gain(gained: int, won: bool, from_match: bool) -> Dictionary:
	var before := stage()
	state.xp = int(state.xp) + gained
	var items: Array = []
	if from_match:
		_give("decor_medallon", items)
	if won:
		_give("frame_chile", items)
	var now := stage()
	for i in range(before + 1, now + 1):
		for id in STAGE_GIFTS[i]:
			_give(id, items)
	var newly: Array = []
	if now > int(state.best_stage):
		var was := locked()
		state.best_stage = now
		newly = was.filter(func(id: String) -> bool: return met(id))
	profile.save()
	return {"xp": gained, "stage_up": now > before, "stage": now, "items": items, "met": newly}

## The fight for Cibeles: the server counts the days you played this week, and five of
## them earn the fountain. Returns true the first time.
func earn_cibeles(days_played: int, goal: int) -> bool:
	if goal <= 0 or days_played < goal or owns("decor_cibeles"):
		return false
	state.owned.append("decor_cibeles")
	profile.save()
	return true

func _give(id: String, into: Array) -> void:
	if not owns(id):
		state.owned.append(id)
		into.append(id)

func equip(id: String) -> bool:
	if not owns(id) or item(id).kind not in ["skin", "frame"]:
		return false
	state[item(id).kind] = id
	profile.save()
	return true

## Decor hangs on the wall; a bigger apartment has room for more.
func wall_room() -> int:
	return 2 + stage()

func toggle_wall(id: String) -> bool:
	if not owns(id) or item(id).kind != "decor":
		return false
	if id in state.wall:
		state.wall.erase(id)
	elif state.wall.size() < wall_room():
		state.wall.append(id)
	else:
		return false
	profile.save()
	return true

## The week number in Mexico City, Monday first.
static func week(unix: int) -> int:
	return floori(float(floori(float(unix + CDMX_OFFSET) / 86400.0) + 3) / 7.0)

func chest_ready(unix: int) -> bool:
	return int(state.best_stage) >= CHEST_STAGE and int(state.chest_week) != week(unix)

## What this week's chest would hold: something you don't own yet, the same pick on any
## device that has the same progress.
func chest_pick(unix: int) -> String:
	var pool: Array = CHEST_ITEMS.duplicate()
	for who in Canon.data().archetypes:
		if met(str(who.id)):
			pool.append("poster_" + str(who.id))
	pool = pool.filter(func(id: String) -> bool: return not owns(id))
	if pool.is_empty():
		return ""
	var roll := ("%s:%d" % [profile.data.install_id, week(unix)]).sha256_text().substr(0, 8).hex_to_int()
	return pool[roll % pool.size()]

## Opens the week's chest. Returns the item id, or "" when the chest was empty.
func open_chest(unix: int) -> String:
	if not chest_ready(unix):
		return ""
	var id := chest_pick(unix)
	state.chest_week = week(unix)
	if not id.is_empty():
		state.owned.append(id)
	profile.save()
	return id

func can_move_out() -> bool:
	return stage() == STAGES.size() - 1

## Prestige: back to the rooftop room with a moving-day badge. Cosmetics and the people
## you've met stay; the wall comes down because the room is small again.
func move_out() -> bool:
	if not can_move_out():
		return false
	state.xp = 0
	state.moves = int(state.moves) + 1
	state.wall = state.wall.slice(0, wall_room())
	_give("frame_mudanza", [])
	profile.save()
	return true

## The calendar day in Mexico City, as the daily run counts it.
static func cdmx_day(unix: int) -> String:
	return Time.get_date_string_from_unix_time(unix + CDMX_OFFSET)

func daily_done(unix: int) -> bool:
	return state.daily_day == cdmx_day(unix)

static func room(id: String) -> Dictionary:
	for entry in ROOMS:
		if entry.id == id:
			return entry
	return {}

func room_open(id: String) -> bool:
	return int(state.best_stage) >= int(room(id).stage)

## Apartment Varos an hour, from every open room.
func per_hour() -> int:
	var total := 0
	for entry in ROOMS:
		if room_open(entry.id):
			total += int(entry.rate) * int(state.rooms[entry.id])
	return total

## The rooms start working the first time the apartment is opened on a clock.
func start_clock(unix: int) -> void:
	if int(state.collected_at) == 0:
		state.collected_at = unix
		state.rent_week = week(unix)
		profile.save()

func away(unix: int) -> int:
	return clampi(unix - int(state.collected_at), 0, CAP_SECONDS) if int(state.collected_at) > 0 else 0

func pending(unix: int) -> int:
	return per_hour() * away(unix) / 3600

func full(unix: int) -> bool:
	return int(state.collected_at) > 0 and unix - int(state.collected_at) >= CAP_SECONDS

## Banks what the rooms made and, once a week, pays the rent. A clock that went
## backwards restarts the rooms without paying anything.
func collect(unix: int) -> Dictionary:
	start_clock(unix)
	var got := pending(unix) if unix >= int(state.collected_at) else 0
	state.varos = int(state.varos) + got
	state.collected_at = unix
	var rent := 0
	if week(unix) != int(state.rent_week):
		state.rent_week = week(unix)
		rent = mini(int(RENT[stage()]), int(state.varos))
		state.varos = int(state.varos) - rent
	profile.save()
	return {"got": got, "rent": rent, "rent_due": int(RENT[stage()])}

func upgrade_cost(id: String) -> int:
	var level := int(state.rooms[id])
	return int(room(id).rate) * 6 * maxi(1, level)

## Upgrades a room with apartment Varos. What the room made so far is banked first,
## at the old rate. Returns what changed for the apartment, or {} when it can't.
func upgrade(id: String, unix: int) -> Dictionary:
	if room(id).is_empty() or not room_open(id) or int(state.rooms[id]) >= MAX_LEVEL:
		return {}
	collect(unix)
	var cost := upgrade_cost(id)
	if int(state.varos) < cost:
		return {}
	state.varos = int(state.varos) - cost
	state.rooms[id] = int(state.rooms[id]) + 1
	return _gain(UPGRADE_XP, false, false)
