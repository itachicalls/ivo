class_name Director
extends CanvasLayer
## Plays the game's scenes: painted panels with a narrator, the names at the end, and
## the small stagings in the world (where the camera looks, who walks where, who waits).

signal panels_done
signal credits_done

const FONT := "res://assets/fonts/CormorantGaramond-Regular.ttf"
const ITALIC := "res://assets/fonts/CormorantGaramond-Italic.ttf"
const BAR := 86.0
const DOOR_LIGHT := {
	"orchard": "bf86bc", "aviary": "78c7c6", "ink": "929ddf", "ribs": "cb8385",
	"salt": "e9a365", "nursery": "edd5ac", "canopy": "ffebae",
}

var root: Control
var black: ColorRect
var plates: Array[TextureRect] = []
var plate_age := 0.0
var line_age := 0.0
var dissolve: Tween
var sounded := false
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
var aperture: ColorRect
var iris: ShaderMaterial
var shade := 0.0
var returning := false
var cue_pending := false
var closing_book := false

func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	regular = load(FONT)
	italic = load(ITALIC)
	aperture = ColorRect.new()
	aperture.set_anchors_preset(Control.PRESET_FULL_RECT)
	aperture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	iris = ShaderMaterial.new()
	iris.shader = preload("res://shaders/aperture.gdshader")
	aperture.material = iris
	aperture.hide()
	add_child(aperture)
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
		plate.stretch_mode = TextureRect.STRETCH_SCALE
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/story_plate.gdshader")
		plate.material = paint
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

func _door_light() -> void:
	var region: String = Pages.REGION.get(Game.room, "")
	iris.set_shader_parameter("rim", Color(DOOR_LIGHT.get(region, "eda571")))

func shut_door() -> void:
	mode = "crossing"
	open()
	_door_light()
	aperture.show()
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tw.tween_method(_iris, 0.0, 1.0, 0.27)
	await tw.finished

func open_door() -> void:
	Game.staged = true
	# Give the camera and attachments a physics tick behind the ink.
	await get_tree().physics_frame
	await get_tree().process_frame
	_door_light()
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tw.tween_method(_iris, 1.0, 0.0, 0.39)
	await tw.finished
	mode = ""
	close()

func _iris(amount: float) -> void:
	var keeper := _keeper()
	if keeper:
		var screen := get_viewport().get_canvas_transform() * keeper.lantern_point()
		iris.set_shader_parameter("wick", (screen / get_viewport().get_visible_rect().size).clamp(Vector2.ZERO, Vector2.ONE))
	iris.set_shader_parameter("closed", amount)

func reveal(list: Array) -> void:
	if mode != "" or list.is_empty():
		return
	open()
	mode = "reveal"
	shots = list
	shot_i = -1
	returning = false
	_reveal_mark()

func _reveal_mark() -> void:
	shot_i += 1
	if shot_i == shots.size():
		# Stay protected until the whole arena is visible again.
		look_back()
		gesture(0.0)
		returning = true
		lock = 0.8
		return
	var mark: Dictionary = shots[shot_i]
	look(mark.point, mark.lens, mark.move)
	gesture(mark.offer)
	lock = mark.move + mark.rest
	cue_pending = mark.sound != ""

func performance(mark_index: int) -> float:
	if mode != "reveal" or returning or shot_i != mark_index:
		return 0.0
	var mark: Dictionary = shots[shot_i]
	return sin(PI * smoothstep(0.0, mark.move + mark.rest, mark.move + mark.rest - lock))

func _reveal_tick(delta: float) -> void:
	if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump"):
		skip()
		return
	lock -= delta
	if cue_pending and not returning:
		var mark: Dictionary = shots[shot_i]
		if lock <= mark.rest + 0.23:
			AudioBed.play(mark.sound, -4.0, 0.88)
			cue_pending = false
	if lock <= 0.0:
		if returning:
			skip()
		else:
			_reveal_mark()

# ---------------------------------------------------------------- painted panels

