extends CanvasLayer

## The front of the game: a list you can move through, and the options behind it.

signal start_game(fresh: bool)
signal show_names

var page := "root"
var index := 0
var closed := false
var rows: Array[Label] = []
var ids: Array[String] = []
var notes: Array[Label] = []
var note_lines: PackedStringArray = PackedStringArray()
var font: Font
var display: Font
var whisper: Font
var root: Control
var heading: Label
var sub: Label
var body: Label
var hint: Label
var glass: TextureRect
var frame: NinePatchRect
var mark: TextureRect
var hot_size := 40
var dim_size := 32
## Texture pixels. Margins keep the carved corners from stretching. Rails are the wood itself.
const FRAME_MARGIN := Vector4(123, 141, 131, 163)
const FRAME_RAIL := Vector4(92, 101, 94, 123)

func _ready() -> void:
	layer = 30
	if ResourceLoader.exists("res://assets/fonts/CormorantGaramond-Regular.ttf"):
		font = load("res://assets/fonts/CormorantGaramond-Regular.ttf")
	if ResourceLoader.exists("res://assets/fonts/CormorantGaramond-Italic.ttf"):
		var italic: Font = load("res://assets/fonts/CormorantGaramond-Italic.ttf")
		var title_face := FontVariation.new()
		title_face.base_font = italic
		title_face.spacing_glyph = 1
		title_face.spacing_space = 3
		title_face.variation_embolden = 0.15
		display = title_face
		var hush := FontVariation.new()
		hush.base_font = italic
		hush.spacing_glyph = 5
		hush.spacing_space = 2
		whisper = hush
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for path: String in [Art.SKY, Art.CONSERVATORY]:
		if not ResourceLoader.exists(path):
			continue
		var plate := TextureRect.new()
		plate.set_anchors_preset(Control.PRESET_FULL_RECT)
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.texture = load(path)
		root.add_child(plate)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.02, 0.08, 0.36)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	if ResourceLoader.exists(Art.MENU_GLASS):
		glass = TextureRect.new()
		glass.texture = load(Art.MENU_GLASS)
		glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glass.stretch_mode = TextureRect.STRETCH_SCALE
		glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glass.modulate = Color(0.9, 0.86, 0.95)
		glass.z_index = 1
		root.add_child(glass)
	if ResourceLoader.exists(Art.MENU_FRAME):
		frame = NinePatchRect.new()
		frame.texture = load(Art.MENU_FRAME)
		frame.patch_margin_left = int(FRAME_MARGIN.x)
		frame.patch_margin_top = int(FRAME_MARGIN.y)
		frame.patch_margin_right = int(FRAME_MARGIN.z)
		frame.patch_margin_bottom = int(FRAME_MARGIN.w)
		frame.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
		frame.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.z_index = 2
		root.add_child(frame)
	heading = _line("", 72, Color("f3e6d4"))
	sub = _line("", 30, Color(0.9, 0.82, 0.7, 0.85))
	body = _line("", 26, Color(0.9, 0.82, 0.72, 0.92))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint = _line("", 22, Color(0.8, 0.72, 0.6, 0.75))
	if ResourceLoader.exists(Art.MOTH_SMALL):
		mark = TextureRect.new()
		mark.texture = load(Art.MOTH_SMALL)
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.custom_minimum_size = Vector2(36, 28)
		mark.size = Vector2(36, 28)
		mark.modulate = Color(1.35, 1.15, 0.85)
		root.add_child(mark)
	_fill()
	if not get_viewport().size_changed.is_connected(_layout):
		get_viewport().size_changed.connect(_layout)

func _line(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.07, 0.02, 0.1, 0.88))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("shadow_outline_size", 5)
	label.z_index = 5
	if font:
		label.add_theme_font_override("font", font)
	root.add_child(label)
	return label

