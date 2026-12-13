extends RefCounted

## Exercises the public input paths with the disposable --tour save.
var game
var prefix := ""
var failures := 0

func _check(ok: bool, name: String) -> void:
	if not ok:
		failures += 1
		push_error("Menu review: " + name)

func _shot(name: String, book) -> void:
	await game.get_tree().create_timer(0.35).timeout
	var safe := Handset.content().grow(1.0)
	var previous := safe.position.y
	for row in book.leaf.rows:
		var box: Rect2 = row.get_global_rect()
		_check(safe.encloses(box) and previous <= box.position.y + 0.1, name + " / " + row.text)
		previous = box.end.y
	await game._snap(prefix + name)

func _press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await game.get_tree().process_frame

func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await game.get_tree().process_frame

func _tap(book, id: String, side := 0) -> void:
	var i: int = book.leaf.ids.find(id)
	if i < 0:
		_check(false, "Missing " + id)
		return
	var rect: Rect2 = book.leaf.rows[i].get_global_rect()
	var point := rect.get_center() + Vector2(side * rect.size.x * 0.25, 0)
	for down in [true, false]:
		game._touch_hud(point, down, 2)
		await game.get_tree().create_timer(0.08).timeout

func run(main, phone: bool) -> int:
	game = main
	prefix = "touch_ui_" if phone else "ui_"
	Game.flags.met_maren = true
	Game.flags.prologue_seen = true
	Game.flags.page_orchard = true
	Game.craft_points = 2
	SaveGame.write_save()
	game.running = false
	game._show_title()
	var front = game.title
	await _shot("continue", front)
	var wick: Vector2 = front.stage.fire.position
	var hall: Vector2 = front.stage.hall.position
	await game.get_tree().create_timer(2.4).timeout
	await _shot("drift", front)
	_check(wick.distance_to(front.stage.fire.position) > 1.0 and hall.distance_to(front.stage.hall.position) > 0.1, "Living title")
	if phone:
		await _tap(front, "begin")
	else:
		await _press(KEY_DOWN)
		await _press(KEY_ENTER)
	_check(front.leaf.page == "confirm" and front.leaf.index == 1, "Safe confirmation")
	await _shot("confirm", front)
	if phone:
		await _tap(front, "back")
		await _tap(front, "options")
		await _tap(front, "Music", -1)
	else:
		await _press(KEY_ESCAPE)
		await _press(KEY_DOWN)
		await _press(KEY_ENTER)
		await _press(KEY_LEFT)
	_check(front.leaf.page == "options" and Game.levels.Music == 90, "Music step")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.9)), "Music bus")
	await _tap(front, "Air", -1)
	await _tap(front, "Sfx", -1)
	for channel in ["Air", "Sfx", "Ui"]:
		_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(channel)), linear_to_db(0.9)), channel + " bus")
	await _shot("settings", front)
	if phone:
		await _tap(front, "back")
		await _tap(front, "help")
	else:
		await _pad(JOY_BUTTON_B)
		await _pad(JOY_BUTTON_DPAD_DOWN)
		await _pad(JOY_BUTTON_A)
	_check(front.leaf.page == "help", "Control map")
	await _shot("controls", front)
	await _tap(front, "guide")
	await _shot("guide", front)
	await _tap(front, "back")
	if not phone:
		await _press(KEY_UP)
		await _shot("keys", front)
	if phone:
		await _tap(front, "back")
	else:
		await _pad(JOY_BUTTON_B)
	_check(SaveGame.has_save() and front.leaf.page == "root", "Checkpoint intact")
	await _tap(front, "continue")
	await game.get_tree().create_timer(0.45).timeout
	_check(game.running and game.title == null, "Continue")
	if not game.running:
		return failures
	game.hud._set_paused(true)
	var pause = game.hud.pause_layer
	await _shot("pause", pause)
	if phone:
		await _tap(pause, "options")
		await _tap(pause, "touch")
		await _tap(pause, "back")
		await _tap(pause, "resume")
		_check(not game.hud.runes.visible and not game.get_tree().paused, "Runes off")
		var at: Vector2 = game.hud.mask.get_global_rect().get_center()
		game._touch_hud(at, true, 3)
		await game.get_tree().create_timer(0.1).timeout
		game._touch_hud(at, false, 3)
		_check(game.get_tree().paused, "Mask with runes off")
		await _tap(pause, "options")
		await _tap(pause, "touch")
		await _tap(pause, "back")
		_check(InputDevice.runes_on(), "Runes restored")
	else:
		await _press(KEY_3)
		_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Mute shortcut")
		await _press(KEY_3)
		_check(Game.music_enabled and Game.levels.Music == 90, "Restore music level")
	await _tap(pause, "cloak")
	await _tap(pause, "Ward")
	_check(Game.craft_points == 1 and Game.rank_ward == 1, "One thread")
	await _shot("cloak", pause)
	await _tap(pause, "back")
	await _tap(pause, "pages")
	await _shot("pages", pause)
	await _tap(pause, "leaf", 1)
	_check(pause.paper == 1 and pause.leaf.passage.text == "This page is missing.", "Hidden pages")
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_B)
	_check(not game.get_tree().paused, "Pad resume")
	game.get_tree().paused = false
	print("MENU_REVIEW failures=", failures)
	return failures
