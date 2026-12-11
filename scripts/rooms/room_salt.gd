class_name SaltRoom
extends SomnaRoom

# A theater of rehearsals. The chorus applauds a wound. The mouth on the stage is not yours.

var scene: Rehearsal

func compose() -> void:
	room_id = "salt"
	room_size = Vector2(3800, 1200)
	ground_y = 900
	var g := ground_y
	spawns = {
		"default": Vector2(260, g),
		"from_ribs": Vector2(260, g),
		"from_nursery": Vector2(3500, g),
	}
	tour = [Vector2(480, g), Vector2(1400, g), Vector2(2400, g), Vector2(3300, g)]
	grade(Color(0.78, 0.66, 0.58))
	sky(Art.SKY)
	backdrop(Art.SALT_STAGE, 0.42, 0.6, -10, 1300.0)
	haze(0.5, g - 40.0, 0.18, 2.0, -6, 300.0, Color(0.7, 0.5, 0.55))
	ground(-200, 4000, "stone")
	_figure(900)
	_figure(1500)
	scene = Rehearsal.new()
	scene.position = Vector2(2300, g)
	add_child(scene)
	lamp(Vector2(2300, g - 420), Color("f0a14a"), 0.7, 420.0)
	checkpoint(400)
	exit_to(Rect2(-40, g - 400, 120, 500), "ribs", "from_salt")
	_onward()
	fireflies(Color(1.3, 0.9, 0.6, 0.45), 0.35)

func _figure(x: float) -> void:
	var one := Sprite2D.new()
	if ResourceLoader.exists(Art.MANNEQUIN):
		one.texture = load(Art.MANNEQUIN)
		var s := 240.0 / one.texture.get_height()
		one.scale = Vector2(s, s)
		one.centered = false
		one.offset = Vector2(-one.texture.get_width() * 0.5, -one.texture.get_height())
	one.position = Vector2(x, ground_y)
	one.material = Art.unshaded()
	one.modulate = Color(0.9, 0.82, 0.8)
	add_child(one)

func _onward() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140, 400)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(3660, ground_y - 200)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and Game.flags.get("parry", false):
			Game.ask_travel("nursery", "from_salt")
	)
	add_child(area)

func _process(_delta: float) -> void:
	if player_near(1900, 2500) and scene and not scene.broken:
		whisper("hint_parry", Vector2(2100, ground_y - 340.0), "Keep the lantern lit and raise the cloak. Catch the line. Do not answer it.")
