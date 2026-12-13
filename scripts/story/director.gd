class_name Director
extends CanvasLayer
## Plays the game's scenes: painted panels with a narrator, the names at the end, and
## the small stagings in the world (where the camera looks, who walks where, who waits).

signal panels_done
signal credits_done

const FONT := "res://assets/fonts/CormorantGaramond-Regular.ttf"
const ITALIC := "res://assets/fonts/CormorantGaramond-Italic.ttf"
const BAR := 86.0

var root: Control
var black: ColorRect
var plates: Array[TextureRect] = []
var plate_from: Array[float] = [1.05, 1.05]
var plate_to: Array[float] = [1.13, 1.13]
var plate_drift: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var plate_age: Array[float] = [0.0, 0.0]
var plate_i := 0
var pool: TextureRect
var words: Label
var moth: TextureRect
var pass_label: Label
var flash_rect: ColorRect
var roll: Control
var roll_y := 0.0
var roll_h := 0.0

var mode := ""
var shots: Array = []
var shot_i := 0
var line_i := 0
var shown := 0.0
var lock := 0.0
var idle := 0.0
var t := 0.0
var since := 9.0
var held_stage := false
var lift: Tween
var regular: Font
var italic: Font

func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	regular = load(FONT)
	italic = load(ITALIC)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	add_child(root)
	black = ColorRect.new()
	black.color = Color(0.03, 0.015, 0.05, 1.0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)
	for i in 2:
		var plate := TextureRect.new()
		plate.set_anchors_preset(Control.PRESET_FULL_RECT)
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.modulate.a = 0.0
		root.add_child(plate)
		plates.append(plate)
	var vig := ColorRect.new()
	vig.color = Color(0, 0, 0, 0)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vignette.gdshader")
	mat.set_shader_parameter("strength", 0.8)
	vig.material = mat
	root.add_child(vig)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color(0.03, 0.015, 0.05, 1.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.anchor_top = float(i)
		bar.anchor_bottom = float(i)
		bar.offset_top = 0.0 if i == 0 else -BAR
		bar.offset_bottom = BAR if i == 0 else 0.0
		root.add_child(bar)
	# A pool of dusk behind the narrator's words, the same one the world's voices use.
	pool = TextureRect.new()
	if ResourceLoader.exists(Art.MIST_POOL):
		pool.texture = load(Art.MIST_POOL)
	pool.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pool.stretch_mode = TextureRect.STRETCH_SCALE
	pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pool.modulate = Color(0.035, 0.015, 0.07, 0.0)
	_anchor_low(pool, 1700.0, 330.0, 20.0)
	root.add_child(pool)
	words = Label.new()
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_font_size_override("font_size", 50)
	words.add_theme_color_override("font_shadow_color", Color(0.12, 0.04, 0.08, 0.9))
	words.add_theme_constant_override("shadow_offset_x", 0)
	words.add_theme_constant_override("shadow_offset_y", 2)
	words.add_theme_constant_override("outline_size", 10)
	words.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.09, 0.85))
	_anchor_low(words, 1400.0, 170.0, 104.0)
	root.add_child(words)
	moth = TextureRect.new()
	if ResourceLoader.exists(Art.MOTH_SMALL):
		moth.texture = load(Art.MOTH_SMALL)
	moth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	moth.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	moth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moth.anchor_left = 0.5
	moth.anchor_right = 0.5
	moth.anchor_top = 1.0
	moth.anchor_bottom = 1.0
	moth.offset_left = -22.0
	moth.offset_right = 22.0
	moth.offset_top = -108.0
	moth.offset_bottom = -70.0
	moth.pivot_offset = Vector2(22, 19)
	moth.modulate = Color(1.3, 1.15, 1.0, 0.0)
	root.add_child(moth)
	pass_label = Label.new()
	pass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pass_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass_label.add_theme_font_size_override("font_size", 26)
	pass_label.add_theme_font_override("font", italic)
	pass_label.add_theme_color_override("font_color", Color(0.86, 0.78, 0.66, 0.55))
	pass_label.anchor_left = 1.0
	pass_label.anchor_right = 1.0
	pass_label.anchor_top = 0.0
	pass_label.anchor_bottom = 0.0
	pass_label.offset_left = -520.0
	pass_label.offset_right = -44.0
	pass_label.offset_top = 22.0
	pass_label.offset_bottom = 62.0
	root.add_child(pass_label)
	# Light, over everything, for the moment something is born.
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1.0, 0.9, 0.72, 0.0)
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.visible = false
	add_child(flash_rect)