func _fill() -> void:
	for row in rows:
		row.queue_free()
	rows.clear()
	ids.clear()
	for note in notes:
		note.queue_free()
	notes.clear()
	note_lines = PackedStringArray()
	body.text = ""
	var items: Array = []
	match page:
		"options":
			heading.text = "Options"
			sub.text = ""
			items.append(["shake", "Screen tremble    %s" % _on(Game.shake_enabled)])
			items.append(["music", "Music    %s" % _on(Game.music_enabled)])
			items.append(["touch", "Touch controls    %s" % _on(InputDevice.runes_on())])
			items.append(["back", "Back"])
		"help":
			heading.text = "How to play"
			sub.text = ""
			note_lines = _help_lines()
			items.append(["back", "Back"])
		"confirm":
			heading.text = "Begin again"
			sub.text = ""
			note_lines = PackedStringArray([
				"The fruit closes. What you have walked is set down,",
				"and the story starts at the first morning.",
			])
			items.append(["begin", "Begin again"])
			items.append(["back", "Back"])
		_:
			heading.text = "Ivo and the Glass Orchard"
			sub.text = "a held breath"
			# The endings this machine has seen, named only once they have been reached.
			if not SaveGame.endings.is_empty():
				var reached := PackedStringArray()
				for which: String in ["spoken", "tended", "shared"]:
					reached.append(which.capitalize() if which in SaveGame.endings else "·  ·  ·")
				note_lines = PackedStringArray(["", "Endings reached, %d of 3:    %s" % [SaveGame.endings.size(), "     ".join(reached)]])
			if SaveGame.has_save():
				items.append(["continue", "Continue"])
			items.append(["begin", "Begin" if not SaveGame.has_save() else "Begin again"])
			items.append(["options", "Options"])
			items.append(["help", "How to play"])
			items.append(["names", "The names"])
	for line in note_lines:
		var note := _line("", 24, Color("f6edd8"))
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		notes.append(note)
		note.text = line
	for item in items:
		var label := _line("", 34, Color("f0c27a"))
		rows.append(label)
		ids.append(str(item[0]))
		label.text = str(item[1])
	if rows.is_empty():
		return
	rows[0].name = "Wake"
	index = clampi(index, 0, rows.size() - 1)
	_layout()

func _on(value: bool) -> String:
	return "on" if value else "off"

func _help_lines() -> PackedStringArray:
	return PackedStringArray([
		"Move with A and D, or the stick.",
		"Leap with %s. Hold it and the jump carries farther." % InputDevice.jump_word(),
		"Hold %s to pour the lantern. Light quiets the small fears, and a quiet fear will turn on the others." % InputDevice.lantern_word(),
		"Strike with %s. Three blows. In the air, strike downward to bounce." % InputDevice.strike_word(),
		"Hold %s. The cloak catches a blow from the front." % InputDevice.guard_word(),
		"%s throws a shard of light. It bends toward a creature in front of you." % InputDevice.throw_word(),
		"%s listens, when a moth is waiting." % InputDevice.listen_word(),
		"Leap into a vine. Leap again to let go.",
		"%s pauses." % InputDevice.pause_word(),
	])

func _process(_delta: float) -> void:
	if closed:
		return
	if mark:
		mark.modulate.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.004))
	if page == "root" and heading:
		var breath := 0.5 + 0.22 * sin(Time.get_ticks_msec() * 0.00115)
		heading.add_theme_color_override("font_shadow_color", Color(0.46, 0.12, 0.30, breath))
		sub.modulate.a = 0.78 + 0.18 * sin(Time.get_ticks_msec() * 0.00085 + 1.1)
	_paint()

