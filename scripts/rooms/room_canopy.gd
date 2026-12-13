class_name CanopyRoom
extends SomnaRoom

# The climb to the closed eye. Roots, moving roots, a ring of gold, and Aster's attention,
# which is weather. Nothing here wants a fight. The three endings are acts, not a menu.

const HIGH := 2900.0

## The test rooms keep the stage after an ending. The game lowers the curtain and goes home.
var curtain := true
var closing := false
var gusts: Array[WindGust] = []

func compose() -> void:
	room_id = "canopy"
	room_size = Vector2(3000, 3400)
	ground_y = 3200
	var g := ground_y
	spawns = {
		"default": Vector2(280, g),
		"from_nursery": Vector2(280, g),
	}
	tour = [Vector2(420, g), Vector2(2680, g - 680.0), Vector2(900, g - 1340.0), Vector2(2760, g - 1990.0), Vector2(1500, g - HIGH)]
	view_zoom = 0.9
	view_lift = 40.0
	grade(Color(1.05, 0.95, 0.82))
	sky(Art.SKY, Color(1.25, 1.15, 1.0))
	backdrop(Art.CANOPY_ROOTS, 0.35, 0.93, -11, 3700.0)
	backdrop(Art.CANOPY_EYE_HIGH, 0.35, 2.227, -10, 1700.0)
	haze(0.4, g - 200.0, 0.12, 6.0, -6, 500.0, Color(0.9, 0.85, 0.7))
	haze(0.5, g - 1500.0, 0.1, -5.0, -6, 520.0, Color(1.0, 0.95, 0.8))
	ground(-200, 1200, "canopy")
	checkpoint(300)
	_swing(820)
	_turn_away()
	# The first rise, to the east.
	stand(Vector2(1100, g), 100.0, false)
	_root(1400, 170, 300)
	_root(1820, 340, 280)
	_root(2260, 500, 300)
	_root(2680, 680, 340)
	checkpoint(2680, false, g - 680.0)
	glints([Vector2(1610, g - 380.0), Vector2(2040, g - 540.0), Vector2(2470, g - 710.0)])
	var watcher := listenable(Art.BORROWER, Vector2(2790, g - 680.0), 118.0, _watcher_lines)
	watcher.turns = true
	# West again, through the first weather.
	_root(2260, 860, 280)
	_root(1840, 1020, 280)
	_root(1400, 1180, 300)
	_root(900, 1340, 340)
	_gust(Vector2(1800, g - 1010.0), Vector2(1400, 520), 1.0, 300.0)
	checkpoint(900, false, g - 1340.0)
	# A page, out on a root the path does not use. It asks for the second leap.
	_root(380, 1540, 260, false)
	page("canopy", Vector2(380, g - 1544.0))
	# Roots that have not decided where to be.
	var slow := drift_ledge(Art.LEDGE_CANOPY, 1400, g - 1500.0, 260.0, Vector2(150, 0), 5.0, 0.11)
	stand(Vector2(1400, g - 1500.0), 109.0, true, slow, Vector2(-150, 0))
	stand(Vector2(1400, g - 1500.0), 109.0, true, slow, Vector2(150, 0))
	_root(1960, 1650, 280)
	var lift := drift_ledge(Art.LEDGE_CANOPY, 2430, g - 1810.0, 260.0, Vector2(0, 60), 4.2, 0.11)
	stand(Vector2(2430, g - 1810.0), 109.0, true, lift, Vector2(0, 60))
	stand(Vector2(2430, g - 1810.0), 109.0, true, lift, Vector2(0, -60))
	_root(2760, 1990, 320)
	checkpoint(2760, false, g - 1990.0)
	glints([Vector2(1680, g - 1640.0), Vector2(2200, g - 1800.0), Vector2(2600, g - 2010.0)])
	# The last weather, and a ring of gold for a keeper who would rather be thrown than climb.
	_root(2400, 2150, 280)
	_root(2100, 2300, 300)
	# The chain is made fast to a root of its own.
	_root(2730, 2931, 250, false)
	var gold := ring(2730, g - 2881.0, 555.0, 0.84)
	gold.perch = Rect2(2740, g - 2060.0, 200, 130)
	_root(1640, 2470, 280)
	_root(1200, 2630, 280)
	_root(820, 2780, 300)
	_gust(Vector2(1750, g - 2360.0), Vector2(1300, 540), 1.0, 340.0)
	glints([Vector2(1870, g - 2520.0), Vector2(1420, g - 2680.0)])
	# The eye.
	_root(1160, 2880, 260)
	ledge(Art.LEDGE_CANOPY, 1560, g - HIGH, 560.0, true, 0.11)
	stand(Vector2(1560, g - HIGH), 235.0)
	var eye := Interactable.new()
	eye.position = Vector2(1560, g - HIGH)
	add_child(eye)
	eye.setup("", 200, PackedStringArray(["The eye is shut. It is listening."]))
	eye.after = _choose
	lamp(Vector2(1560, g - HIGH - 180), Color("f0e2b0"), 0.6, 520.0)
	fireflies(Color(1.4, 1.25, 0.8, 0.7), 0.8, g - 1500.0, 1700.0)

