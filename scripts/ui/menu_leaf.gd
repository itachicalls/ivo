extends Control

## Shared type, focus and input for both sides of the book. Coordinates are
## always in the safe canvas; the labels themselves own the touch targets.
signal chosen(id: String, direction: int)
signal back
signal focused(id: String)

const ROMAN := preload("res://assets/fonts/CormorantGaramond-Regular.ttf")
const ITALIC := preload("res://assets/fonts/CormorantGaramond-Italic.ttf")
const MOTH := preload("res://assets/paintings/characters/moth_small.png")
const POOL := preload("res://assets/paintings/backgrounds/mist_pool.png")
const GLINT := preload("res://assets/paintings/props/glint.png")
const GOLD := Color("efc183")
const IVORY := Color("fff2ce")
const INK := Color("180f24")
var heading: Label
var bridge: Label
var orchard: Label
var detail: Label
var hint: Label
var rows: Array[Label] = []
var ids: Array[String] = []
var notes: Array[Label] = []
var passage: Label
var index := 0
var cover := false
var page := ""
var step := 0.0
var mid := 0.0
var wide := 0.0
var focus_y := 0.0
var clock := 0.0
var stick := 0
var entry: Tween
var device := ""
var focus_width := 0.0
var trim := NinePatchRect.new()

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	trim.mouse_filter = MOUSE_FILTER_IGNORE
	trim.texture = load(Art.MENU_FRAME)
	trim.patch_margin_left = 123
	trim.patch_margin_right = 131
	trim.patch_margin_top = 141
	trim.patch_margin_bottom = 163
	trim.draw_center = false
	trim.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	trim.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	trim.modulate.a = 0.54
	add_child(trim)
	heading = _label(ITALIC, IVORY)
	bridge = _label(ITALIC, GOLD)
	orchard = _label(ROMAN, IVORY)
	detail = _label(ITALIC, GOLD)
	hint = _label(ROMAN, Color("d8c3ae"))
	passage = _label(ITALIC, IVORY)
	get_viewport().size_changed.connect(_layout)

func _label(font: Font, color: Color) -> Label:
	var line := Label.new()
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_theme_font_override("font", font)
	line.add_theme_color_override("font_color", color)
	line.add_theme_color_override("font_shadow_color", Color("100817dd"))
	line.add_theme_constant_override("shadow_outline_size", 5)
	line.add_theme_constant_override("shadow_offset_y", 3)
	add_child(line)
	return line

func show_page(key: String, title: String, items: Array, copy: Array = [], selected := 0) -> void:
	var turning := page != key
	page = key
	cover = key == "root"
	trim.visible = not cover
	heading.text = "Ivo" if cover else title
	bridge.text = "and the"
	orchard.text = "Glass Orchard"
	bridge.visible = cover
	orchard.visible = cover
	detail.text = ""
	passage.text = ""
	for line in rows + notes:
		line.hide()
		line.queue_free()
	rows.clear()
	notes.clear()
	ids.clear()
	for item in items:
		var row := _label(ROMAN, IVORY)
		row.text = item[1]
		rows.append(row)
		ids.append(item[0])
	if cover:
		# The previous page's labels may still be queued for this frame.
		var previous := get_node_or_null("Wake")
		if previous:
			previous.name = "Retired"
		rows[0].name = "Wake"
	for pair in copy:
		var note := _label(ROMAN, IVORY)
		note.text = pair[0]
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		notes.append(note)
		var value := _label(ITALIC, GOLD)
		value.text = pair[1]
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		notes.append(value)
	index = clampi(selected, 0, rows.size() - 1)
	_layout()
	if turning:
		if entry and entry.is_valid():
			entry.kill()
		modulate.a = 0.55
		entry = create_tween()
		entry.tween_property(self, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE)

func _place(line: Label, center: Vector2, bounds: Vector2, px: float) -> void:
	var face := line.get_theme_font("font")
	var font_size := maxi(1, roundi(px))
	var width := face.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if width > bounds.x:
		font_size = maxi(1, floori(font_size * bounds.x / width))
	line.add_theme_font_size_override("font_size", font_size)
	line.size = bounds
	line.position = center - line.size * 0.5

