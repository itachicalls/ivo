extends RefCounted

# Steps: walk x, lift x height-above-floor, door x room, ask flag,
# beam frames [flag], check flag. Stop on the floor for each boss reveal.
const ROUTE := [
	["walk", 800], ["check", "weir_open"], ["door", 100, "weir"],
	["walk", 1310], ["lift", 4110, 180], ["door", 5550, "nave"],
	["lift", 2130, 1640], ["door", 2550, "loft"],
	["walk", 1300], ["lift", 3900, 180], ["door", 4960, "choir"],
	["walk", 390], ["check", "met_choir"], ["beam", 200],
	["lift", 2920, 300], ["beam", 240, "aviary_true"], ["check", "pendulum"],
	["lift", 3350, 620], ["door", 3570, "weir"],
	# Step off the right end of the balcony before walking under the door.
	["walk", 1040], ["door", 50, "conservatory"],
	["walk", 1500], ["check", "aviary_told"], ["walk", 2440], ["check", "ink_open"],
	["lift", 900, 540], ["door", 420, "ink"],
	["walk", 1300], ["lift", 3240, 170], ["walk", 4000], ["ask", "sentence"],
	["lift", 4480, 180, "ribs"],
	["walk", 1050], ["ask", "quiet"], ["check", "hands_seen"],
	["walk", 1810], ["lift", 4310, 190], ["check", "met_ribs"],
	["walk", 4580], ["beam", 170], ["walk", 4950], ["beam", 170],
	["walk", 5320], ["beam", 200, "registrar"], ["door", 6490, "salt"],
	["walk", 1310], ["lift", 3130, 230], ["check", "met_salt"],
	["walk", 3780], ["guard", 2400, "parry"], ["door", 5280, "nursery"],
	["walk", 1570], ["ask", "lend"], ["check", "lent_burst"],
	["walk", 3370], ["check", "met_nursery"], ["walk", 4000],
	["guard", 1800, "draft_kept"], ["door", 5280, "canopy"],
]

var main: Node
var keeper: Ivo

func run(game: Node) -> String:
	main = game
	keeper = game.player
	var deaths := Game.deaths
	print("BOOK assists: inherited invulnerability, vertical lift over gaps, lantern and guard refills, panel skips")
	for step: Array in ROUTE:
		var before := Game.room
		var ok := await _step(step)
		InputDevice.set_move(0.0)
		Input.action_release("guard")
		Input.action_release("lantern")
		if not ok or not await _settle() or Game.deaths != deaths:
			return "%s %s failed: room=%s at %s mode=%s revisions=%d" % [
				before, step, Game.room, keeper.global_position, main.director.mode, Game.deaths - deaths]
		if before != Game.room:
			print("BOOK ", before, " -> ", Game.room)

	# Turning back at the foot of the canopy is the Tended ending.
	InputDevice.set_move(-1.0)
	for i in 240:
		await game.get_tree().physics_frame
		if Game.staged:
			break
	InputDevice.set_move(0.0)
	var error: String = await game._skip_panels()
	if error != "":
		return "canopy at %s: %s" % [keeper.global_position, error]
	if not Game.flags.get("ending_tended", false):
		return "credits finished without ending_tended"
	return ""

func _step(step: Array) -> bool:
	match step[0]:
		"check":
			return bool(Game.flags.get(step[1], false))
		"ask":
			return await main._ask() and await _settle() and bool(Game.flags.get(step[1], false))
		"walk", "lift", "door":
			return await _move(step)
		"beam", "guard":
			if step[0] == "guard":
				Input.action_press("guard")
			Input.action_press("lantern")
			for i in int(step[1]):
				await main.get_tree().physics_frame
				Game.soot = 1.0
				keeper.guard_pool = 1.0
				keeper.iframe = 99999.0
				if step.size() > 2 and Game.flags.get(step[2], false):
					return true
			return step.size() == 2
	return false

# A velocity assist, never a transform change. Horizontal travel and all
# overlaps still go through normal player movement and collision handling.
func _move(step: Array) -> bool:
	var room := Game.room
	var x := float(step[1])
	var lifting: bool = step[0] == "lift"
	var door: String = step[2] if step[0] == "door" else (step[3] if step.size() == 4 else "")
	var y: float = main.current.ground_y
	if lifting:
		y -= float(step[2])
		print("BOOK assist: ", room, " lift toward ", Vector2(x, y))
	for i in 2100:
		await main.get_tree().physics_frame
		if Game.room != room:
			return Game.room == door
		if keeper.suspended:
			Input.action_press("jump")
			await main.get_tree().physics_frame
			Input.action_release("jump")
			continue
		if Game.staged or Game.talking:
			InputDevice.set_move(0.0)
			if not await _settle():
				return false
			continue
		var dx := x - keeper.global_position.x
		var dy := y - keeper.global_position.y
		if lifting:
			keeper.velocity.y = clampf(dy * 10.0 - 40.0, -950.0, 700.0)
		if absf(dx) < 12 and door == "":
			if lifting and absf(dy) < 15:
				InputDevice.set_move(0.0)
				return await main._walk_to(x, 3.0)
			if not lifting and keeper.is_on_floor():
				return true
		InputDevice.set_move(clampf(dx / 45.0, -1.0, 1.0))
	return false

# A conversation may launch a painting before the stage is released.
func _settle() -> bool:
	var idle := 0
	for i in 1800:
		await main.get_tree().physics_frame
		if main.director.mode == "panels":
			main.director.skip()
		elif Game.speaking and i % 18 == 0:
			main._key(KEY_E, true)
			await main.get_tree().physics_frame
			main._key(KEY_E, false)
		if Game.talking or Game.staged or main.director.mode != "":
			idle = 0
		else:
			idle += 1
			if idle >= 8:
				return true
	return false