func _layout() -> void:
	var box := Handset.content()
	var view := box.size
	var mid_x := box.position.x + view.x * 0.5
	var narrow := view.x < 1100.0 or view.y < 600.0
	var hand := Handset.on
	var portrait := view.y > view.x * 1.05
	var title_lines := 1.0
	# The top rail of the painting, brought down to a border that still reads as wood.
	var scale := clampf(view.y * 0.062, 36.0, 54.0) / FRAME_RAIL.y
	var pad := 22.0 if narrow else 30.0
	var head_h := 72.0 if narrow else 100.0
	var head_font := 50 if narrow else 66
	if page != "root":
		head_h = 46.0 if narrow else 54.0
		head_font = 34 if narrow else 42
	var sub_h := 28.0 if narrow else 32.0
	var sub_font := 22 if narrow else 26
	var step := 38.0 if narrow else 48.0
	dim_size = 28 if narrow else 32
	hot_size = 34 if narrow else 40
	var note_h := 28.0 if narrow else 32.0
	var note_font := 18 if narrow else 22
	if hand:
		# The title sits on top of the list. A centered wrap was painting it through the rows.
		heading.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		heading.autowrap_mode = TextServer.AUTOWRAP_OFF
		heading.clip_text = true
		if page == "root":
			title_lines = 2.0 if portrait else 1.0
			heading.text = "Ivo and the Glass\nOrchard" if portrait else "Ivo and the Glass Orchard"
		var title_px := 26.0 if page != "root" else (32.0 if portrait else 28.0)
		head_font = int(Handset.dip(title_px))
		var longest := 17.0 if title_lines > 1.0 else (24.0 if page == "root" else 18.0)
		var room := view.x * 0.8
		if float(head_font) * longest * 0.46 > room:
			head_font = maxi(int(Handset.dip(18.0)), int(room / (longest * 0.46)))
		head_h = float(head_font) * title_lines * 1.35
		sub_font = int(Handset.dip(15.0))
		sub_h = float(sub_font) * 1.35
		step = Handset.dip(46.0 if portrait else 40.0)
		dim_size = int(Handset.dip(17.0))
		hot_size = int(Handset.dip(20.0))
		note_font = int(Handset.dip(15.0))
		note_h = float(note_font) * 1.4
		pad = Handset.dip(16.0)
		scale *= clampf(Handset.glass_scale() * 0.42, 1.15, 2.2)
	else:
		heading.autowrap_mode = TextServer.AUTOWRAP_OFF
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		heading.clip_text = false
	var notes_h := note_h * notes.size()
	var gap_after_sub := 8.0 if sub.text != "" else 0.0
	var gap_before_rows := (Handset.dip(18.0) if page == "root" else Handset.dip(12.0)) if hand else (8.0 if notes_h > 0.0 else 14.0)
	var content_h := head_h + gap_after_sub + (sub_h if sub.text != "" else 0.0) + gap_before_rows + notes_h + step * rows.size()
	var inner_cap := view.x * (0.94 if portrait else 0.92) if hand else 960.0
	var inner_w := minf(view.x * (0.94 if hand else 0.72), inner_cap)
	var inner_h := content_h + pad * 2.0
	var rail_l := FRAME_RAIL.x * scale
	var rail_t := FRAME_RAIL.y * scale
	var rail_r := FRAME_RAIL.z * scale
	var rail_b := FRAME_RAIL.w * scale
	var outer_w := inner_w + rail_l + rail_r
	var outer_h := inner_h + rail_t + rail_b
	var fit := minf(1.0, minf((view.x - 16.0) / outer_w, (view.y - 18.0) / outer_h))
	if fit < 0.999:
		scale *= fit
		pad *= fit
		head_h *= fit
		sub_h *= fit
		step *= fit
		note_h *= fit
		notes_h = note_h * notes.size()
		inner_w *= fit
		head_font = maxi(22, int(head_font * fit))
		if hand:
			head_h = float(head_font) * title_lines * 1.35
		sub_font = maxi(16, int(sub_font * fit))
		note_font = maxi(15, int(note_font * fit))
		dim_size = maxi(16, int(dim_size * fit))
		hot_size = maxi(dim_size + 4, int(hot_size * fit))
		content_h = head_h + gap_after_sub * fit + (sub_h if sub.text != "" else 0.0) + gap_before_rows * fit + notes_h + step * rows.size()
		inner_h = content_h + pad * 2.0
		rail_l = FRAME_RAIL.x * scale
		rail_t = FRAME_RAIL.y * scale
		rail_r = FRAME_RAIL.z * scale
		rail_b = FRAME_RAIL.w * scale
		outer_w = inner_w + rail_l + rail_r
		outer_h = inner_h + rail_t + rail_b
	var lean := 0.08 if hand and portrait else 0.42
	var origin := box.position + Vector2((view.x - outer_w) * 0.5, maxf(10.0, (view.y - outer_h) * lean))
	if glass:
		glass.position = origin + Vector2(rail_l, rail_t) - Vector2(3, 3)
		glass.size = Vector2(inner_w, inner_h) + Vector2(6, 6)
	if frame:
		frame.scale = Vector2(scale, scale)
		frame.position = origin
		frame.size = Vector2(outer_w / scale, outer_h / scale)
	var wide := inner_w - 48.0
	var y := origin.y + rail_t + pad
	_place(heading, mid_x, y, head_h, head_font, wide)
	y += head_h
	if sub.text != "":
		y += gap_after_sub * fit
		_place(sub, mid_x, y, sub_h, sub_font, wide)
		y += sub_h
	else:
		sub.size = Vector2.ZERO
	y += gap_before_rows * fit
	body.size = Vector2.ZERO
	# On the first page the note is a quiet mark under the list. Everywhere else it is the page.
	var under := page == "root"
	var notes_y := y + step * rows.size() if under else y
	for i in notes.size():
		_place(notes[i], mid_x, notes_y + note_h * i, note_h, note_font, wide)
		if i < note_lines.size():
			notes[i].text = note_lines[i]
		notes[i].modulate.a = 0.72 if under else 1.0
	if not under:
		y += notes_h
	for i in rows.size():
		_place(rows[i], mid_x, y + step * i, step, dim_size, wide)
	var hint_y := origin.y + outer_h + 8.0
	if hint_y + 30.0 > box.position.y + view.y - 6.0:
		hint_y = origin.y + outer_h - rail_b - 34.0
	var hint_px := int(Handset.dip(15.0)) if hand else (18 if narrow else 20)
	var hint_h := Handset.dip(24.0) if hand else 28.0
	var hint_w := view.x * 0.9 if hand else minf(view.x - 40.0, 880.0)
	_place(hint, mid_x, hint_y, hint_h, hint_px, hint_w)
	if mark:
		if hand:
			var moth := Handset.dip(26.0)
			mark.size = Vector2(moth * 1.3, moth)
		root.move_child(mark, -1)
	_dress_title()
	_paint()

