class_name Hud
extends CanvasLayer

var mask: TextureRect
var cracks: TextureRect
var pause_layer: Control
var runes: Node2D
var stick_index := -1
var stick_origin := Vector2.ZERO
var ring: Sprite2D
var knob: Sprite2D
var buttons := {}
var held := {}
var fingers := {}
var pause_hint: Label
var pause_keys: Label
var pause_title: Label
var help_label: Label
var menu_rows: Array[Label] = []
var menu_index := 0
var help_open := false
## The same page the help uses, showing the pressed pages instead.
var pages_open := false
var cloak_open := false
var card: Control
var card_numeral: Label
var card_place: Label
var card_tween: Tween
var card_waiting := false
const GLYPH := 150.0
const RING_SIZE := 250.0
const REACH := 108.0
const STICK_THROW := 105.0
var stick_throw := STICK_THROW

var bars: Array[ColorRect] = []
var tally: Array[TextureRect] = []
var oil_pips: Array[TextureRect] = []
var shard_pips: Array[TextureRect] = []
var thread: TextureRect
var ledger: Label
var cinema := 0.0

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var vig := ColorRect.new()
	vig.color = Color(0, 0, 0, 0)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vignette.gdshader")
	mat.set_shader_parameter("strength", 0.55)
	vig.material = mat
	add_child(vig)
	_bars()
	_mask()
	_tally()
	_meters()
	_runes()
	_pause()
	Game.health_changed.connect(_refresh_mask)
	Game.glints_changed.connect(_refresh_tally)
	Game.craft_changed.connect(_refresh_meters)
	_refresh_mask()
	_refresh_tally()

func _mask() -> void:
	mask = TextureRect.new()
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.position = Vector2(36, 28)
	mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mask.custom_minimum_size = Vector2(86, 110)
	mask.size = Vector2(86, 110)
	if ResourceLoader.exists(Art.MASK):
		mask.texture = load(Art.MASK)
	add_child(mask)
	cracks = TextureRect.new()
	cracks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cracks.position = mask.position
	cracks.size = mask.size
	cracks.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if ResourceLoader.exists(Art.CRACKS):
		cracks.texture = load(Art.CRACKS)
	add_child(cracks)