## start/focus are normalized points on the master, from/to are lens multipliers.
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
	pass_label.modulate.a = 1.0
	moth.position.x = root.size.x * 0.5 - 22.0
	pass_label.offset_right = -maxf(44.0, Handset.right)
	pass_label.offset_top = maxf(22.0, Handset.top)
	pass_label.offset_bottom = pass_label.offset_top + 48.0
	pass_label.add_theme_font_size_override("font_size", int(Handset.dip(15.0)) if Handset.on else 26)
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
	plate.modulate = Color(1, 1, 1, 0)
	if dissolve and dissolve.is_valid():
		dissolve.kill()
	# The incoming layer alone dissolves. Fading both darkens the midpoint.
	dissolve = create_tween().set_trans(Tween.TRANS_SINE)
	dissolve.tween_property(plate, "modulate:a", 1.0, float(shot.get("cut", 0.85)))
	dissolve.tween_property(old, "modulate:a", 0.0, 0.0)
	plate_age = 0.0
	line_age = 0.0
	sounded = false
	line_i = 0
	shown = 0.0
	lock = maxf(1.0, float(shot.get("cut", 0.85)))
	idle = 0.0
	words.text = ""
	_frame_plate(shot)

func _frame_plate(shot: Dictionary) -> void:
	var paint := plates[plate_i].material as ShaderMaterial
	var start: Vector2 = shot.get("start", Vector2(0.5, 0.5))
	var finish: Vector2 = shot.get("focus", start)
	var u := smoothstep(0.0, float(shot.get("move", 6.8)), plate_age)
	var lens := lerpf(shot.get("from", 1.02), shot.get("to", 1.12), u)
	var target := start.lerp(finish, u)
	var light := float(shot.get("light", 0.0)) * smoothstep(0.35, 1.9, plate_age)
	var art: String = shot.art
	var morning := 0.0
	if art == Art.PANEL_CRACK:
		light += 0.45 * (1.0 - smoothstep(0.0, 0.58, absf(plate_age - 0.72)))
	elif art == Art.PANEL_HANDS and line_i >= 2:
		var close_up := smoothstep(0.0, 1.9, line_age)
		target = target.lerp(Vector2(0.48, 0.56), close_up)
		lens = lerpf(lens, 2.18, close_up)
	elif art == Art.PANEL_DAWN and line_i > 0:
		morning = smoothstep(0.0, 3.8, line_age)
	paint.set_shader_parameter("focus", target)
	paint.set_shader_parameter("lens", lens)
	paint.set_shader_parameter("source", shot.get("source", finish))
	paint.set_shader_parameter("light", light)
	paint.set_shader_parameter("morning", morning)
	if not sounded and shot.has("sound") and plate_age >= float(shot.get("cue", 0.68)):
		AudioBed.play(shot.sound, -3.0)
		sounded = true
	AudioBed.stillness = float(shot.get("quiet", 0.0))
	if line_i == int(shot.get("silence_on", -1)):
		AudioBed.stillness = 1.0

func _end_panels() -> void:
	if mode != "panels":
		return
	mode = "leaving"
	if dissolve and dissolve.is_valid():
		dissolve.kill()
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
	AudioBed.stillness = 0.0
	for plate in plates:
		plate.texture = null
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
	if mode == "reveal":
		if not returning:
			var camera := _camera()
			if camera:
				camera.let_go(0.2)
		mode = ""
		since = 0.0
		close()
	elif mode == "panels":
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
	line_age = 0.0
	shown = 0.0
	lock = 0.2
	if line_i >= lines.size():
		_next_shot()
	elif line_i != int(shot.get("silence_on", -1)) and float(shot.get("quiet", 0.0)) < 0.9:
		AudioBed.play("page")

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	t += delta
	since += delta
	var edge := 0.55 if Game.staged and mode in ["", "reveal"] else 0.0
	if shade != edge:
		shade = move_toward(shade, edge, delta * 0.88)
		iris.set_shader_parameter("shade", shade)
	aperture.visible = shade > 0.0 or mode == "crossing"
	if mode == "reveal":
		_reveal_tick(delta)
		return
	if mode == "crossing":
		return
	if mode == "":
		return
	if mode == "credits":
		plate_age += delta
		plates[plate_i].material.set_shader_parameter("lens", 1.0 + smoothstep(0.0, 50.0, plate_age) * 0.12)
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
	plate_age += delta
	line_age += delta
	_frame_plate(shot)
	var lines: Array = shot.get("lines", [])
	var full := _style(str(lines[line_i])) if line_i < lines.size() else ""
	var pause := float(shot.get("prelude", 0.65)) if line_i == 0 else 0.22
	if line_i == int(shot.get("silence_on", -1)):
		pause = 1.15
	if line_age >= pause:
		shown += delta * 34.0
	words.text = full
	words.visible_characters = mini(full.length(), int(shown))
	var read := shown >= full.length()
	pool.modulate.a = lerpf(pool.modulate.a, 0.88 if shown > 0.0 else 0.0, 1.0 - exp(-4.0 * delta))
	moth.modulate.a = lerpf(moth.modulate.a, 1.0 if read else 0.0, 1.0 - exp(-6.0 * delta))
	moth.scale = Vector2(signf(cos(t * 2.3) + 0.001), 0.3 + 0.7 * absf(sin(t * 24.0)))
	moth.position.x = root.size.x * 0.5 - 22.0 + sin(t * 2.3) * 5.0
	if read:
		idle += delta
		if idle > float(shot.get("hold", 2.8)) + full.length() * 0.047:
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
		if mode == "reveal":
			skip()
		elif mode == "credits":
			if lock <= 0.0:
				_end_credits()
		elif pass_label.get_global_rect().grow(30.0).has_point(at):
			skip()
		else:
			_advance()

