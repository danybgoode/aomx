extends SceneTree
## Bronca's rules: legal plays, Varos, buildings, overtime, and the same match from the same plays.

const Duel = preload("res://pocket/bronca/duel.gd")
const Bot = preload("res://pocket/bronca/bot.gd")
var failed := false

func _initialize() -> void:
	_content()
	_plays()
	_buildings()
	_endings()
	_replays()
	print("BRONCA_TEST ", "failed" if failed else "ok")
	quit(1 if failed else 0)

func starter() -> Array:
	return Duel.content().starter.duplicate()

func fresh(seed: int = 7) -> Duel:
	return Duel.new(seed, [starter(), starter()])

func _content() -> void:
	var cards: Array = Duel.content().cards
	check(cards.size() == 14, "twelve people and two events")
	for entry in cards:
		check(int(entry.cost) >= 1 and int(entry.cost) <= 10, entry.id + " can be paid for")
		check(not (Canon.event(entry.id) if entry.kind == "event" else Canon.archetype(entry.id)).is_empty(), entry.id + " is in the canon")
	check(Duel.deck_ok(starter()), "the starter deck is legal")
	check(not Duel.deck_ok(starter().slice(1)) and not Duel.deck_ok(["foraneo", "foraneo"] + starter().slice(2)), "a deck is eight different cards")
	for seed in [1, 77, 2147483646]:
		check(Duel.deck_ok(Duel.bot_deck(seed)), "the computer always brings a legal deck")
	check(not Duel.deck_ok(null) and not Duel.deck_ok([1, 2, 3, 4, 5, 6, 7, 8]), "junk is not a deck")

func _plays() -> void:
	var duel := fresh()
	check(duel.hands[0].size() == 4 and duel.queues[0].size() == 4, "four in hand, four to come")
	var id := ""
	for one in duel.hands[0]:
		if Duel.card(one).kind == "person":
			id = one
			break
	var cost := int(Duel.card(id).cost) * 1000
	var before: int = duel.varos[0]
	check(duel.act(0, id, 1700, 3000) == "their_side", "people start on your half")
	check(duel.act(0, id, 1700, 9000).is_empty(), "a card you can pay for goes down")
	check(duel.varos[0] == before - cost, "and costs its Varos")
	check(id not in duel.hands[0] and duel.hands[0].size() == 4 and duel.queues[0].back() == id, "it goes to the back of the deck")
	check(duel.act(0, id, 1700, 9000) == "not_in_hand" or not duel.act(0, id, 1700, 9000).is_empty(), "you can't play what isn't in your hand")
	for i in 400:
		duel.step()
	check(duel.varos[0] == int(Duel.content().varos.max), "Varos stop at the top")
	# A person walks up their lane.
	check(duel.people.is_empty() or duel.people.all(func(f: Dictionary) -> bool: return f.y < 9000), "people walk toward the rival")
	# Both ends of the street are the same street.
	check(Duel.flip(Duel.flip(Vector2i(1700, 9000), 1), 1) == Vector2i(1700, 9000), "turning the street twice changes nothing")

func _buildings() -> void:
	var duel := fresh()
	check(duel.stands.size() == 6 and duel.crowns(0) == 0, "three buildings each, none taken")
	duel._hurt_stand(duel.stands[3], 99999)
	check(duel.crowns(0) == 1 and duel.crowns(1) == 0, "a fallen stand counts")
	duel.varos[0] = 10000
	var id := ""
	for one in duel.hands[0]:
		if Duel.card(one).kind == "person" and one != "bicitaxista":
			id = one
			break
	var lane: int = duel.stands[3].x
	check(duel.refuse(0, id, lane, 5200).is_empty(), "its side of the avenue opens")
	check(duel.refuse(0, id, Duel.W - lane, 5200) == "their_side", "the other side stays shut")
	for stand in duel.stands:
		if stand.side == 1 and stand.king:
			duel._hurt_stand(stand, 99999)
	duel.step()
	check(duel.winner == 0, "taking their Cibeles wins on the spot")
	check(duel.crowns(0) == 3, "and counts as everything")

func _endings() -> void:
	var quiet := fresh()
	while quiet.winner == -1:
		quiet.step()
	check(quiet.winner == 2 and quiet.tick == Duel.last_tick(), "nobody moves: overtime, then a draw")
	var ahead := fresh()
	ahead._hurt_stand(ahead.stands[0], 99999)
	while ahead.winner == -1:
		ahead.step()
	check(ahead.winner == 1 and ahead.tick == int(Duel.content().regular_ticks), "ahead at three minutes wins without overtime")
	var scratched := fresh()
	scratched._hurt_stand(scratched.stands[4], 40)
	while scratched.winner == -1:
		scratched.step()
	check(scratched.winner == 0 and scratched.tick == Duel.last_tick(), "still tied after overtime: the most damaged building loses")
	var left := fresh()
	left.give_up(0)
	check(left.winner == 1, "leaving hands over the match")

func _replays() -> void:
	for level in 3:
		var duel := Duel.new(100 + level, [starter(), Duel.bot_deck(100 + level)], level)
		var pilot := Bot.new(5, 0, 1)
		while duel.winner == -1:
			pilot.think(duel)
			duel.step()
			duel.events.clear()
		# As it reaches the host: through JSON, where every number is a float.
		var record: Dictionary = JSON.parse_string(JSON.stringify(duel.recording()))
		var verdict := Duel.verify(record)
		check(verdict.ok and int(verdict.score) == duel.score(0), "the host replays a computer match to the same score (level %d)" % level)
		var greedy := record.duplicate(true)
		greedy.result.score += 10
		check(not Duel.verify(greedy).ok, "a changed score is caught")
		var rich := record.duplicate(true)
		rich.actions.insert(0, [0, 0, "broker", 1700, 9000])
		check(not Duel.verify(rich).ok, "a play that wasn't possible is caught")
		var padded := record.duplicate(true)
		padded.actions.insert(0, [0, 0, padded.actions[0][2], 1700, 300])
		check(Duel.verify(padded).get("reason") == "illegal_action", "one match can't be sent twice by padding it with refused plays")
		var weak := record.duplicate(true)
		weak.decks[1] = starter()
		check(Duel.verify(weak).get("reason") == "deck_invalid", "the computer's deck can't be swapped")
		var junk := record.duplicate(true)
		junk.actions = [["x"]]
		check(not Duel.verify(junk).ok and not Duel.settle(junk).ok, "a broken recording is refused, not run")
	# Two people: the list of plays alone decides.
	var live := Duel.new(55, [starter(), starter()])
	var pilots := [Bot.new(5, 0, 2), Bot.new(6, 1, 0)]
	while live.winner == -1:
		for pilot in pilots:
			pilot.think(live)
		live.step()
		live.events.clear()
	var both: Dictionary = JSON.parse_string(JSON.stringify(live.recording()))
	var settled := Duel.settle(both)
	check(settled.ok and settled.over and settled.winner == live.winner and settled.hash == live.state_hash(), "a live match settles to what both phones saw")
	var early := both.duplicate(true)
	early.ticks = 50
	early.actions = both.actions.filter(func(play: Array) -> bool: return play[0] <= 50)
	early.erase("result")
	check(not Duel.settle(early).get("over", false), "an unfinished match has no winner")
	early.forfeit = 0
	var gone := Duel.settle(early)
	check(gone.over and int(gone.winner) == 1 and int(gone.left) == 0, "unless someone left it")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)
		print("FAIL: ", label)
