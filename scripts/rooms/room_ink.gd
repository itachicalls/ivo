class_name InkRoom
extends SomnaRoom

# Aster's bedtime pages, still wet. Lines of light become a paragraph that holds.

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
	tour = [Vector2(420, g), Vector2(1200, g), Vector2(3400, g), Vector2(4100, g)]
	grade(Color(0.55, 0.5, 0.78))
	sky(Art.SKY)
	backdrop(Art.INK_MARGIN, 0.45, 0.62, -10, 1280.0)
	haze(0.7, g - 30.0, 0.28, 4.0, -6, 360.0, Color(0.45, 0.35, 0.7))
	ground(-200, 1500, "stone")
	ground(3000, 4120, "stone")
	ground(4400, 4800, "stone")
	_stroke(1860, g - 8.0)
	_stroke(2280, g - 150.0)
	_stroke(2680, g - 20.0)
	var hound := MarginHound.new()
	hound.position = Vector2(3600, g)
	hound.span = 160.0
	add_child(hound)
	var page := Interactable.new()
	page.position = Vector2(4000, g)
	add_child(page)
	page.setup(Art.LETTER, 90, PackedStringArray())
	page.source = _page_lines
	page.voice = "letter"
	lamp(Vector2(400, g - 280), Color("e8a060"), 0.45, 380.0)
	lamp(Vector2(3600, g - 240), Color("c47a4a"), 0.35, 320.0)
	checkpoint(480)
	exit_to(Rect2(-40, g - 400, 120, 500), "conservatory", "from_ink")
	_onward()
	fireflies(Color(1.1, 0.7, 0.4, 0.7), 0.5)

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
	return PackedStringArray([
		"The stroke is yours. It was always yours.",
		"A sentence will hold, if you write it with the moths.",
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
	if player_near(1500, 1900):
		whisper("hint_sentence", Vector2(1700, ground_y - 280.0), "Hold %s and the line remembers it is a floor. With the verb, %s writes one of your own." % [InputDevice.lantern_word(), InputDevice.burst_word()])