func _anchor_low(node: Control, wide: float, tall: float, lift: float) -> void:
	node.anchor_left = 0.5
	node.anchor_right = 0.5
	node.anchor_top = 1.0
	node.anchor_bottom = 1.0
	node.offset_left = -wide * 0.5
	node.offset_right = wide * 0.5
	node.offset_top = -lift - tall
	node.offset_bottom = -lift

## True while panels or the names are on the screen (and for a breath after, so the
## press that closed them is not read again by anything else).
func showing() -> bool:
	return mode != "" or since < 0.3

# ---------------------------------------------------------------- painted panels

## Each shot is {"art": path, "lines": [..], "drift": Vector2, "from": 1.05, "to": 1.13}.
## Returns when the last line has been read, or the scene was passed over.
func panels(list: Array) -> void:
	if list.is_empty() or mode != "":
		return
	held_stage = Game.staged
	Game.staged = true
	var voice := Game.speech as Speech
	if voice:
		voice.hush()
	shots = list
	shot_i = -1
	mode = "panels"
	if lift and lift.is_valid():
		lift.kill()
	root.visible = true
	root.modulate.a = 0.0
	words.text = ""
	for plate in plates:
		plate.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.7)
	pass_label.text = _pass_text()
	_next_shot()
	await panels_done

func _pass_text() -> String:
	if Game.force_touch or InputDevice.last == "touch":
		return "touch here to pass over"
	return "%s passes over" % InputDevice.pause_word()

func _next_shot() -> void:
	shot_i += 1
	if shot_i >= shots.size():
		_end_panels()
		return
	var shot: Dictionary = shots[shot_i]
	var old := plates[plate_i]
	plate_i = 1 - plate_i
	var plate := plates[plate_i]
	root.move_child(plate, 2)
	var path := str(shot.get("art", ""))
	plate.texture = load(path) if ResourceLoader.exists(path) else null
	plate_from[plate_i] = float(shot.get("from", 1.05))
	plate_to[plate_i] = float(shot.get("to", 1.14))
	var drift := Vector2(0.05, 0.0)
	var given: Variant = shot.get("drift", drift)
	if given is Vector2:
		drift = given
	plate_drift[plate_i] = drift
	plate_age[plate_i] = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(plate, "modulate:a", 1.0, 1.5)
	tw.tween_property(old, "modulate:a", 0.0, 1.5)
	line_i = 0
	shown = 0.0
	lock = 1.0
	idle = 0.0
	if shot.has("sound"):
		AudioBed.play(str(shot["sound"]))

func _end_panels() -> void:
	if mode != "panels":
		return
	mode = "leaving"
	words.text = ""
	var tw := create_tween()
	tw.set_parallel(true)
	for plate in plates:
		tw.tween_property(plate, "modulate:a", 0.0, 0.7)
	tw.tween_property(pool, "modulate:a", 0.0, 0.4)
	tw.tween_property(moth, "modulate:a", 0.0, 0.2)
	tw.chain().tween_callback(_panels_gone)