func _layout() -> void:
	if rows.is_empty():
		return
	var box := Handset.content()
	var h := box.size.y
	var w := box.size.x
	var tall := h > w
	var unit := minf(w / 1320.0, h / 1080.0)
	var top := box.position.y
	trim.scale = Vector2.ONE * 0.135 * unit
	trim.position = box.position
	trim.size = box.size / trim.scale
	mid = box.position.x + w * (0.307 if cover and not tall else 0.5)
	wide = minf(w * (0.52 if cover and not tall else 0.91), 1050.0 * unit)
	var row_font := (48.0 if Handset.on else 45.0) * unit
	var first := 0.0
	if cover:
		var cap := minf(h * 0.395, wide * 0.46)
		var origin := top + (h * 0.065 if not tall else h * 0.31)
		_place(heading, Vector2(mid, origin + cap * 0.25), Vector2(wide, cap * 0.5), cap * 0.508)
		_place(bridge, Vector2(mid, origin + cap * 0.544), Vector2(wide, cap * 0.16), cap * 0.114)
		_place(orchard, Vector2(mid, origin + cap * 0.795), Vector2(wide, cap * 0.37), cap * 0.304)
		var start := origin + cap + h * 0.034
		step = minf((91 if Handset.on else 81) * unit, (top + h * 0.878 - start) / rows.size())
		first = start + step * 0.5
	else:
		var header_y := top + h * (0.117 if notes.is_empty() else 0.096)
		_place(heading, Vector2(mid, header_y), Vector2(wide, h * 0.132), unit * 94.0)
		if not notes.is_empty():
			var lines := notes.size() / 2
			var height := minf(77.0 * unit, h * 0.529 / lines)
			var y := top + h * 0.439 - height * (lines - 1) * 0.5
			for i in lines:
				var center := Vector2(mid, y + i * height)
				var bounds := Vector2(wide * 0.48, height)
				var offset := Vector2(wide * 0.26, 0)
				_place(notes[2 * i], center - offset, bounds, height * 0.64)
				_place(notes[2 * i + 1], center + offset, bounds, height * 0.64)
			step = unit * 84.0
			first = top + h * 0.796 - step * (rows.size() - 1) * 0.5
		elif page in ["pages", "confirm"]:
			step = 94.0 * unit
			first = top + h * 0.674
			_place(passage, Vector2(mid, top + h * 0.41), Vector2(wide, h * 0.34), 49 * unit)
		else:
			step = minf((98 if Handset.on else 94) * unit, h * 0.62 / rows.size())
			first = top + h * 0.513 - step * (rows.size() - 1) * 0.5
	var row_w := minf(wide, (870.0 if page in ["options", "cloak"] else 650.0) * unit)
	for i in rows.size():
		_place(rows[i], Vector2(mid, first + i * step), Vector2(row_w, step), minf(row_font, step * 0.68))
	focus_y = first + step * index
	_select(index, false)

func verse(lines: Array) -> void:
	passage.text = "\n".join(lines)
	_layout()

func annotate(text: String) -> void:
	detail.text = text
	var box := Handset.content()
	var unit := minf(box.size.x / 1320, box.size.y / 1080)
	_place(detail, Vector2(mid, box.position.y + box.size.y * 0.902), Vector2(wide, 52 * unit), unit * 33)

func _select(at: int, sound := true) -> void:
	index = posmod(at, rows.size())
	if sound:
		AudioBed.play("ui_move")
	for i in rows.size():
		rows[i].add_theme_color_override("font_color", IVORY if i == index else Color("ddc6b5"))
		rows[i].add_theme_font_override("font", ITALIC if i == index else ROMAN)
	var selected := rows[index]
	focus_width = ITALIC.get_string_size(selected.text, HORIZONTAL_ALIGNMENT_LEFT, -1, selected.get_theme_font_size("font_size")).x
	_update_hint()
	focused.emit(ids[index])

func _update_hint() -> void:
	device = InputDevice.last
	var adjust := ids[index] in Game.levels or ids[index] == "leaf"
	if device == "touch" or (Handset.on and device != "pad"):
		hint.text = "Tap either side to adjust" if adjust else ""
	elif device == "pad":
		hint.text = "D-pad to adjust     ·     B  Back" if adjust else "D-pad to choose     ·     A  Select" + ("" if cover else "     ·     B  Back")
	else:
		hint.text = "Left / Right to adjust     ·     Esc  Back" if adjust else "Up / Down to choose     ·     E  Select" + ("" if cover else "     ·     Esc  Back")
	var box := Handset.content()
	var unit := minf(box.size.x / 1320, box.size.y / 1080)
	_place(hint, Vector2(mid, box.position.y + box.size.y * 0.956), Vector2(wide, 46 * unit), 29 * unit)

func _process(delta: float) -> void:
	if rows.is_empty() or not is_visible_in_tree():
		return
	if device != InputDevice.last:
		_update_hint()
	clock += delta
	focus_y = lerpf(focus_y, rows[index].get_rect().get_center().y, 1.0 - exp(-20.0 * delta))
	queue_redraw()