func _bars() -> void:
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color(0.03, 0.015, 0.05, 1.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.anchor_top = float(i)
		bar.anchor_bottom = float(i)
		bar.offset_top = 0.0
		bar.offset_bottom = 0.0
		add_child(bar)
		bars.append(bar)

func _tally() -> void:
	if not ResourceLoader.exists(Art.GLINT):
		return
	for i in 4:
		var glint := TextureRect.new()
		glint.texture = load(Art.GLINT)
		glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glint.size = Vector2(22, 28)
		glint.position = Vector2(134 + i * 26, 46 + (i % 2) * 8)
		add_child(glint)
		tally.append(glint)

func _refresh_tally() -> void:
	var have := Game.glints % 5
	for i in tally.size():
		tally[i].modulate = Color(1.2, 1.1, 1.0, 1.0) if i < have else Color(0.5, 0.45, 0.7, 0.16)

func _meters() -> void:
	for _i in 5:
		var pip := _pip(Art.GLINT)
		if pip:
			oil_pips.append(pip)
	var shard_art := Art.SHARD if ResourceLoader.exists(Art.SHARD) else Art.GLINT
	for _i in 6:
		var pip := _pip(shard_art)
		if pip:
			shard_pips.append(pip)
	thread = _pip(Art.MOTH_SMALL)
	ledger = Label.new()
	ledger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger.add_theme_color_override("font_color", Color(0.95, 0.86, 0.72, 0.78))
	ledger.add_theme_font_size_override("font_size", 16)
	if ResourceLoader.exists("res://assets/fonts/CormorantGaramond-Italic.ttf"):
		ledger.add_theme_font_override("font", load("res://assets/fonts/CormorantGaramond-Italic.ttf"))
	add_child(ledger)
	_refresh_meters()

func _pip(path: String) -> TextureRect:
	if not ResourceLoader.exists(path):
		return null
	var pip := TextureRect.new()
	pip.texture = load(path)
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pip.size = Vector2(14, 18)
	add_child(pip)
	return pip

func _refresh_meters() -> void:
	var lit := int(ceil(Game.soot * float(oil_pips.size()) - 0.001))
	for i in oil_pips.size():
		oil_pips[i].modulate = Color(1.25, 0.92, 0.55, 0.92 if i < lit else 0.14)
	for i in shard_pips.size():
		var held := i < Game.shards
		var shown := i < Game.shards_max()
		shard_pips[i].visible = shown
		shard_pips[i].modulate = Color(0.85, 0.95, 1.15, 0.9 if held else 0.14)
	if thread:
		var fill := 0.2
		if Game.craft_next > 0:
			fill = 0.25 + 0.75 * float(Game.craft_xp) / float(Game.craft_next)
		if Game.craft_points > 0:
			fill = 0.7 + 0.3 * absf(sin(Time.get_ticks_msec() * 0.004))
		thread.modulate = Color(1.3, 1.05, 0.75, fill)
	if ledger:
		var loose := ""
		if Game.craft_points > 0:
			loose = "    a thread"
		ledger.text = "kept %d    felled %d%s" % [Game.calmed, Game.shattered, loose]

func _seat_meters() -> void:
	if ledger == null:
		return
	var hand := Handset.on
	var gap := Handset.dip(4.0) if hand else 4.0
	var oil_s := Handset.dip(10.0) if hand else 13.0
	var shard_s := Handset.dip(11.0) if hand else 15.0
	var origin := mask.position + Vector2(0, mask.size.y + (Handset.dip(8.0) if hand else 10.0))
	for i in oil_pips.size():
		oil_pips[i].size = Vector2(oil_s * 0.8, oil_s)
		oil_pips[i].position = origin + Vector2(float(i) * (oil_s + gap), 0)
	var row2 := origin + Vector2(0, oil_s + gap)
	var shown := 0
	for i in shard_pips.size():
		shard_pips[i].size = Vector2(shard_s * 0.7, shard_s)
		if shard_pips[i].visible:
			shard_pips[i].position = row2 + Vector2(float(shown) * (shard_s + gap), 0)
			shown += 1
	if thread:
		var moth := Handset.dip(16.0) if hand else 20.0
		thread.size = Vector2(moth * 1.15, moth)
		thread.position = row2 + Vector2(0, shard_s + gap)
	ledger.add_theme_font_size_override("font_size", int(Handset.dip(13.0)) if hand else 16)
	ledger.position = thread.position + Vector2((thread.size.x + gap) if thread else 0.0, 0)
	ledger.size = Vector2(Handset.dip(220.0) if hand else 280.0, Handset.dip(20.0) if hand else 24.0)

func _refresh_mask() -> void:
	var hurt := 1.0 - float(Game.health) / float(Game.health_max)
	cracks.modulate.a = hurt
	mask.modulate = Color(1, 1, 1).lerp(Color(1.0, 0.72, 0.62), hurt * 0.45)

func _runes() -> void:
	var dock := Control.new()
	dock.name = "RuneDock"
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.anchor_left = 1.0
	dock.anchor_top = 1.0
	dock.anchor_right = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_left = -640.0
	dock.offset_top = -450.0
	dock.offset_right = -40.0
	dock.offset_bottom = -30.0
	add_child(dock)
	runes = Node2D.new()
	add_child(runes)
	ring = Sprite2D.new()
	_fit(ring, Art.RUNE_RING, RING_SIZE)
	ring.modulate.a = 0.0
	runes.add_child(ring)
	knob = Sprite2D.new()
	_fit(knob, Art.MOTH_SMALL, 78.0)
	knob.modulate.a = 0.0
	runes.add_child(knob)
	# Under the right thumb: leap lowest, the strike beside it, the moths
	# above the leap where the thumb slides in the air, the lantern to hold.
	# Screen pixels, measured inward from the right thumb's corner.
	_rune("jump", Art.RUNE_JUMP, Vector2(470, 300), Vector2(-78, -86))
	_rune("strike", Art.RUNE_STRIKE, Vector2(250, 320), Vector2(-214, -70))
	_rune("lantern", Art.RUNE_LANTERN, Vector2(310, 110), Vector2(-156, -220))
	_rune("burst", Art.RUNE_BURST, Vector2(520, 90), Vector2(-52, -232))
	_rune("guard", Art.GLINT, Vector2(90, 210), Vector2(-318, -158), 110.0)
	_rune("throw", Art.SHARD, Vector2(90, 40), Vector2(-318, -52), 110.0)
	dock.set_meta("slots", true)

# Sizes a painting by where its paint is, not by the empty air around it.
func _fit(sprite: Sprite2D, path: String, tall: float) -> float:
	if not ResourceLoader.exists(path):
		return 1.0
	var tex: Texture2D = load(path)
	var used := Art.painted_rect(tex)
	sprite.texture = tex
	sprite.region_enabled = true
	sprite.region_rect = used
	var sc := tall / maxf(1.0, used.size.y)
	sprite.scale = Vector2(sc, sc)
	return sc

func _rune(action: String, path: String, offset: Vector2, spot: Vector2 = Vector2.ZERO, tall: float = GLYPH) -> void:
	var sprite := Sprite2D.new()
	var sc := _fit(sprite, path, tall)
	sprite.position = offset
	sprite.set_meta("offset", offset)
	sprite.set_meta("spot", spot)
	sprite.set_meta("action", action)
	sprite.set_meta("scale", sc)
	sprite.set_meta("tall", tall)
	runes.add_child(sprite)
	buttons[action] = sprite
	held[action] = false

func _pause() -> void:
	pause_layer = Control.new()
	pause_layer.visible = false
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.015, 0.07, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_layer.add_child(dim)
	pause_title = _label("The breath holds.", 60, Vector2.ZERO)
	pause_layer.add_child(pause_title)
	for _i in 9:
		var row := _label("", 36, Vector2.ZERO)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pause_layer.add_child(row)
		menu_rows.append(row)
	# Kept so older reads of the pause screen still find the nodes.
	pause_keys = menu_rows[0]
	pause_hint = _label("", 24, Vector2.ZERO)
	pause_layer.add_child(pause_hint)
	help_label = _label("", 30, Vector2.ZERO)
	help_label.visible = false
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_layer.add_child(help_label)

func _label(text: String, size: int, at: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.position = at
	label.size = Vector2(1200, 80)
	label.position.x = -600
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("f0c27a"))
	if ResourceLoader.exists("res://assets/fonts/CormorantGaramond-Regular.ttf"):
		label.add_theme_font_override("font", load("res://assets/fonts/CormorantGaramond-Regular.ttf"))
	return label

func _process(delta: float) -> void:
	cinema = lerpf(cinema, 1.0 if Game.talking else 0.0, 1.0 - exp(-5.0 * delta))
	if bars.size() == 2:
		bars[0].offset_bottom = cinema * 92.0
		bars[1].offset_top = -cinema * 92.0
	var box := Handset.content()
	if Handset.on:
		var ms := Handset.dip(56.0)
		mask.size = Vector2(ms * 0.78, ms)
		cracks.size = mask.size
		mask.position = box.position + Vector2(Handset.dip(14.0), Handset.dip(10.0))
		cracks.position = mask.position
		var g := Handset.dip(16.0)
		for i in tally.size():
			tally[i].size = Vector2(g * 0.8, g)
			tally[i].position = mask.position + Vector2(mask.size.x + Handset.dip(8.0) + float(i) * (g + Handset.dip(4.0)), Handset.dip(8.0) + float(i % 2) * Handset.dip(6.0))
		var dock_node := get_node_or_null("RuneDock") as Control
		if dock_node:
			dock_node.offset_right = -40.0 - Handset.right
			dock_node.offset_bottom = -30.0 - Handset.bottom
	_seat_meters()
	_refresh_meters()
	var showing := _scene_showing()
	runes.visible = InputDevice.runes_on() and not showing
	# A scene can take the next touch before the HUD sees the finger lift.
	if (not runes.visible or Game.talking) and (stick_index != -1 or not fingers.is_empty()):
		_release_all()
	# While someone is speaking any touch turns the page, so the runes step back.
	runes.modulate.a = clampf(1.0 - cinema * 1.6, 0.0, 1.0)
	Input.emulate_touch_from_mouse = Game.force_touch and not InputDevice.runes_held_off
	var dock := get_node_or_null("RuneDock") as Control
	var origin := dock.get_global_rect().position if dock else Vector2.ZERO
	var blend := 1.0 - exp(-16.0 * delta)
	var box_end := Handset.content().end
	for action in buttons.keys():
		var sprite: Sprite2D = buttons[action]
		var offset: Vector2 = sprite.get_meta("offset")
		var base: float = sprite.get_meta("scale")
		var down: bool = held[action]
		if Handset.on:
			sprite.position = _hand_rune(action, box)
			var glyph := 58.0 if action == "jump" else 44.0
			if not Handset.portrait():
				glyph = 50.0 if action == "jump" else 38.0
			var want_tall := Handset.dip(glyph)
			base = float(sprite.get_meta("scale")) * (want_tall / float(sprite.get_meta("tall")))
		else:
			sprite.position = origin + offset
		var want_a := 1.0 if down else (0.42 if Handset.on else 0.8)
		if action == "burst" and not Game.moth_burst:
			want_a = 0.22
		sprite.modulate.a = lerpf(sprite.modulate.a, want_a, blend)
		var want_s := base * (1.14 if down else 1.0)
		sprite.scale = sprite.scale.lerp(Vector2(want_s, want_s), blend)
	if stick_index == -1:
		# At rest the ring waits, faint, where the left thumb falls.
		var view := get_viewport().get_visible_rect().size
		var rest := _stick_rest(box) if Handset.on else Vector2(290.0, view.y - 270.0)
		if Handset.on:
			var ring_px := 100.0 if Handset.portrait() else 86.0
			var fit := Handset.dip(ring_px) / RING_SIZE
			if not ring.has_meta("fit"):
				ring.set_meta("fit", ring.scale.x)
			ring.scale = Vector2.ONE * float(ring.get_meta("fit")) * fit
			stick_throw = Handset.dip(34.0 if Handset.portrait() else 28.0)
		else:
			stick_throw = STICK_THROW
		ring.position = ring.position.lerp(rest, 1.0 - exp(-7.0 * delta))
		ring.modulate.a = lerpf(ring.modulate.a, 0.16 if Handset.on else 0.2, 1.0 - exp(-6.0 * delta))
		knob.modulate.a = lerpf(knob.modulate.a, 0.0, 1.0 - exp(-10.0 * delta))
	else:
		knob.modulate.a = lerpf(knob.modulate.a, 0.95, 1.0 - exp(-14.0 * delta))
		knob.scale.y = absf(knob.scale.x) * (0.45 + 0.55 * absf(sin(Time.get_ticks_msec() * 0.02)))
	if pause_layer.visible:
		_layout_menu()
		_refresh_menu()
	# The mask, the tally and the runes step back while a painting has the screen.
	var plain := not showing and not Game.staged
	mask.visible = plain
	cracks.visible = plain
	for glint in tally:
		glint.visible = plain
	for pip in oil_pips:
		pip.visible = plain
	for i in shard_pips.size():
		shard_pips[i].visible = plain and i < Game.shards_max()
	if thread:
		thread.visible = plain
	if ledger:
		ledger.visible = plain
	if card:
		# Timed speech hints are visible even when the world isn't talking.
		var speech_active: bool = Game.speech != null and Game.speech.active
		card.visible = plain and not pause_layer.visible and not Game.talking and not speech_active
		if card_tween and card_tween.is_valid():
			if card.visible and card_waiting:
				card_waiting = false
				card_tween.play()
			elif not card.visible and card_tween.is_running():
				card_waiting = true
				card_tween.pause()
		if card.visible and card.modulate.a > 0.01:
			_seat_card()
	if Input.is_action_just_pressed("pause") and not showing and not retreat():
		_set_paused(true)

func _scene_showing() -> bool:
	return Game.director != null and Game.director.showing()

func _menu_text(i: int) -> String:
	if cloak_open:
		match i:
			0:
				return _craft_line(0, "Influence")
			1:
				return _craft_line(1, "Ward")
			2:
				return _craft_line(2, "Moths")
			3:
				return _craft_line(3, "Shards")
			4:
				return "Back"
			_:
				return ""
	match i:
		0:
			return "Resume"
		1:
			return "How to play"
		2:
			return "Screen tremble    %s" % ("on" if Game.shake_enabled else "off")
		3:
			return "Music    %s" % ("on" if Game.music_enabled else "off")
		4:
			return "Touch runes    %s" % ("on" if InputDevice.runes_on() else "off")
		5:
			return "The names"
		6:
			return "The cloak"
		8:
			return "The pages    %d of %d" % [Pages.count(), Pages.ORDER.size()]
		_:
			return "Return to the title"

func _place(label: Label, at: Vector2, wide: float, tall: float) -> void:
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	label.position = at
	label.size = Vector2(wide, tall)

func _layout_menu() -> void:
	var box := Handset.content()
	var mid := box.position + box.size * 0.5
	var wide := minf(1100.0, box.size.x - 48.0)
	var title_h := 72.0
	if Handset.on:
		wide = minf(box.size.x - Handset.dip(16.0), maxf(box.size.x * 0.88, Handset.dip(280.0)))
		title_h = Handset.dip(40.0)
	_place(pause_title, Vector2(mid.x - wide * 0.5, box.position.y + (Handset.dip(16.0) if Handset.on else 28.0)), wide, title_h)
	# Resume is the first row, even when the safe area compresses the menu.
	# The pages sit just above the way out, which stays last.
	var slots := [0, 1, 2, 3, 4, 5, 6, 8, 7]
	var shown := 9
	if cloak_open:
		slots = [0, 1, 2, 3, 4, 5, 6, 7, 8]
		shown = 5
	var step := 46.0 if box.size.y < 980.0 else 54.0
	if Handset.on:
		step = maxf(step, Handset.dip(46.0))
	var hint_lift := Handset.dip(44.0) if Handset.on else 64.0
	# Every row stays between the title and the hint, however short the screen is.
	var top := box.position.y + (Handset.dip(16.0) if Handset.on else 28.0) + title_h + 6.0
	var bottom := box.end.y - hint_lift - 4.0
	step = minf(step, (bottom - top) / float(shown))
	var first := (top + bottom - step * float(shown)) * 0.5
	for i in menu_rows.size():
		var slot: int = slots[i]
		_place(menu_rows[i], Vector2(mid.x - wide * 0.5, first + float(slot) * step), wide, step)
	_place(pause_hint, Vector2(mid.x - wide * 0.5, box.end.y - hint_lift), wide, Handset.dip(32.0) if Handset.on else 48.0)
	_place(help_label, Vector2(box.position.x + 36.0, box.position.y + 36.0), box.size.x - 72.0, box.size.y - 96.0)

func _refresh_menu() -> void:
	var by_hand := InputDevice.runes_on() or InputDevice.last == "touch"
	help_label.visible = help_open
	pause_title.visible = not help_open
	pause_hint.visible = not help_open
	if Handset.on:
		pause_title.add_theme_font_size_override("font_size", int(Handset.dip(28.0)))
		pause_hint.add_theme_font_size_override("font_size", int(Handset.dip(16.0)))
		help_label.add_theme_font_size_override("font_size", int(Handset.dip(16.0)))
	for i in menu_rows.size():
		var row := menu_rows[i]
		row.visible = not help_open and not (cloak_open and i > 4)
		var mark := ">  " if i == menu_index else "    "
		row.text = mark + _menu_text(i)
		var hot := i == menu_index
		row.add_theme_color_override("font_color", Color("f6e2b0") if hot else Color(0.72, 0.62, 0.5))
		var row_size := 40 if hot else 32
		if Handset.on:
			row_size = int(Handset.dip(22.0 if hot else 18.0))
		row.add_theme_font_size_override("font_size", row_size)
	if help_open:
		if pages_open:
			help_label.text = Pages.journal() + "\n\n" + _close_hint(by_hand)
		else:
			help_label.text = _help_text(by_hand)
	else:
		if cloak_open:
			var loose := "A thread is loose." if Game.craft_points > 0 else "The cloak is still gathering."
			pause_hint.text = "Kept %d.  Felled %d.  %s" % [Game.calmed, Game.shattered, loose]
		elif InputDevice.last == "pad":
			pause_hint.text = "D-pad chooses. A confirms. B resumes."
		else:
			pause_hint.text = "Up and down choose. E confirms. Esc resumes." if not by_hand else "Touch Resume to return."

func _close_hint(by_hand: bool) -> String:
	if InputDevice.last == "pad":
		return "A or B closes this page."
	return "A touch closes this page." if by_hand else "E or Esc closes this page."

func _help_text(by_hand: bool) -> String:
	var move := "the stick, or A and D" if by_hand else "A and D, or the stick"
	return "\n".join([
		"Move with %s." % move,
		"Leap with %s. Hold it and the jump carries farther. Leap again in the air, once the moths are in the cloak." % InputDevice.jump_word(),
		"Hold %s to pour the lantern. Light quiets the small fears and wakes glass." % InputDevice.lantern_word(),
		"Strike with %s. Three blows. In the air, strike downward to bounce." % InputDevice.strike_word(),
		"Hold %s. The cloak catches a blow from the front." % InputDevice.guard_word(),
		"%s throws a shard of light. It bends toward a creature in front of you." % InputDevice.throw_word(),
		"%s listens, when a moth is waiting." % InputDevice.listen_word(),
		"Leap into a vine. Leap again to let go.",
		"After the moths are in the cloak, %s in the air is a second leap." % InputDevice.burst_word(),
		"Over water, hold %s on a reflection. Held, it will bear you for a while." % InputDevice.lantern_word(),
		"A thing in armour is struck from behind, or from above.",
		"A fear quieted by the lantern turns on the others, until it is felled or the light lets go.",
		"Kept and felled are both remembered. The lantern warms or darkens with them.",
		"The cloak, in the pause, spends a thread on influence, the ward, the moths, or the shards.",
		"%s pauses." % InputDevice.pause_word(),
		"",
		_close_hint(by_hand),
	])

## Moves the mark one row up or down the list as it is drawn, top to bottom.
func _step_menu(way: int) -> void:
	var order: Array[int] = [0, 1, 2, 3, 4]
	if not cloak_open:
		order = [0, 1, 2, 3, 4, 5, 6, 8, 7]
	var at := order.find(menu_index)
	if at < 0:
		at = 0
	menu_index = order[posmod(at + way, order.size())]
	AudioBed.play("ui_move")

## The name of a country, shown once, the first time the keeper walks into it.
func chapter(numeral: String, place: String) -> void:
	if card == null:
		card = Control.new()
		card.set_anchors_preset(Control.PRESET_FULL_RECT)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.modulate.a = 0.0
		add_child(card)
		move_child(card, pause_layer.get_index())
		card_numeral = _label("", 34, Vector2.ZERO)
		card_numeral.add_theme_color_override("font_color", Color(0.94, 0.76, 0.48, 0.9))
		card.add_child(card_numeral)
		card_place = _label("", 76, Vector2.ZERO)
		card_place.add_theme_color_override("font_color", Color("fff1d6"))
		card.add_child(card_place)
		if ResourceLoader.exists("res://assets/fonts/CormorantGaramond-Italic.ttf"):
			card_place.add_theme_font_override("font", load("res://assets/fonts/CormorantGaramond-Italic.ttf"))
		for label: Label in [card_numeral, card_place]:
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.add_theme_color_override("font_shadow_color", Color(0.1, 0.03, 0.12, 0.9))
			label.add_theme_constant_override("shadow_offset_x", 0)
			label.add_theme_constant_override("shadow_offset_y", 3)
			label.add_theme_constant_override("shadow_outline_size", 14)
	card_numeral.text = numeral
	card_place.text = place
	_seat_card()
	if card_tween and card_tween.is_valid():
		card_tween.kill()
	card.modulate.a = 0.0
	card_waiting = false
	card_tween = create_tween()
	card_tween.tween_interval(0.9)
	card_tween.tween_property(card, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	card_tween.tween_interval(2.6)
	card_tween.tween_property(card, "modulate:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE)

func _seat_card() -> void:
	if card == null:
		return
	var box := Handset.content()
	var wide := box.size.x - 48.0
	var big := 76
	var small := 34
	if Handset.on:
		big = int(Handset.dip(34.0))
		small = int(Handset.dip(17.0))
	# A long name on a narrow screen is brought down until it sits on one line.
	big = mini(big, int(wide / (maxf(8.0, float(card_place.text.length())) * 0.42)))
	card_place.add_theme_font_size_override("font_size", big)
	card_numeral.add_theme_font_size_override("font_size", small)
	var y := box.position.y + box.size.y * 0.24
	_place(card_numeral, Vector2(box.position.x + 24.0, y), wide, float(small) * 1.5)
	_place(card_place, Vector2(box.position.x + 24.0, y + float(small) * 1.5), wide, float(big) * 1.4)

func _row_at(at: Vector2) -> int:
	for i in menu_rows.size():
		if not menu_rows[i].visible:
			continue
		if menu_rows[i].get_global_rect().grow(16.0 if Handset.on else 8.0).has_point(at):
			return i
	return -1

func _craft_line(which: int, name: String) -> String:
	var ranks: Array[int] = [Game.rank_influence, Game.rank_ward, Game.rank_moth, Game.rank_shard]
	var dots := ""
	for n in 3:
		dots += "●" if n < ranks[which] else "○"
	var extra := ""
	if which == 0:
		extra = "    they stay" if Game.influence_mastered() else "    %ds" % int(Game.calm_span())
	elif which == 3:
		extra = "    %d" % Game.shards_max()
	return "%s    %s%s" % [name, dots, extra]

func _activate(i: int) -> void:
	if cloak_open:
		if i == 4:
			retreat()
			return
		elif Game.spend(i):
			AudioBed.play("ui_ok")
		else:
			AudioBed.play("ui_back")
		_refresh_menu()
		return
	if i != 0:
		AudioBed.play("ui_ok")
	match i:
		0:
			_set_paused(false)
		1:
			help_open = true
			pages_open = false
		8:
			help_open = true
			pages_open = true
		2:
			Game.shake_enabled = not Game.shake_enabled
			SaveGame.write_save()
			SaveGame.save_settings()
		3:
			Game.music_enabled = not Game.music_enabled
			AudioBed.apply_music()
			SaveGame.write_save()
			SaveGame.save_settings()
		4:
			InputDevice.set_runes(not InputDevice.runes_on())
			SaveGame.write_save()
			SaveGame.save_settings()
		5:
			_set_paused(false)
			_read_names()
		6:
			cloak_open = true
			menu_index = 0
			_refresh_menu()
		7:
			_set_paused(false)
			Game.travel_requested.emit("__title", "")

# The names of everyone whose work is in the game, then back to where the breath was held.
func _read_names() -> void:
	if Game.director == null or Game.talking:
		return
	await Game.director.credits()
	AudioBed.music(AudioBed.room_music(Game.room))

func _unhandled_input(event: InputEvent) -> void:
	# Always release the original finger, even if controls disappeared mid-press.
	if event is InputEventScreenTouch and not event.pressed:
		_touch(event)
		return
	if _scene_showing():
		return
	if pause_layer.visible and event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
				if not help_open:
					_step_menu(-1 if event.button_index == JOY_BUTTON_DPAD_UP else 1)
			JOY_BUTTON_A:
				if help_open:
					retreat()
				else:
					_activate(menu_index)
			JOY_BUTTON_B:
				retreat()
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if pause_layer.visible and event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if help_open:
			if key == KEY_E or key == KEY_ENTER or key == KEY_SPACE or key == KEY_Z:
				retreat()
			return
		match key:
			KEY_UP, KEY_W:
				_step_menu(-1)
			KEY_DOWN, KEY_S:
				_step_menu(1)
			KEY_E, KEY_ENTER, KEY_SPACE, KEY_Z:
				_activate(menu_index)
			KEY_1:
				_activate(1)
			KEY_2:
				_activate(2)
			KEY_3:
				_activate(3)
			KEY_4:
				_activate(4)
			KEY_5:
				_activate(5)
			KEY_6:
				_activate(6)
		return
	if pause_layer.visible and event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if InputDevice.accept_pointer(event):
			_pointer((event as InputEventMouseButton).position)
		return
	if pause_layer.visible:
		if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed and InputDevice.accept_pointer(event):
			_pointer((event as InputEventScreenTouch).position)
		return
	if not runes.visible:
		return
	if event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag and event.index == stick_index and not Game.talking:
		var drag: Vector2 = (event as InputEventScreenDrag).position - stick_origin
		InputDevice.set_move(clampf(drag.x / (stick_throw * 0.8), -1.0, 1.0))
		knob.position = stick_origin + drag.limit_length(stick_throw)

func _touch(event: InputEventScreenTouch) -> void:
	if event.pressed and Game.talking:
		if Game.speech != null:
			Game.speech.advance()
		return
	if event.pressed and _rune_at(event.position) != "":
		# A rune owns the touch. The world behind it must not swallow a second leap.
		_press_at(event.position, event.index)
		return
	if event.pressed:
		# The mask is the only thing in the corner; touching it holds the breath.
		if Rect2(mask.position - Vector2(30, 24), mask.size + Vector2(60, 48)).has_point(event.position):
			_set_paused(true)
			return
		if Handset.on:
			# The stick lives in the thumb corner. A touch on the orchard itself is left alone.
			var rest := _stick_rest(Handset.content())
			if stick_index < 0 and event.position.distance_to(rest) <= _stick_pad():
				stick_index = event.index
				stick_origin = rest
				ring.position = rest
				knob.position = rest
				ring.modulate.a = 0.5
				return
		# World interactions never steal a thumb from a visible HUD control.
		var keeper := get_tree().get_first_node_in_group("player") as Ivo
		if keeper:
			var world: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
			if keeper.listen_at(world):
				return
		if not Handset.on:
			var view := get_viewport().get_visible_rect().size
			if event.position.x < view.x * 0.48 and stick_index < 0:
				stick_index = event.index
				stick_origin = event.position
				ring.position = stick_origin
				knob.position = stick_origin
				ring.modulate.a = 0.85
			else:
				_press_at(event.position, event.index)
	else:
		if event.index == stick_index:
			stick_index = -1
			InputDevice.set_move(0.0)
		_lift(event.index)

# Each finger owns the rune it landed on, so lifting one never drops another.
func _reach() -> float:
	return Handset.dip(30.0) if Handset.on else REACH

## Points inward from the right and bottom edges, inside the thumb's corner.
func _hand_spot(action: String) -> Vector2:
	var portrait := Handset.portrait()
	match action:
		"jump":
			return Vector2(-58, -50) if portrait else Vector2(-48, -40)
		"strike":
			return Vector2(-122, -46) if portrait else Vector2(-100, -36)
		"lantern":
			return Vector2(-64, -108) if portrait else Vector2(-52, -88)
		"burst":
			return Vector2(-118, -104) if portrait else Vector2(-98, -84)
		"guard":
			return Vector2(-172, -74) if portrait else Vector2(-146, -62)
		_:
			return Vector2(-172, -34) if portrait else Vector2(-146, -28)

func _hand_rune(action: String, box: Rect2) -> Vector2:
	var pos := box.end + Handset.dip_v(_hand_spot(action))
	var ceiling := box.position.y + box.size.y * (0.68 if Handset.portrait() else 0.60)
	var gutter := box.position.x + box.size.x * (0.56 if Handset.portrait() else 0.62)
	pos.y = maxf(pos.y, ceiling)
	pos.x = maxf(pos.x, gutter)
	return pos

func _stick_rest(box: Rect2) -> Vector2:
	if Handset.portrait():
		return Vector2(box.position.x + Handset.dip(66.0), box.end.y - Handset.dip(66.0))
	return Vector2(box.position.x + Handset.dip(58.0), box.end.y - Handset.dip(50.0))

func _stick_pad() -> float:
	return Handset.dip(72.0 if Handset.portrait() else 60.0)

func _rune_at(at: Vector2) -> String:
	var best := ""
	var best_d := _reach()
	for action in buttons.keys():
		var sprite: Sprite2D = buttons[action]
		var d := sprite.position.distance_to(at)
		if d < best_d:
			best = action
			best_d = d
	return best

func _press_at(at: Vector2, finger: int) -> void:
	var best := _rune_at(at)
	if best == "":
		return
	if best == "burst" and not Game.moth_burst:
		return
	# A finger already down on this rune would swallow the next tap, and the second leap never arrives.
	if held.get(best, false):
		Input.action_release(best)
		held[best] = false
	Input.action_press(best)
	held[best] = true
	fingers[finger] = best

func _lift(finger: int) -> void:
	if not fingers.has(finger):
		return
	var action: String = fingers[finger]
	fingers.erase(finger)
	if action in fingers.values():
		return
	Input.action_release(action)
	held[action] = false

func _release_all() -> void:
	fingers.clear()
	for action in held.keys():
		if held[action]:
			Input.action_release(action)
			held[action] = false
	if stick_index != -1:
		stick_index = -1
		InputDevice.set_move(0.0)

func _pointer(at: Vector2) -> void:
	if help_open:
		retreat()
		return
	if cloak_open:
		var picked := _row_at(at)
		if picked >= 0:
			menu_index = picked
			_activate(picked)
		return
	var row := _row_at(at)
	# Empty space and the Resume row both return to play.
	if row <= 0:
		_activate(0)
	else:
		menu_index = row
		_activate(row)

## True when the breath was already held, and this gesture let it go.
func retreat() -> bool:
	if pause_layer == null or not pause_layer.visible:
		return false
	if help_open:
		help_open = false
		pages_open = false
		AudioBed.play("ui_back")
		_refresh_menu()
	elif cloak_open:
		cloak_open = false
		menu_index = 6
		AudioBed.play("ui_back")
		_refresh_menu()
	else:
		_set_paused(false)
	return true

func _set_paused(value: bool) -> void:
	if value:
		# Global action polling still sees Escape after the title consumes it.
		if _scene_showing() or get_parent().get("title") != null:
			return
		_release_all()
		help_open = false
		pages_open = false
		cloak_open = false
		menu_index = 0
		_layout_menu()
		_refresh_menu()
	if value != pause_layer.visible:
		AudioBed.play("ui_ok" if value else "ui_back")
	pause_layer.visible = value
	get_tree().paused = value