func _panels_gone() -> void:
	mode = ""
	since = 0.0
	Game.staged = held_stage
	# Whoever was waiting sets the world up now, behind the dark, before it lifts.
	panels_done.emit()
	# An ending goes straight from its last painting to the names, and the dark stays up between.
	if mode != "":
		return
	lift = create_tween()
	lift.tween_interval(0.25)
	lift.tween_property(root, "modulate:a", 0.0, 0.9)
	lift.tween_callback(func() -> void:
		if mode == "":
			root.visible = false
	)

## Passes over whatever is on the screen.
func skip() -> void:
	if mode == "panels":
		_end_panels()
	elif mode == "credits":
		_end_credits()

func _style(raw: String) -> String:
	var color := Color("f0c27a")
	var font := regular
	var text := raw
	if raw.begins_with("*"):
		font = italic
		color = Color("ffb089")
		text = raw.substr(1)
	elif raw.begins_with("#"):
		color = Color("f3e6d4")
		text = raw.substr(1)
	words.add_theme_font_override("font", font)
	words.add_theme_color_override("font_color", color)
	return text

func _advance() -> void:
	if mode != "panels" or lock > 0.0:
		return
	var shot: Dictionary = shots[shot_i]
	var lines: Array = shot.get("lines", [])
	var full := _style(str(lines[line_i])) if line_i < lines.size() else ""
	idle = 0.0
	if shown < full.length():
		shown = full.length()
		lock = 0.1
		return
	line_i += 1
	shown = 0.0
	lock = 0.2
	if line_i >= lines.size():
		_next_shot()
	else:
		AudioBed.play("page")

func _process(delta: float) -> void:
	t += delta
	since += delta
	if mode == "":
		return
	for i in 2:
		var plate := plates[i]
		plate_age[i] += delta
		var u := clampf(plate_age[i] / 16.0, 0.0, 1.0)
		var k := lerpf(plate_from[i], plate_to[i], u)
		plate.pivot_offset = plate.size * (Vector2(0.5, 0.5) + plate_drift[i] * (u * 2.0 - 1.0))
		plate.scale = Vector2(k, k)
	if mode == "credits":
		_roll_on(delta)
		return
	if mode != "panels":
		return
	var box := Handset.content()
	var wide := minf(1320.0, box.size.x - 72.0)
	if Handset.on:
		words.add_theme_font_size_override("font_size", int(Handset.dip(22.0)))
		wide = minf(wide, box.size.x - Handset.dip(24.0))
	_anchor_low(words, wide, 190.0 if not Handset.on else Handset.dip(96.0), 72.0)
	_anchor_low(pool, wide + 120.0, 280.0, 28.0)
	lock = maxf(0.0, lock - delta)
	var shot: Dictionary = shots[shot_i]
	var lines: Array = shot.get("lines", [])
	var full := _style(str(lines[line_i])) if line_i < lines.size() else ""
	if lock <= 0.6:
		shown += delta * 34.0
	words.text = full.substr(0, mini(full.length(), int(shown)))
	var read := shown >= full.length()
	pool.modulate.a = lerpf(pool.modulate.a, 0.88 if full != "" else 0.0, 1.0 - exp(-4.0 * delta))
	moth.modulate.a = lerpf(moth.modulate.a, 1.0 if read else 0.0, 1.0 - exp(-6.0 * delta))
	moth.scale = Vector2(signf(cos(t * 2.3) + 0.001), 0.3 + 0.7 * absf(sin(t * 24.0)))
	moth.position.x += sin(t * 2.3) * 0.2
	if read:
		idle += delta
		if idle > 3.4 + full.length() * 0.05:
			_advance()
	if Input.is_action_just_pressed("pause"):
		skip()
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("strike"):
		_advance()

func _input(event: InputEvent) -> void:
	if mode == "":
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var at: Vector2 = (event as InputEventScreenTouch).position
		get_viewport().set_input_as_handled()
		if mode == "credits":
			if lock <= 0.0:
				_end_credits()
		elif pass_label.get_global_rect().grow(30.0).has_point(at):
			skip()
		else:
			_advance()

