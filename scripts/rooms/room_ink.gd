class_name InkRoom
extends SomnaRoom

# Aster's bedtime pages, still wet. Lines of light become a paragraph that holds.

var reading_lights: Array[PointLight2D] = []

func compose() -> void:
	room_id = "ink"
	room_size = Vector2(4600, 1200)
	ground_y = 860
	var g := ground_y
	spawns = {
		"default": Vector2(280, g),
		"from_hub": Vector2(280, g),
		"from_ribs": Vector2(4520, g),
	}
	tour = [Vector2(420, g), Vector2(1200, g), Vector2(2560, g - 344.0), Vector2(3400, g), Vector2(4100, g)]
	grade(Color(0.55, 0.5, 0.78))
	sky(Art.SKY)
	# Keep a single moon over the whole crossing, even on wide glass.
	backdrop(Art.INK_MARGIN, 0.14, 0.566, -10, 1410.0)
	view_top = g + 26.0 - 0.62 * 1280.0 + 4.0
	haze(0.7, g - 30.0, 0.28, 4.0, -6, 360.0, Color(0.45, 0.35, 0.7))
	ground(-200, 1500, "ink")
	ground(3000, 4120, "ink")
	ground(4400, 4800, "ink")
	pit_mist(1500, 3000)
	_stroke(1860, g - 8.0)
	_stroke(2280, g - 150.0)
	_stroke(2680, g - 20.0)
	_books(220)
	_books(980, true)
	_books(3180)
	_books(4540, true)
	for x in [160.0, 540.0, 1320.0, 3240.0, 4520.0]:
		_candle(x)
	# The letter, the librarian, and the small desk, in the order the light returns.
	for x in [4080.0, 3560.0, 920.0]:
		var wick := _candle(x)
		if wick:
			reading_lights.append(wick)
			if Game.flags.get("sentence", false):
				wick.energy = 0.52
	_blot(620, 130.0)
	_blot(1100, 110.0)
	_blot(1280, 70.0)
	_blot(3280, 120.0)
	_blot(3460, 140.0)
	_moth(1980, g - 240.0)
	_moth(2520, g - 200.0)
	_moth(2860, g - 260.0)
	var hound := MarginHound.new()
	hound.position = Vector2(3840, g)
	hound.span = 140.0
	add_child(hound)
	var letter := Interactable.new()
	letter.position = Vector2(4000, g)
	add_child(letter)
	letter.setup(Art.LETTER, 90, PackedStringArray())
	letter.source = _page_lines
	letter.voice = "letter"
	# A desk on the near bank, and one of the folded ones on the far bank, keeping what was crossed out.
	var desk := listenable(Art.INK_DESK, Vector2(820, g), 150.0, _desk_lines, 8.0)
	desk.freeze()
	var keeper_of := listenable(Art.LIBRARIAN, Vector2(3620, g), 300.0, _librarian_lines, 8.0)
	keeper_of.bob = false
	lamp(Vector2(3620, g - 300.0), Color("e8a060"), 0.3, 300.0)
	# A fourth line, higher than the crossing needs, and a page pressed on it.
	_stroke(2560, g - 340.0)
	page("ink", Vector2(2560, g - 344.0))
	lamp(Vector2(400, g - 280), Color("e8a060"), 0.45, 380.0)
	lamp(Vector2(3600, g - 240), Color("c47a4a"), 0.35, 320.0)
	checkpoint(480)
	exit_to(Rect2(-40, g - 400, 120, 500), "conservatory", "from_ink")
	_onward()
	fireflies(Color(1.1, 0.7, 0.4, 0.7), 0.5)

func _blot(x: float, roam: float) -> void:
	var blot := InkBlot.new()
	blot.position = Vector2(x, ground_y)
	blot.span = roam
	add_child(blot)

func _moth(x: float, y: float) -> void:
	var moth := InkMoth.new()
	moth.position = Vector2(x, y)
	add_child(moth)

func _candle(x: float) -> PointLight2D:
	if not ResourceLoader.exists(Art.CANDLE):
		return null
	var one := Sprite2D.new()
	one.texture = load(Art.CANDLE)
	var sc := 86.0 / one.texture.get_height()
	one.scale = Vector2(sc, sc)
	one.centered = false
	one.offset = Vector2(-one.texture.get_width() * 0.5, -one.texture.get_height())
	one.position = Vector2(x, ground_y + 6.0)
	one.z_index = 5
	one.material = Art.unshaded()
	add_child(one)
	return lamp(Vector2(x, ground_y - 78.0), Color("e8a060"), 0.32, 200.0)

func _books(x: float, flip: bool = false) -> void:
	if not ResourceLoader.exists(Art.BOOK_STACK):
		return
	var pile := Sprite2D.new()
	pile.texture = load(Art.BOOK_STACK)
	var sc := 210.0 / pile.texture.get_height()
	pile.scale = Vector2(-sc if flip else sc, sc)
	pile.centered = false
	pile.offset = Vector2(-pile.texture.get_width() * 0.5, -pile.texture.get_height())
	pile.position = Vector2(x, ground_y + 8.0)
	pile.z_index = 3
	pile.modulate = Color(1.18, 1.05, 1.17)
	add_child(pile)

func _stroke(x: float, y: float) -> void:
	var line := InkStroke.new()
	line.position = Vector2(x, y)
	line.life = 9999.0
	add_child(line)

func _page_lines() -> PackedStringArray:
	if not Game.flags.get("sentence", false):
		Game.set_flag("sentence")
		Game.syllables += 1
		AudioBed.play("shard_take")
		for i in reading_lights.size():
			var tw := create_tween().set_trans(Tween.TRANS_SINE)
			tw.tween_interval(i * 0.32)
			tw.tween_property(reading_lights[i], "energy", 0.82, 0.22)
			tw.tween_property(reading_lights[i], "energy", 0.52, 0.72)
	return PackedStringArray([
		"The stroke is yours. It was always yours.",
		"A sentence will hold, if you write it with the moths.",
	])

func _desk_lines() -> PackedStringArray:
	return PackedStringArray([
		"A desk, and a chair too small for whoever wrote here.",
		"The ink was spilled on purpose.",
	])

func _librarian_lines() -> PackedStringArray:
	if bool(Game.flags.get("sentence", false)):
		return PackedStringArray([
			"You write like her.",
			"Do not tell the tall one. She already knows.",
		])
	return PackedStringArray([
		"We keep what she crossed out. It is most of her.",
		"The page at the end is not ours. It was waiting for a hand like the one that wrote it.",
	])

func _onward() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140, 400)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(4480, ground_y - 200)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and Game.flags.get("sentence", false):
			Game.ask_travel("ribs", "from_ink")
	)
	add_child(area)

func _process(_delta: float) -> void:
	if player_near(480, 760):
		whisper("hint_blot", Vector2(620, ground_y - 240.0), "A wet animal. Hold %s and it may walk with you." % InputDevice.lantern_word())
	if player_near(1500, 1900):
		whisper("hint_sentence", Vector2(1700, ground_y - 280.0), "Hold %s and the line remembers it is a floor. With the verb, %s writes one of your own." % [InputDevice.lantern_word(), InputDevice.burst_word()])
	if player_near(2300, 2700):
		whisper("hint_moth", Vector2(2500, ground_y - 320.0), "A moth of the page. Hold %s and the candles go quiet." % InputDevice.lantern_word())