func _dress_title() -> void:
	if display:
		heading.add_theme_font_override("font", display)
	heading.add_theme_color_override("font_color", Color("fff6d8") if page == "root" else Color("f3e6d4"))
	if page == "root":
		heading.add_theme_color_override("font_outline_color", Color(0.62, 0.34, 0.16, 0.55))
		heading.add_theme_constant_override("outline_size", 1)
		heading.add_theme_color_override("font_shadow_color", Color(0.46, 0.12, 0.30, 0.7))
		heading.add_theme_constant_override("shadow_outline_size", 4 if Handset.on else 18)
		heading.add_theme_constant_override("shadow_offset_x", 0)
		heading.add_theme_constant_override("shadow_offset_y", 5)
	else:
		heading.add_theme_color_override("font_outline_color", Color(0.35, 0.14, 0.22, 0.4))
		heading.add_theme_constant_override("outline_size", 1)
		heading.add_theme_constant_override("shadow_outline_size", 8)
		heading.add_theme_constant_override("shadow_offset_y", 2)
	if whisper and sub.text != "":
		sub.add_theme_font_override("font", whisper)
		sub.add_theme_color_override("font_color", Color(0.98, 0.84, 0.74, 0.95))
		sub.add_theme_color_override("font_outline_color", Color(0.40, 0.16, 0.24, 0.35))
		sub.add_theme_constant_override("outline_size", 1)
		sub.add_theme_color_override("font_shadow_color", Color(0.28, 0.08, 0.18, 0.55))
		sub.add_theme_constant_override("shadow_outline_size", 8)
		sub.add_theme_constant_override("shadow_offset_y", 2)
		sub.modulate.a = 0.92

func _place(label: Label, mid_x: float, y: float, tall: float, size: int, wide: float) -> void:
	label.position = Vector2(mid_x - wide * 0.5, y)
	label.size = Vector2(wide, tall)
	label.add_theme_font_size_override("font_size", size)