# ---------------------------------------------------------------- the names

## Rolls the names of everyone whose work is in the game. Returns when it ends or is passed over.
func credits() -> void:
	if mode != "":
		return
	held_stage = Game.staged
	Game.staged = true
	var voice := Game.speech as Speech
	if voice:
		voice.hush()
	mode = "credits"
	lock = 1.2
	if lift and lift.is_valid():
		lift.kill()
	# If a painting has only just left, the dark is already up and the sky comes in over it.
	var dark := root.visible and root.modulate.a > 0.9
	root.visible = true
	if not dark:
		root.modulate.a = 0.0
	words.text = ""
	pool.modulate.a = 0.0
	moth.modulate.a = 0.0
	pass_label.text = _pass_text()
	var plate := plates[plate_i]
	plate.texture = load(Art.SKY) if ResourceLoader.exists(Art.SKY) else null
	plate.modulate = Color(0.62, 0.58, 0.78, 0.0 if dark else 1.0)
	if dark:
		var sky_in := create_tween()
		sky_in.tween_property(plate, "modulate:a", 1.0, 1.4)
	plates[1 - plate_i].modulate.a = 0.0
	plate_from[plate_i] = 1.0
	plate_to[plate_i] = 1.12
	plate_drift[plate_i] = Vector2(0.0, 0.08)
	plate_age[plate_i] = 0.0
	_build_roll()
	AudioBed.music("wildflowers", true)
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.9)
	await credits_done

func _roll_line(text: String, size: int, color: Color, gap: float = 0.0, slant: bool = false) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_font_override("font", italic if slant else regular)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.09, 0.8))
	label.size = Vector2(1500, 10)
	label.position = Vector2(-750, roll_h + gap)
	roll.add_child(label)
	# Height is only known once the words have been laid out at this width.
	var lines := maxi(1, label.get_line_count())
	var tall := float(lines) * float(size) * 1.32
	label.size.y = tall
	roll_h += gap + tall

func _build_roll() -> void:
	if roll:
		roll.queue_free()
	roll = Control.new()
	roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	roll.anchor_left = 0.5
	roll.anchor_right = 0.5
	root.add_child(roll)
	root.move_child(roll, 4)
	roll_h = 0.0
	var gold := Color("f0c27a")
	var pale := Color("f3e6d4")
	var dim := Color(0.8, 0.72, 0.62)
	_roll_line("Ivo and the Glass Orchard", 92, pale)
	_roll_line("a held breath", 40, gold, 6.0, true)
	_roll_line("Music", 34, gold, 150.0, true)
	var book: Dictionary = AudioBed.credits()
	var music: Array = book.get("music_attribution", [])
	for line in music:
		_roll_line(str(line), 36, pale, 22.0)
	_roll_line("Used under the Creative Commons Attribution 4.0 licence. Each piece was levelled for the game; nothing else in it was changed.", 28, dim, 34.0)
	_roll_line("Sound", 34, gold, 150.0, true)
	_roll_line("Every footstep, wing, bell and breath was cut from recordings their makers gave to the public domain (CC0), and found at OpenGameArt.org.", 30, dim, 22.0)
	var seen := {}
	var recordings: Array = book.get("recordings", [])
	for entry in recordings:
		var rec: Dictionary = entry
		if str(rec.get("licence", "")) != "CC0":
			continue
		var who := str(rec.get("author", ""))
		if not seen.has(who):
			seen[who] = []
		(seen[who] as Array).append(str(rec.get("title", "")))
	var names: Array = seen.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return a.to_lower() < b.to_lower())
	for who: String in names:
		_roll_line(who, 40, pale, 34.0)
		_roll_line(", ".join(PackedStringArray(seen[who] as Array)), 26, dim, 2.0)
	_roll_line("Letters", 34, gold, 150.0, true)
	_roll_line("Cormorant Garamond, by Christian Thalmann", 36, pale, 22.0)
	_roll_line("SIL Open Font Licence", 26, dim, 2.0)
	_roll_line("Engine", 34, gold, 120.0, true)
	_roll_line("Godot Engine", 36, pale, 22.0)
	_roll_line("MIT licence. Juan Linietsky, Ariel Manzur and the Godot contributors.", 26, dim, 2.0)
	_roll_line("Paintings", 34, gold, 120.0, true)
	_roll_line("Painted for this game with an image model, then cut from their grounds, rigged and lit by hand.", 30, dim, 22.0)
	_roll_line("The breath is still held.", 44, gold, 260.0, true)
	roll_y = get_viewport().get_visible_rect().size.y + 40.0
	roll.position.y = roll_y

