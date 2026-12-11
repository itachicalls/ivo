class_name CanopyRoom
extends SomnaRoom

# The climb to the closed eye. The three endings are acts, not a menu.

const HIGH := 1680.0

func compose() -> void:
	room_id = "canopy"
	room_size = Vector2(2400, 2200)
	ground_y = 1960
	var g := ground_y
	spawns = {
		"default": Vector2(280, g),
		"from_nursery": Vector2(280, g),
	}
	tour = [Vector2(360, g), Vector2(900, g - 420), Vector2(1500, g - HIGH)]
	view_zoom = 0.9
	view_lift = 40.0
	grade(Color(1.05, 0.95, 0.82))
	sky(Art.SKY)
	backdrop(Art.CANOPY_EYE, 0.35, 0.42, -10, 2000.0)
	haze(0.4, g - 200.0, 0.12, 6.0, -6, 500.0, Color(0.9, 0.85, 0.7))
	ground(-200, 900, "cliff")
	ledge(Art.LEDGE_ROOT, 700, g - 220, 280.0, true, 0.16)
	ledge(Art.LEDGE_ROOT, 1100, g - 460, 260.0, true, 0.16)
	ledge(Art.LEDGE_ROOT, 1500, g - 720, 280.0, true, 0.16)
	ledge(Art.LEDGE_ROOT, 1200, g - 980, 300.0, true, 0.16)
	ledge(Art.LEDGE_ROOT, 1600, g - 1240, 280.0, true, 0.16)
	ledge(Art.LEDGE_ROOT, 1500, g - HIGH, 420.0, true, 0.16)
	var eye := Interactable.new()
	eye.position = Vector2(1500, g - HIGH)
	add_child(eye)
	eye.setup("", 200, PackedStringArray(["The eye is shut. It is listening."]))
	eye.after = _choose
	lamp(Vector2(1500, g - HIGH - 180), Color("f0e2b0"), 0.55, 420.0)
	checkpoint(300)
	_turn_away()
	fireflies(Color(1.4, 1.25, 0.8, 0.7), 0.7, g - 900.0, 700.0)

func _shared_ready() -> bool:
	return Game.calmed >= 4 and Game.syllables >= 2 and bool(Game.flags.get("lend", false)) and bool(Game.flags.get("sentence", false)) and bool(Game.flags.get("quiet", false)) and bool(Game.flags.get("parry", false))

func _choose() -> void:
	if _shared_ready():
		_end_shared()
	else:
		_end_spoken()

func _end_spoken() -> void:
	if Game.flags.get("ending_spoken", false):
		return
	Game.set_flag("ending_spoken")
	var d := Game.director as Director
	if d == null:
		return
	d.panels([{"art": Art.CANOPY_EYE, "lines": [
		"#The voice comes home to the throat.",
		"#Lark.",
		"#Dawn, which none of them have seen.",
	], "drift": Vector2(0.02, -0.04)}])

func _end_shared() -> void:
	if Game.flags.get("ending_shared", false):
		return
	Game.set_flag("ending_shared")
	var d := Game.director as Director
	if d == null:
		return
	d.panels([{"art": Art.CANOPY_EYE, "lines": [
		"#The name is broken into moths.",
		"#No throat has the whole of it.",
		"#The breath goes on, and it is nobody's.",
	], "drift": Vector2(0.0, 0.04)}])

func _turn_away() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140, 420)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(40, ground_y - 200)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			_end_tended()
	)
	add_child(area)

func _end_tended() -> void:
	if Game.flags.get("ending_tended", false) or Game.flags.get("ending_spoken", false) or Game.flags.get("ending_shared", false):
		return
	Game.set_flag("ending_tended")
	var d := Game.director as Director
	if d == null:
		return
	d.panels([{"art": Art.PANEL_CRACK, "lines": [
		"#You turn before the eye opens.",
		"#The crack closes. She stays inside the glass.",
		"#She does not forgive you. She does not stop loving the smell of the story.",
	], "drift": Vector2(-0.03, 0.02)}])

func _process(_delta: float) -> void:
	var g := ground_y
	if player_near(40, 220):
		whisper("hint_tend", Vector2(160, g - 300.0), "Turn away, and the glass closes. She is not asked.")
	if player_near(1200, 1800) and global_player_high():
		whisper("hint_eye", Vector2(1500, g - HIGH - 80.0), "Listen, and the voice comes home. Or, if the world has been quieted, listen and let it go.")

func global_player_high() -> bool:
	var body := get_tree().get_first_node_in_group("player") as Node2D
	return body != null and body.global_position.y < ground_y - HIGH + 80.0