func _rule(y: float, span: float, gap: float) -> void:
	for side in [-1.0, 1.0]:
		var end := Vector2(mid + gap * side, y)
		draw_line(end, Vector2(mid + span * side, y), Color(GOLD, 0.49), 1.45, true)
		draw_circle(end, 2.7, GOLD)

func _draw() -> void:
	if rows.is_empty():
		return
	if not cover:
		var screen := get_viewport_rect()
		draw_rect(screen, Color(INK, 0.91))
		draw_texture_rect(POOL, screen.grow(screen.size.x * 0.2), false, Color(0.06, 0.02, 0.09, 0.87))
		_rule(heading.get_rect().end.y + step * 0.08, wide * 0.43, step * 0.11)
		if page == "options":
			var gem := Vector2(0.15, 0.18) * step
			for i in 3:
				var value := int(Game.levels[ids[i]])
				if ids[i] == "Music" and not Game.music_enabled:
					value = 0
				for j in 10:
					var pos := Vector2(mid + (j - 4.5) * step * 0.27, rows[i].get_rect().end.y - step * 0.11)
					draw_texture_rect(GLINT, Rect2(pos - gem * 0.5, gem), false, Color.WHITE if j * 10 < value else Color(1, 1, 1, 0.17))
	else:
		_rule(bridge.get_rect().get_center().y, wide * 0.25, bridge.size.y * 1.2)
	var center := Vector2(mid, focus_y)
	var pool := Vector2(maxf(step * 5, focus_width + step * 2.7), step * 1.48)
	draw_texture_rect(POOL, Rect2(center - pool * 0.5, pool), false, Color(0.85, 0.38, 0.14, 0.27))
	var wing := Vector2(0.51, 0.38 + sin(clock * 9.0) * 0.052) * step
	var at := center + Vector2(-focus_width * 0.5 - 0.58 * step, sin(clock * 3.4) * 3.0)
	draw_texture_rect(MOTH, Rect2(at - wing * 0.5, wing), false, Color(1.6, 1.25, 0.94))

func _row_at(at: Vector2) -> int:
	for i in rows.size():
		if rows[i].get_rect().has_point(at):
			return i
	return -1

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or rows.is_empty() or (Game.director and Game.director.showing()):
		return
	if event is InputEventMouseMotion:
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			var over := _row_at(event.position)
			if over >= 0 and over != index:
				_select(over, false)
		return
	var action := ""
	if event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			return
		var bit: int = 1 << event.axis
		if absf(event.axis_value) < 0.32:
			stick &= ~bit
		if (stick & bit) != 0 or absf(event.axis_value) < 0.68:
			return
		stick |= bit
		if event.axis == JOY_AXIS_LEFT_X:
			action = "left" if event.axis_value < 0 else "right"
		else:
			action = "up" if event.axis_value < 0 else "down"
	elif event is InputEventJoypadButton and event.pressed:
		action = {JOY_BUTTON_DPAD_UP:"up", JOY_BUTTON_DPAD_DOWN:"down", JOY_BUTTON_A:"ok", JOY_BUTTON_B:"back",
			JOY_BUTTON_DPAD_LEFT:"left", JOY_BUTTON_DPAD_RIGHT:"right"}.get(event.button_index, "")
	elif event is InputEventKey and event.pressed and not event.echo:
		if page == "pause" and event.keycode >= KEY_1 and event.keycode <= KEY_6:
			var shortcut: String = ["help", "shake", "mute", "touch", "names", "cloak"][event.keycode - KEY_1]
			get_viewport().set_input_as_handled()
			chosen.emit(shortcut, 0)
			return
		match event.keycode:
			KEY_UP, KEY_W: action = "up"
			KEY_DOWN, KEY_S: action = "down"
			KEY_LEFT, KEY_A: action = "left"
			KEY_RIGHT, KEY_D: action = "right"
			KEY_E, KEY_ENTER, KEY_SPACE, KEY_Z: action = "ok"
			KEY_ESCAPE:
				# The HUD polls the pause action while the book is open.
				if get_tree().paused:
					return
				action = "back"
	elif (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
			return
		if not InputDevice.accept_pointer(event):
			return
		var at := _row_at(event.position)
		if at < 0:
			return
		_select(at, false)
		action = "ok"
		if ids[index] in Game.levels or ids[index] == "leaf":
			action = "left" if event.position.x < mid else "right"
	if action == "":
		return
	get_viewport().set_input_as_handled()
	match action:
		"up": _select(index - 1)
		"down": _select(index + 1)
		"back": back.emit()
		"left", "right":
			if ids[index] in Game.levels or ids[index] == "leaf":
				chosen.emit(ids[index], -1 if action == "left" else 1)
		"ok": chosen.emit(ids[index], 0)