## A root to stand on. Unless told otherwise it is the next step of the climb.
func _root(x: float, high: float, wide: float, on_path: bool = true) -> void:
	ledge(Art.LEDGE_CANOPY, x, ground_y - high, wide, true, 0.11)
	if on_path:
		stand(Vector2(x, ground_y - high), wide * 0.42)

func _gust(at: Vector2, size: Vector2, way: float, strength: float) -> void:
	var one := WindGust.new()
	one.position = at
	one.size = size
	one.way = way
	one.strength = strength
	add_child(one)
	gusts.append(one)

## A swing with nobody on it, still moving.
func _swing(x: float) -> void:
	var g := ground_y
	if ResourceLoader.exists(Art.SWING):
		var tex: Texture2D = load(Art.SWING)
		var tall := 520.0
		var sprite := Sprite2D.new()
		sprite.texture = tex
		var s := tall / tex.get_height()
		sprite.scale = Vector2(s, s)
		sprite.centered = false
		sprite.offset = Vector2(-tex.get_width() * 0.5, 0)
		sprite.position = Vector2(x, g - 40.0 - tall)
		sprite.z_index = 3
		add_child(sprite)
		# The ropes continue up behind the climb. Stretch only the straight
		# braid above the flowers, leaving the seat and its swing unchanged.
		var cords := Sprite2D.new()
		cords.texture = tex
		cords.region_enabled = true
		cords.region_rect = Rect2(0, 0, tex.get_width(), tex.get_height() * 0.35)
		cords.centered = false
		cords.offset = Vector2(-tex.get_width() * 0.5, -cords.region_rect.size.y)
		cords.scale = Vector2(s, 1640.0 / cords.region_rect.size.y)
		cords.position = sprite.position + Vector2(0, 3)
		cords.z_index = -4
		cords.flip_v = true
		cords.material = Atmosphere.cutout(Color("967354", 0.82), 0.46, true, x)
		cords.material.set_shader_parameter("extent", 0.35)
		add_child(cords)
		sprite.rotation = -0.05
		var tw := create_tween().set_loops()
		tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(sprite, "rotation", 0.05, 2.3)
		tw.tween_property(sprite, "rotation", -0.05, 2.3)
	var talk := Interactable.new()
	talk.position = Vector2(x, g)
	add_child(talk)
	talk.setup("", 150, PackedStringArray([
		"A swing. The ropes go up past where you can see.",
		"It is still moving. Nobody has been on it for an age.",
	]))

func _watcher_lines() -> PackedStringArray:
	return PackedStringArray([
		"One of the small ones. It made it this far.",
		"It does not want what you have. It wants to see how it ends.",
	])

func _shared_ready() -> bool:
	return Game.calmed >= 4 and Game.syllables >= 2 and bool(Game.flags.get("lend", false)) and bool(Game.flags.get("sentence", false)) and bool(Game.flags.get("quiet", false)) and bool(Game.flags.get("parry", false))

func _choose() -> void:
	if _shared_ready():
		_end_shared()
	else:
		_end_spoken()

func _end_spoken() -> void:
	_finale("spoken", [
		{"art": Art.PANEL_VOICE, "lines": [
			"#The voice comes home to the throat.",
			"#Lark.",
		], "start": Vector2(0.31, 0.56), "focus": Vector2(0.62, 0.4), "from": 1.46, "to": 1.23,
			"sound": "birth", "quiet": 0.52, "silence_on": 1, "prelude": 1.2},
		{"art": Art.PANEL_DAWN, "lines": [
			"#Dawn, which none of them have seen.",
			"#It comes as a kindness. The lamps go out one at a time.",
		], "start": Vector2(0.69, 0.48), "from": 1.52, "to": 1.0, "move": 9.0, "cut": 1.75, "prelude": 2.0},
		{"art": Art.PANEL_CHILDREN, "lines": [
			"#Two children, in a field with no lamps in it.",
			"#The coat is folded on the grass. No sound of wings.",
			"#One of them was a word. Now there is the rest to learn.",
		], "from": 1.04, "to": 1.04, "quiet": 1.0, "cut": 1.6, "prelude": 2.45, "hold": 3.85},
	])

