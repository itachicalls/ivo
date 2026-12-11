class_name NurseryRoom
extends SomnaRoom

# Earlier daughters. They borrow a verb. One of them only wants somewhere to stand.

var path: StaticBody2D
var path_art: Sprite2D
var draft: Interactable

func compose() -> void:
	room_id = "nursery"
	room_size = Vector2(3600, 1200)
	ground_y = 920
	var g := ground_y
	spawns = {
		"default": Vector2(240, g),
		"from_salt": Vector2(240, g),
		"from_canopy": Vector2(3300, g),
	}
	tour = [Vector2(400, g), Vector2(1200, g), Vector2(2800, g), Vector2(3200, g)]
	grade(Color(0.9, 0.82, 0.78))
	sky(Art.SKY)
	backdrop(Art.NURSERY_ROOM, 0.5, 0.64, -10, 1200.0)
	haze(0.6, g - 20.0, 0.16, 2.0, -6, 280.0, Color(0.85, 0.7, 0.75))
	ground(-200, 1600, "stone")
	ground(2500, 3800, "stone")
	_borrower(1100)
	_path(1560)
	draft = Interactable.new()
	draft.position = Vector2(2860, g)
	add_child(draft)
	draft.setup(Art.DRAFT, 220, PackedStringArray())
	draft.turns = true
	draft.source = _draft_lines
	lamp(Vector2(2860, g - 260), Color("f0d0a0"), 0.35, 300.0)
	checkpoint(400)
	exit_to(Rect2(-40, g - 400, 120, 500), "salt", "from_nursery")
	_onward()
	fireflies(Color(1.3, 1.1, 0.8, 0.5), 0.45)

func _borrower(x: float) -> void:
	var one := Interactable.new()
	one.position = Vector2(x, ground_y)
	add_child(one)
	one.setup(Art.BORROWER, 150, PackedStringArray([
		"It takes the second leap.",
		"For a while, the air will not hold you. The road will.",
	]))
	one.turns = true
	one.after = _borrow

func _borrow() -> void:
	if Game.flags.get("lent_burst", false):
		return
	Game.set_flag("lent_burst")
	Game.set_flag("lend")
	_show_path()
	AudioBed.play("span")

func _path(x: float) -> void:
	path = StaticBody2D.new()
	path.collision_layer = 0
	path.collision_mask = 0
	path.position = Vector2(x, ground_y - 6.0)
	path.add_to_group("lent_path")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(980, 20)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(490, 10)
	col.one_way_collision = true
	path.add_child(col)
	add_child(path)
	path_art = Sprite2D.new()
	if ResourceLoader.exists(Art.INK_STROKE):
		path_art.texture = load(Art.INK_STROKE)
		var s := 980.0 / path_art.texture.get_width()
		path_art.scale = Vector2(s, s * 0.4)
		path_art.position = Vector2(x + 490, ground_y + 10.0)
		path_art.material = Art.unshaded()
		path_art.modulate = Color(1.1, 0.95, 0.75, 0.0)
		add_child(path_art)
	if Game.flags.get("lend", false):
		_show_path()

func _show_path() -> void:
	if path:
		path.collision_layer = 1
	if path_art:
		path_art.modulate.a = 0.9

func _draft_lines() -> PackedStringArray:
	if not Game.flags.get("cinder_kind", false):
		Game.set_flag("cinder_kind")
	return PackedStringArray([
		"Why was she allowed to finish.",
		"There is no answer that will do.",
		"Leave me the road. I will stand where I choose.",
	])

func _onward() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140, 400)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(3480, ground_y - 200)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and Game.flags.get("lend", false):
			Game.ask_travel("canopy", "from_nursery")
	)
	add_child(area)

func _process(_delta: float) -> void:
	if player_near(900, 1400) and not Game.flags.get("lend", false):
		whisper("hint_lend", Vector2(1100, ground_y - 280.0), "Listen. What you lend is gone until the room is done. That is the point.")
