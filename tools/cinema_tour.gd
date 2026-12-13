extends RefCounted
## --tour --room=birth or --room=cinema. Uses only the tour's isolated save.

var game: Node
var tag := "film_"
var d: Director
var failures := 0

func run(main: Node, only: String, phone: bool) -> void:
	game = main
	d = game.director
	if phone:
		tag = "hand_"
	if only == "cinema":
		await _opening()
	for region in Pages.ORDER:
		Game.flags["card_" + region] = true
	if only == "cinema":
		await _entrance("tombs", 2380)
		await _entrance("pear", 290)
	await _birth()
	if only == "cinema":
		game._go("conservatory", "default", Vector2(1580, 976))
		await _frame(1.6, "return")
		_check(await game._read_on() and Game.flags.orchard_open, "return")
		Game.flags.weir_open = true
		await _entrance("choir", 220)
		await _choir(true)
		await _choir(false)
		game._go("ribs", "default", Vector2(980, 1096))
		await _frame(0.5, "chapel")
		game.current._memory()
		await _panels("memory")
		await _entrance("ribs", 4250)
		await _entrance("salt", 3120)
		await _entrance("nursery", 3380)
		await _interrupt()
		for which in ["tended", "spoken", "shared"]:
			await _ending(which)
	print("CINEMA_OK" if failures == 0 else "CINEMA_FAIL %d" % failures)

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CINEMA_FAIL " + label)

func _until(test: Callable, seconds: float = 8.0) -> bool:
	for i in int(seconds * 60):
		if test.call():
			return true
		await game.get_tree().physics_frame
	return false

func _panels(label: String) -> void:
	if not await _until(func(): return d.mode == "panels"):
		_check(false, label + " missing panels")
		return
	var count := d.shots.size()
	var seen := 0
	for step in 14:
		if d.mode != "panels":
			break
		var index := d.shot_i
		var line := d.line_i
		seen = maxi(seen, index + 1)
		await _frame(2.64, "%s_%d_%d" % [label, index, line])
		if d.shot_i == index and d.line_i == line:
			d._advance()
			if d.shot_i == index and d.line_i == line:
				await d.wait(0.15)
				d._advance()
	_check(seen == count and await _until(func(): return d.mode != "leaving"), label)

func _opening() -> void:
	game._show_title()
	game._begin(true)
	await _panels("prologue")
	await _frame(1.32, "wake_0")
	await _frame(2.12, "wake_1")
	_check(await game._read_on() and Game.flags.met_maren, "waking")
	await d.wait(0.9)
	game._on_travel("descent", "from_conservatory")
	await _frame(0.15, "cross_0")
	await _frame(0.33, "cross_1")
	await _frame(0.52, "cross_2")
	_check(not Game.staged and Game.room == "descent", "door")
	# The following montage cuts straight from the orchard gate to the Tombs.
	# Let the region lettering finish here, where the walk would have been.
	_check(await _until(func(): return not game.hud.card_tween.is_valid(), 10.0), "chapter fade")

func _entrance(id: String, x: float) -> void:
	game.player.facing = 1.0
	game._go(id, "default")
	game.player.global_position = Vector2(x, game.current.ground_y - 3)
	game.cinder.global_position = game.player.global_position - Vector2(95, 0)
	game.player.get_node("Camera").reset_smoothing()
	if not await _until(func(): return d.mode == "reveal", 0.8):
		_check(false, "missing " + id)
		return
	for index in 2:
		var shot: Dictionary = d.shots[index]
		await _frame(shot.move + shot.rest * 0.42, id + str(index))
		await _until(func(): return d.shot_i != index)
	_check(await _until(func(): return not Game.staged) and d.mode == "", "handoff " + id)

func _interrupt() -> void:
	Game.flags.met_pear = false
	Game.flags.cinder_following = false
	game._go("pear", "default")
	_check(await _until(func(): return d.mode == "reveal"), "skip setup")
	await d.wait(0.5)
	game._touch_hud(Vector2(420, 315), true, 3)
	game._touch_hud(Vector2(420, 315), false, 3)
	await d.wait(0.54)
	_check(not Game.staged and d.mode == "" and not game.player.get_node("Camera").staged, "touch skip")
	game._go("pear", "default")
	await d.wait(0.6)
	_check(d.mode == "" and not Game.staged, "repeat")
	Game.flags.cinder_following = true
	Game.flags.maren_witnessed = false
	Game.flags.orchard_open = false
	game._go("conservatory", "default", Vector2(1580, 976))
	_check(await _until(func(): return Game.staged and game.speech.active), "pause setup")
	game.hud._set_paused(true)
	_check(game.get_tree().paused, "pause in dialogue")
	game.hud.pause_layer._activate("leave", 0)
	await d.wait(0.6)
	_check(game.title != null and not Game.talking and not game.speech.active and not Game.flags.maren_witnessed, "abandon dialogue")
	game.title.queue_free()
	game.title = null
	game.running = true
	game._go("conservatory", "default", Vector2(1580, 976))
	_check(await _until(func(): return game.speech.active) and await game._read_on() and Game.flags.orchard_open, "restart dialogue")

func _choir(truth: bool) -> void:
	if not truth:
		Game.flags.aviary_sung = false
		Game.flags.aviary_true = false
		game._go("choir", "default")
		await d.wait(0.4)
	var room := game.current as ChoirRoom
	if truth:
		room.panes[0].receive_beam(2.0)
		room.panes[2].receive_beam(2.0)
		await _panels("song")
	else:
		game.player.global_position = Vector2(1430, 960)
		game.player.velocity = Vector2(180, -120)
		room.panes[1].receive_beam(2.0)
		await _frame(3.72, "song_lost")
		_check(game.player.global_position == Vector2(1430, 960), "airborne verse")
		await game._read_on()
	_check(await _until(func(): return not Game.staged) and Game.flags.pendulum and Game.flags.aviary_true == truth, "verse")

func _ending(which: String) -> void:
	var pos := Vector2(136, 3196) if which == "tended" else Vector2(1560, 296)
	game._go("canopy", "default", pos)
	await d.wait(0.55)
	if which == "tended":
		game.current._end_tended()
	else:
		Game.calmed = 4 if which == "shared" else 0
		Game.syllables = 2
		for verb in ["sentence", "quiet", "parry", "lend"]:
			Game.flags[verb] = true
		game.current._choose()
	await _frame(1.86, which + "_live")
	await _panels(which)
	_check(d.mode == "credits", "credits " + which)
	d.skip()
	await d.wait(1.75)
	_check(game.title != null and not d.root.visible and not Game.staged and Game.flags["ending_" + which], "title " + which)
	game.title.queue_free()
	game.title = null
	game.running = true

func _frame(seconds: float, label: String) -> void:
	await game.get_tree().create_timer(seconds).timeout
	if DisplayServer.get_name() != "headless":
		await game._snap(tag + label)

func _birth() -> void:
	game._go("pear", "default", Vector2(1820, 996))
	game.player.iframe = 0.0
	var pear: MourningPear
	for child in game.current.get_children():
		if child is MourningPear:
			pear = child
		if child is GlassMirror:
			child.receive_beam(2.0)
	await _frame(0.65, "birth_0")
	pear.seed.speak()
	await _frame(1.1, "birth_1")
	game.speech.advance()
	await _frame(1.24, "birth_2")
	await _frame(1.0, "birth_3")
	await _frame(1.8, "birth_4")
	var done: bool = await game._read_on()
	_check(done and game.cinder.visible and not Game.staged, "Cinder")
	await _frame(1.1, "birth_5")