func _paint() -> void:
	var by_hand := InputDevice.runes_on() or InputDevice.last == "touch"
	if page == "help" or page == "confirm":
		hint.text = "A touch returns." if by_hand else "E confirms.  Esc returns."
	elif page == "options":
		hint.text = "A touch changes it." if by_hand else "Up and down choose.  E changes it.  Esc returns."
	else:
		hint.text = "A touch chooses." if by_hand else "Up and down choose.  E confirms."
	for i in rows.size():
		var hot := i == index
		var row := rows[i]
		row.add_theme_color_override("font_color", Color("fff1cf") if hot else Color(0.93, 0.86, 0.74, 0.78))
		row.add_theme_font_size_override("font_size", hot_size if hot else dim_size)
	if mark and index < rows.size():
		var row := rows[index]
		mark.visible = true
		var moth_x := maxf(row.position.x + 6.0, row.position.x + row.size.x * 0.5 - 168.0)
		mark.position = Vector2(moth_x, row.position.y + row.size.y * 0.5 - 14.0)
	elif mark:
		mark.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if closed or (Game.director != null and Game.director.showing()):
		return
	if event is InputEventMouseMotion:
		_hover((event as InputEventMouseMotion).position)
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if InputDevice.accept_pointer(event):
			_press_at((event as InputEventMouseButton).position)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		if InputDevice.accept_pointer(event):
			_press_at((event as InputEventScreenTouch).position)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_key((event as InputEventKey).keycode)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_UP:
				_move(-1)
			JOY_BUTTON_DPAD_DOWN:
				_move(1)
			JOY_BUTTON_A:
				_activate()
			JOY_BUTTON_B:
				_back()
		get_viewport().set_input_as_handled()

func _key(key: Key) -> void:
	match key:
		KEY_UP, KEY_W:
			_move(-1)
		KEY_DOWN, KEY_S:
			_move(1)
		KEY_E, KEY_ENTER, KEY_SPACE, KEY_Z:
			_activate()
		KEY_ESCAPE:
			_back()

func _move(dir: int) -> void:
	if rows.is_empty():
		return
	index = posmod(index + dir, rows.size())
	AudioBed.play("ui_move")
	_paint()

func _hover(at: Vector2) -> void:
	var row := _row_at(at)
	if row >= 0 and row != index:
		index = row
		_paint()

func _press_at(at: Vector2) -> void:
	var row := _row_at(at)
	if row < 0:
		return
	index = row
	_activate()

func _row_at(at: Vector2) -> int:
	for i in rows.size():
		if rows[i].get_global_rect().grow(18.0 if Handset.on else 6.0).has_point(at):
			return i
	return -1

## True when a page was open and has been closed. False on the front of the menu.
func retreat() -> bool:
	if page == "root":
		return false
	_back()
	return true

func _back() -> void:
	if page == "root":
		return
	AudioBed.play("ui_back")
	page = "root"
	index = 0
	_fill()

func _activate() -> void:
	if closed or index < 0 or index >= ids.size():
		return
	var id := ids[index]
	match id:
		"continue":
			_go(false)
		"begin":
			if page == "confirm" or not SaveGame.has_save():
				_go(true)
			else:
				AudioBed.play("ui_ok")
				page = "confirm"
				index = 1
				_fill()
		"options":
			AudioBed.play("ui_ok")
			page = "options"
			index = 0
			_fill()
		"help":
			AudioBed.play("ui_ok")
			page = "help"
			index = 0
			_fill()
		"names":
			AudioBed.play("ui_ok")
			show_names.emit()
		"shake":
			Game.shake_enabled = not Game.shake_enabled
			SaveGame.save_settings()
			AudioBed.play("ui_ok")
			_fill()
		"music":
			Game.music_enabled = not Game.music_enabled
			SaveGame.save_settings()
			AudioBed.play("ui_ok")
			_fill()
		"touch":
			InputDevice.set_runes(not InputDevice.runes_on())
			SaveGame.save_settings()
			AudioBed.play("ui_ok")
			_fill()
		"back":
			_back()

func _go(fresh: bool) -> void:
	if closed:
		return
	closed = true
	AudioBed.play("ui_ok")
	start_game.emit(fresh)
