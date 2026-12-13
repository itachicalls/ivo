class_name NurseryRoom
extends SomnaRoom

# Earlier daughters. The small ones borrow the glow. One of them asks for the second leap,
# and a road of milk and ink crosses the dark while it is lent. On the far bank the Draft
# is waiting, and she is not a foe either.

const ROAD_FROM := 1680.0
const ROAD_WIDE := 1540.0

var path: StaticBody2D
var path_art: Array[Sprite2D] = []
var draft: DraftDaughter

func compose() -> void:
	room_id = "nursery"
	room_size = Vector2(5400, 1300)
	ground_y = 980
	var g := ground_y
	spawns = {
		"default": Vector2(240, g),
		"from_salt": Vector2(240, g),
		"from_canopy": Vector2(5080, g),
	}
	tour = [Vector2(400, g), Vector2(1100, g), Vector2(1440, g - 360.0), Vector2(3500, g), Vector2(4150, g), Vector2(4860, g)]
	grade(Color(0.9, 0.82, 0.78))
	sky(Art.SKY)
	backdrop(Art.NURSERY_ROOM, 0.27, 0.57, -10, 1660.0)
	view_top = ground_y + 26.0 - 0.62 * 1500.0 + 4.0
	haze(0.6, g - 20.0, 0.16, 2.0, -6, 280.0, Color(0.85, 0.7, 0.75))
	ground(-200, 1700, "nursery")
	ground(3200, 5600, "nursery")
	pit_mist(1700, 3200)
	# The near bank: what was made for her, the small ones, and the one who asks.
	checkpoint(400)
	var crib := listenable(Art.CRIB, Vector2(660, g), 250.0, _crib_lines, 8.0)
	crib.freeze()
	if crib.art:
		var mobile := ShaderMaterial.new()
		mobile.shader = preload("res://shaders/paper_mobile.gdshader")
		crib.art.material = mobile
	lamp(Vector2(660, g - 230.0), Color("f0d0a0"), 0.35, 300.0)
	_small(980, 190.0)
	ledge(Art.LEDGE_NURSERY, 1180, g - 180.0, 240.0, true, 0.04)
	ledge(Art.LEDGE_NURSERY, 1440, g - 360.0, 250.0, true, 0.04)
	page("nursery", Vector2(1440, g - 364.0))
	# The leaps this room asks for. Both are made without the second leap, since it may be lent.
	stand(Vector2(1120, g), 60.0, false)
	stand(Vector2(1180, g - 180.0), 100.0)
	stand(Vector2(1440, g - 360.0), 105.0)
	_asker(1570)
	_path(ROAD_FROM)
	# The far bank.
	checkpoint(3360)
	draft = DraftDaughter.new()
	draft.position = Vector2(4150, g)
	add_child(draft)
	lamp(Vector2(4150, g - 320.0), Color("f0d0a0"), 0.4, 460.0)
	var horse := listenable(Art.ROCKING_HORSE, Vector2(4880, g), 190.0, _horse_lines, 8.0)
	horse.freeze()
	lamp(Vector2(4880, g - 200.0), Color("f0d0a0"), 0.3, 280.0)
	exit_to(Rect2(-40, g - 400, 120, 500), "salt", "from_nursery")
	gate_to(5260, "canopy", "from_nursery", _door_open, 400.0)
	fireflies(Color(1.3, 1.1, 0.8, 0.5), 0.45)

func _door_open() -> bool:
	return bool(Game.flags.get("lend", false)) and bool(Game.flags.get("draft_done", false))

## A small prototype that wants the glow and runs off with it.
func _small(x: float, roam: float) -> void:
	var one := Borrower.new()
	one.position = Vector2(x, ground_y)
	one.span = roam
	add_child(one)

## The one that stands still and asks for the second leap.
func _asker(x: float) -> void:
	var one := Interactable.new()
	one.position = Vector2(x, ground_y)
	add_child(one)
	one.setup(Art.BORROWER, 150, PackedStringArray([
		"It takes the second leap.",
		"For a while, the air will not hold you. The road will.",
	]))
	one.turns = true
	one.after = _borrow
	lamp(Vector2(x, ground_y - 170.0), Color("f0d0a0"), 0.3, 240.0)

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
	shape.size = Vector2(ROAD_WIDE, 20)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(ROAD_WIDE * 0.5, 10)
	col.one_way_collision = true
	path.add_child(col)
	add_child(path)
	if ResourceLoader.exists(Art.INK_STROKE):
		var tex: Texture2D = load(Art.INK_STROKE)
		var each := ROAD_WIDE / 3.0
		for i in 3:
			var stroke := Sprite2D.new()
			stroke.texture = tex
			var s := (each + 90.0) / tex.get_width()
			stroke.scale = Vector2(s * (-1.0 if i == 1 else 1.0), s * 0.5)
			stroke.position = Vector2(x + each * (float(i) + 0.5), ground_y + 12.0)
			stroke.z_index = 4
			stroke.material = Art.unshaded()
			stroke.modulate = Color(1.15, 1.0, 0.8, 0.0)
			add_child(stroke)
			path_art.append(stroke)
	if Game.flags.get("lend", false):
		_show_path()

func _show_path() -> void:
	if path:
		path.collision_layer = 1
	for i in path_art.size():
		var stroke := path_art[i]
		var tw := create_tween()
		tw.tween_interval(0.25 * float(i))
		tw.tween_property(stroke, "modulate:a", 0.92, 0.6)

func _crib_lines() -> PackedStringArray:
	return PackedStringArray([
		"A crib. The mobile is moths, cut from a page.",
		"It was wound once. It is still turning.",
	])

func _horse_lines() -> PackedStringArray:
	return PackedStringArray([
		"A horse with no face yet.",
		"Someone put the brush down at evening, and it is still evening.",
	])

func _process(_delta: float) -> void:
	var g := ground_y
	if player_near(1250, 1660) and not Game.flags.get("lend", false):
		whisper("hint_lend", Vector2(1480, g - 300.0), "Listen. What you lend is gone until the room is done. That is the point.")
	if draft and not draft.done and player_near(3420, 3900):
		whisper("hint_draft", Vector2(3760, g - 380.0), "She is not a foe either. Hold %s when she reaches for you, then hold %s on her." % [InputDevice.guard_word(), InputDevice.lantern_word()])
