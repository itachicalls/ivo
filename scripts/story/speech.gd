class_name Speech
extends Node2D

## The last line has been read, or the words were hushed.
signal closed

var label: Label
var lines: PackedStringArray = PackedStringArray()
var index := 0
var shown := 0.0
var lock := 0.0
var active := false
var hint_left := 0.0
var done := Callable()
var regular: Font
var italic: Font
## Where the line was spoken. The glass may slide, so the words are seated from here each frame.
var anchor := Vector2.ZERO

func _ready() -> void:
	z_index = 80
	regular = load("res://assets/fonts/CormorantGaramond-Regular.ttf")
	italic = load("res://assets/fonts/CormorantGaramond-Italic.ttf")
	# A pool of dusk behind the words, so they read over a lit window or a fruit.
	if ResourceLoader.exists(Art.MIST_POOL):
		var pool: Texture2D = load(Art.MIST_POOL)
		for i in 3:
			var hush_cloud := Sprite2D.new()
			hush_cloud.texture = pool
			hush_cloud.material = Art.unshaded()
			hush_cloud.modulate = Color(0.035, 0.015, 0.07, 0.9)
			hush_cloud.flip_h = i == 1
			hush_cloud.flip_v = i == 2
			hush_cloud.scale = Vector2((1500.0 - i * 160.0) / pool.get_width(), (360.0 - i * 40.0) / pool.get_height())
			hush_cloud.position = Vector2(0, -34)
			add_child(hush_cloud)
	label = Label.new()
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0, 80)
	label.size = Vector2(900, 140)
	label.position = Vector2(-450, -104)
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_shadow_color", Color(0.12, 0.04, 0.08, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("outline_size", 9)
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.09, 0.82))
	label.material = Art.unshaded()
	add_child(label)
	visible = false

func play(at: Vector2, text: PackedStringArray, on_done: Callable = Callable(), hint_seconds: float = 0.0) -> void:
	if text.is_empty():
		return
	anchor = at
	scale = Vector2.ONE
	global_position = at
	lines = text
	index = 0
	shown = 0.0
	lock = 0.22
	done = on_done
	active = true
	hint_left = hint_seconds
	visible = true
	Game.talking = hint_seconds <= 0.0
	_style(lines[0])
	AudioBed.play("whisper" if hint_seconds > 0.0 else "page")

func _style(raw: String) -> String:
	var color := Color("f0c27a")
	var font := regular
	var text := raw
	if raw.begins_with("*"):
		font = italic
		color = Color("ffb089")
		text = raw.substr(1)
	elif raw.begins_with("#"):
		font = regular
		color = Color("f3e6d4")
		text = raw.substr(1)
	label.add_theme_font_override("font", font)
	label.add_theme_color_override("font_color", color)
	return text

func _process(delta: float) -> void:
	if not active:
		return
	if Game.staged:
		# Keep the lettering still while the camera travels between speakers.
		var box := Handset.content()
		var inv := get_viewport().get_canvas_transform().affine_inverse()
		scale = inv.get_scale()
		var wide := minf(1400.0, box.size.x - 100.0)
		label.size = Vector2(wide, 180)
		label.position = Vector2(-wide * 0.5, -90)
		global_position = inv * Vector2(box.get_center().x, box.position.y + 190.0)
	else:
		scale = Vector2.ONE
		global_position = anchor
		Handset.hold_on_screen(self, label, 920.0, 200.0)
	_fit_clouds(label.size.x)
	lock = maxf(0.0, lock - delta)
	var full := _style(lines[index])
	shown += delta * 42.0
	label.text = full
	label.visible_characters = mini(full.length(), int(shown))
	if hint_left > 0.0:
		hint_left -= delta
		if hint_left <= 0.0:
			_close()
		return
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("strike"):
		advance()

func advance() -> void:
	if not active or hint_left > 0.0 or lock > 0.0:
		return
	var full := _style(lines[index])
	if shown < full.length():
		shown = full.length()
		lock = 0.08
	else:
		index += 1
		shown = 0.0
		lock = 0.16
		if index >= lines.size():
			_close()
		else:
			AudioBed.play("page")

func _fit_clouds(wide: float) -> void:
	var i := 0
	for child in get_children():
		var cloud := child as Sprite2D
		if cloud == null or cloud.texture == null:
			continue
		var w := wide * (1.22 - float(i) * 0.08)
		var h := 240.0 - float(i) * 28.0
		cloud.position.y = 0.0 if Game.staged else -34.0
		cloud.scale = Vector2(w / cloud.texture.get_width(), h / maxf(1.0, cloud.texture.get_height()))
		i += 1

func hush(notify: bool = true) -> void:
	var was := active
	active = false
	visible = false
	Game.talking = false
	done = Callable()
	if was and notify:
		closed.emit()

func _close() -> void:
	active = false
	visible = false
	Game.talking = false
	var call := done
	done = Callable()
	if call.is_valid():
		call.call()
	closed.emit()
