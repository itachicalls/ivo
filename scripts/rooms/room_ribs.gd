class_name RibsRoom
extends SomnaRoom

# Inside Aster. The city files what was not written down. Ivo is a smudge.

func compose() -> void:
	room_id = "ribs"
	room_size = Vector2(4200, 1400)
	ground_y = 1040
	var g := ground_y
	spawns = {
		"default": Vector2(240, g),
		"from_ink": Vector2(240, g),
		"from_salt": Vector2(3900, g),
	}
	tour = [Vector2(400, g), Vector2(1600, g), Vector2(2800, g), Vector2(3600, g)]
	grade(Color(0.72, 0.62, 0.66))
	sky(Art.SKY)
	backdrop(Art.RIBS_CITY, 0.4, 0.58, -10, 1400.0)
	haze(0.55, g - 80.0, 0.22, 3.0, -6, 420.0, Color(0.7, 0.45, 0.5))
	ground(-200, 4400, "stone")
	var first := Auditor.new()
	first.position = Vector2(1500, g)
	first.span = 180.0
	add_child(first)
	var second := Auditor.new()
	second.position = Vector2(2600, g)
	second.span = 160.0
	second.dir = 1.0
	add_child(second)
	var chapel := Interactable.new()
	chapel.position = Vector2(3400, g)
	add_child(chapel)
	chapel.setup(Art.MAREN, 260, PackedStringArray())
	chapel.turns = true
	chapel.source = _chapel_lines
	chapel.freeze()
	lamp(Vector2(3400, g - 300), Color("e8b0a0"), 0.4, 360.0)
	checkpoint(360)
	exit_to(Rect2(-40, g - 420, 120, 520), "ink", "from_ribs")
	_onward()
	fireflies(Color(1.2, 0.7, 0.65, 0.55), 0.4)

func _chapel_lines() -> PackedStringArray:
	if not Game.flags.get("quiet", false):
		Game.set_flag("quiet")
		Game.set_flag("ribs_seen")
		AudioBed.play("span")
	return PackedStringArray([
		"Younger hands. She builds a mask.",
		"She closes her hand on a word and will not open it.",
		"The cloak, held, and the feet kept slow. That is how a smudge is not filed.",
	])

func _onward() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140, 420)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(4080, ground_y - 210)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and Game.flags.get("quiet", false):
			Game.ask_travel("salt", "from_ribs")
	)
	add_child(area)

func _process(_delta: float) -> void:
	if player_near(900, 1300):
		whisper("hint_quiet", Vector2(1100, ground_y - 320.0), "Hold %s and walk slowly. What was not written is not seen." % InputDevice.guard_word())