# ---------------------------------------------------------------- the names

## Rolls the names of everyone whose work is in the game. Returns when it ends or is passed over.
func credits(to_title: bool = false) -> void:
	if mode != "":
		return
	closing_book = to_title
	held_stage = Game.staged
	Game.staged = true
	var voice := Game.speech as Speech
	if voice:
		voice.hush()
	mode = "credits"
	pass_label.modulate.a = 1.0
	lock = 1.2
	idle = 0.0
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
	plate_age = 0.0
	_frame_plate({"art": Art.SKY})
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
	var width := minf(1500.0, Handset.content().size.x - 96.0)
	label.size = Vector2(width, 10)
	label.position = Vector2(-width * 0.5, roll_h + gap)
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
	if closing_book:
		# Never dissolve back to the playable summit after the last image.
		tw.tween_property(plates[plate_i], "modulate:a", 0.0, 0.84)
		tw.parallel().tween_property(roll, "modulate:a", 0.0, 0.55)
		tw.parallel().tween_property(pass_label, "modulate:a", 0.0, 0.35)
	else:
		tw.tween_property(root, "modulate:a", 0.0, 1.0)
	tw.tween_callback(_credits_gone)

func _credits_gone() -> void:
	mode = ""
	since = 0.0
	root.visible = closing_book
	plates[plate_i].modulate = Color(1, 1, 1, 0)
	plates[plate_i].texture = null
	if roll:
		roll.queue_free()
		roll = null
	Game.staged = held_stage
	credits_done.emit()
	if closing_book:
		closing_book = false
		lift = create_tween()
		lift.tween_property(root, "modulate:a", 0.0, 0.56)
		lift.tween_callback(root.hide)
		lift.tween_property(pass_label, "modulate:a", 1.0, 0.0)

# ---------------------------------------------------------------- staging in the world

func _keeper() -> Ivo:
	return get_tree().get_first_node_in_group("player") as Ivo

func _camera() -> GameCamera:
	var keeper := _keeper()
	if keeper == null:
		return null
	return keeper.get_node_or_null("Camera") as GameCamera

## Holds the world still for a scene. Everything between open() and close() is staged.
func open(hold_footing: bool = false) -> void:
	Game.staged = true
	var voice := Game.speech as Speech
	if voice:
		voice.hush()
	var keeper := _keeper()
	if keeper:
		keeper.hold_footing = hold_footing
		if not hold_footing:
			keeper.velocity.x = 0.0

func close() -> void:
	Game.staged = false
	look_back()
	var keeper := _keeper()
	if keeper:
		keeper.led = false
		keeper.hold_footing = false
		keeper.offer = 0.0

func gesture(amount: float) -> void:
	var keeper := _keeper()
	if keeper:
		keeper.offer = clampf(amount, -1.0, 1.0)

## Turns the camera to a place in the world.
func look(point: Vector2, closeness: float = 1.0, seconds: float = 1.05) -> void:
	var camera := _camera()
	if camera:
		camera.hold(point, closeness, seconds)

func look_back() -> void:
	var camera := _camera()
	if camera:
		camera.let_go()

## The room awaits the signal directly. Leaving for the title frees the
## waiting room without advancing a line or leaving a waiter on the Director.
func say(at: Vector2, lines: PackedStringArray) -> Variant:
	var voice := Game.speech as Speech
	if voice == null or lines.is_empty():
		return null
	voice.play(at, lines)
	return voice.closed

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
		if not get_tree().paused:
			left -= get_physics_process_delta_time()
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