func _roll_on(delta: float) -> void:
	lock = maxf(0.0, lock - delta)
	var hurry := 5.0 if Input.is_action_pressed("jump") or Input.is_action_pressed("interact") else 1.0
	roll_y -= delta * 62.0 * hurry
	if roll:
		roll.position.y = roll_y
	var view := get_viewport().get_visible_rect().size
	# The last line stops in the middle of the screen and stays a moment.
	if roll_y + roll_h < view.y * 0.5 - 20.0:
		idle += delta
		roll_y += delta * 62.0 * hurry
		if idle > 3.5:
			_end_credits()
	if Input.is_action_just_pressed("pause") and lock <= 0.0:
		_end_credits()

func _end_credits() -> void:
	if mode != "credits":
		return
	mode = "leaving"
	idle = 0.0
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 1.0)
	tw.tween_callback(_credits_gone)

func _credits_gone() -> void:
	mode = ""
	since = 0.0
	root.visible = false
	plates[plate_i].modulate = Color(1, 1, 1, 0)
	if roll:
		roll.queue_free()
		roll = null
	Game.staged = held_stage
	credits_done.emit()

# ---------------------------------------------------------------- staging in the world

func _keeper() -> Ivo:
	return get_tree().get_first_node_in_group("player") as Ivo

func _camera() -> GameCamera:
	var keeper := _keeper()
	if keeper == null:
		return null
	return keeper.get_node_or_null("Camera") as GameCamera

## Holds the world still for a scene. Everything between open() and close() is staged.
func open() -> void:
	Game.staged = true
	var voice := Game.speech as Speech
	if voice:
		voice.hush()
	var keeper := _keeper()
	if keeper:
		keeper.velocity.x = 0.0

func close() -> void:
	Game.staged = false
	look_back()
	var keeper := _keeper()
	if keeper:
		keeper.led = false

## Turns the camera to a place in the world.
func look(point: Vector2, closeness: float = 1.0) -> void:
	var camera := _camera()
	if camera:
		camera.hold(point, closeness)

func look_back() -> void:
	var camera := _camera()
	if camera:
		camera.let_go()

## Speaks some lines and returns when the last has been read.
func say(at: Vector2, lines: PackedStringArray) -> void:
	var voice := Game.speech as Speech
	if voice == null or lines.is_empty():
		return
	voice.play(at, lines)
	await voice.closed

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout

## Walks the keeper to a place and returns when he is there.
func lead(x: float, limit: float = 6.0) -> void:
	var keeper := _keeper()
	if keeper == null:
		return
	keeper.led = true
	keeper.led_x = x
	var left := limit
	while is_instance_valid(keeper) and keeper.led and left > 0.0:
		await get_tree().physics_frame
		left -= 1.0 / 60.0
	if is_instance_valid(keeper):
		keeper.led = false

## A swell of light over the whole screen.
func flash(color: Color, rise: float, fall: float) -> void:
	flash_rect.visible = true
	flash_rect.color = Color(color.r, color.g, color.b, 0.0)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", color.a, rise).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(flash_rect, "color:a", 0.0, fall).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: flash_rect.visible = false)