func _end_shared() -> void:
	_finale("shared", [
		{"art": Art.PANEL_MOTHS, "lines": [
			"#The name is broken into moths.",
		], "start": Vector2(0.24, 0.36), "from": 1.85, "to": 1.0, "sound": "flutter", "cut": 0.42},
		{"art": Art.PANEL_RAIN, "lines": [
			"#No throat has the whole of it.",
			"#She opens only her eyes. Light rains.",
		], "start": Vector2(0.57, 0.25), "focus": Vector2(0.52, 0.56), "from": 1.6, "to": 1.12,
			"light": 0.42, "move": 10.0, "sound": "thaw", "cue": 1.6},
		{"art": Art.PANEL_DOOR, "lines": [
			"#The breath goes on, and it is nobody's.",
			"#The coat is on the hook. The door is open onto real air.",
		], "start": Vector2(0.33, 0.5), "focus": Vector2(0.61, 0.55), "from": 1.44, "to": 1.1,
			"sound": "door", "quiet": 0.48, "move": 11.0, "cut": 1.55, "prelude": 1.9},
	])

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
	_finale("tended", [
		{"art": Art.PANEL_CRACK, "lines": [
			"#You turn before the eye opens.",
		], "start": Vector2(0.51, 0.54), "from": 1.94, "to": 1.15, "light": -0.62, "quiet": 0.88},
		{"art": Art.PANEL_GLASS, "lines": [
			"#The crack closes. She stays inside the glass.",
			"#She does not forgive you. She does not stop loving the smell of the story.",
		], "focus": Vector2(0.46, 0.44), "from": 1.06, "to": 1.73, "sound": "freeze",
			"move": 11.0, "quiet": 0.65, "silence_on": 1},
		{"art": Art.PANEL_KEEPER, "lines": [
			"#The lamps are lit. Every one of them.",
			"#A keeper tends. A keeper does not ask.",
		], "start": Vector2(0.43, 0.62), "from": 1.6, "to": 1.0, "move": 12.5,
			"cut": 0.26, "sound": "bell", "silence_on": 1},
	])

## An ending, played out: the light, the paintings, the names, and then home to the title.
func _finale(which: String, shots: Array) -> void:
	if closing:
		return
	closing = true
	var d := Game.director as Director
	if d == null:
		closing = false
		return
	d.open()
	var summit := Vector2(1560, ground_y - HIGH)
	match which:
		"tended":
			d.look(Vector2(460, ground_y - 160), 2.04, 1.62)
			d.gesture(-0.9)
			AudioBed.play("coat")
			AudioBed.stillness = 0.86
			await d.wait(2.18)
		"spoken":
			d.look(summit + Vector2(132, -219), 1.62, 1.88)
			d.gesture(1.0)
			AudioBed.stillness = 0.75
			await d.wait(1.75)
			AudioBed.play("bell", -6.0, 0.6)
			d.gesture(-0.42)
			await d.wait(0.86)
		"shared":
			d.look(summit + Vector2(156, -243), 1.35, 2.24)
			d.gesture(1.0)
			await d.wait(1.04)
			Fx.moths(self, Game.lantern_position, 7, Color(1.3, 1.16, 0.8))
			await d.wait(1.5)
	await d.panels(shots)
	Game.set_flag("ending_" + which)
	if curtain:
		SaveGame.note_ending(which)
		Game.set_checkpoint("conservatory", Vector2(420, 980))
	await d.credits(curtain)
	d.close()
	closing = false
	if not curtain or not is_inside_tree():
		return
	Game.travel_requested.emit("__title", "")

func _process(_delta: float) -> void:
	var g := ground_y
	if player_near(40, 220) and _keeper_low():
		whisper("hint_tend", Vector2(160, g - 300.0), "Turn away, and the glass closes. She is not asked.")
	if player_near(1200, 1900) and global_player_high():
		whisper("hint_eye", Vector2(1560, g - HIGH - 80.0), "Listen, and the voice comes home. Or, if the world has been quieted, listen and let it go.")
	if player_near(2200, 2900) and _keeper_between(700.0, 1100.0):
		whisper("hint_gust", Vector2(2300, g - 1080.0), "Her attention is weather. Hold %s and the cloak sheds it. Leap in the lull." % InputDevice.guard_word())

func _keeper_low() -> bool:
	var body := get_tree().get_first_node_in_group("player") as Node2D
	return body != null and body.global_position.y > ground_y - 300.0

func _keeper_between(low: float, high: float) -> bool:
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if body == null:
		return false
	var up := ground_y - body.global_position.y
	return up > low and up < high

func global_player_high() -> bool:
	var body := get_tree().get_first_node_in_group("player") as Node2D
	return body != null and body.global_position.y < ground_y - HIGH + 80.0
