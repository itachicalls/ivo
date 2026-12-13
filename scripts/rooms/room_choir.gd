class_name ChoirRoom
extends SomnaRoom

# The Drowned Choir. Three windows of the lamp verse, lit from behind, and the
# Chorister singing over them. Two of the windows are lies. One is a person.
# Put out a lie and the song gets louder. Put out both and it sings true.
# Put out the person and the song simply ends, and something is gone.

const PERCH := 300.0
const HIGH := 500.0

var panes: Array[SongPane] = []
var chorister: Chorister
var gold: PerchRing
var door: Sprite2D
var over := false

func compose() -> void:
	room_id = "choir"
	room_size = Vector2(3700, 1500)
	ground_y = 1160
	var g := ground_y
	spawns = {
		"default": Vector2(220, g),
		"from_loft": Vector2(220, g),
		"from_weir": Vector2(3420, g - HIGH),
	}
	tour = [Vector2(560, g), Vector2(860, g), Vector2(2700, g), Vector2(3180, g), Vector2(3600, g)]
	view_zoom = 0.86
	view_lift = 60.0
	over = bool(Game.flags.get("aviary_sung", false))
	grade(Color(0.56, 0.62, 0.78))
	sky(Art.SKY_AVIARY)
	backdrop(Art.AVIARY_CHOIR, 0.4, 0.62, -10, 1500.0)
	haze(0.62, g - 40.0, 0.36, 6.0, -6, 520.0, Color(0.72, 0.95, 0.95))
	pillar(140, 1100.0)
	pillar(1000, 1040.0, true)
	# The broken column ends under the perch; leave clean sky behind the masks.
	pillar(2000, 605.0, false, -4, Color(0.5, 0.58, 0.68), g - PERCH + 40.0)
	pillar(2620, 1040.0, true)
	pillar(3560, 1100.0)
	ground(-200, 1100, "aviary")
	ground(2500, 3900, "aviary")
	water(1100, 2500)
	checkpoint(200)
	cage(1380, g - 980.0, 0.06, 5.2)
	cage(1880, g - 980.0, 0.08, 4.6)
	cage(2300, g - 980.0, 0.06, 5.6)
	ledge(Art.LEDGE_AVIARY, 2000, g - PERCH, 320.0, true, 0.1)
	ledge(Art.LEDGE_AVIARY, 3050, g - 190.0, 300.0, true, 0.1)
	ledge(Art.LEDGE_AVIARY, 3420, g - HIGH, 380.0, true, 0.1)
	_pane("lamp", Art.PANE_LAMP, Vector2(560, g), "The fruit are tombs for nightmares.")
	_pane("name", Art.PANE_NAME, Vector2(2000, g - PERCH), "Sleep, Starling. I will keep the lamps.")
	_pane("keeper", Art.PANE_KEEPER, Vector2(3050, g - 190.0), "A keeper only tends. A keeper never asks.")
	chorister = Chorister.new()
	chorister.position = Vector2(2000, g - PERCH - 400.0)
	chorister.sung = over
	add_child(chorister)
	gold = ring(2900, g - 1000.0, 430.0, 0.8)
	door = prop(Art.WEIR_DOOR_OPEN if over else Art.WEIR_DOOR, Vector2(3500, g - HIGH - 140.0), 300, 3)
	door.modulate = Color(0.82, 0.88, 0.94)
	lamp(Vector2(3500, g - HIGH - 150.0), Color("58e0c8"), 0.45, 320.0)
	lamp(Vector2(560, g - 200.0), Color("ffc27a"), 0.3, 420.0)
	lamp(Vector2(3050, g - 380.0), Color("ffc27a"), 0.3, 420.0)
	glints([Vector2(1380, g - 120.0), Vector2(2300, g - 120.0), Vector2(2900, g - 300.0)])
	exit_to(Rect2(-20, g - 500.0, 120, 620), "loft", "from_choir")
	_high_door()
	aviary_foreground(-218.0)
	fireflies(Color(1.2, 1.3, 1.5, 0.8), 0.8)

func _pane(kind: String, art: String, at: Vector2, line: String) -> void:
	var pane := SongPane.new()
	pane.kind = kind
	pane.art_path = art
	pane.line = line
	pane.position = at
	if over:
		var lost: bool = Game.flags.get("aviary_name_lost", false)
		pane.dark = lost or kind != "name"
	add_child(pane)
	pane.went_dark.connect(_on_dark)
	panes.append(pane)

# The door to the weir stair opens only once the song is over.
func _high_door() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(120, 260)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(3560, ground_y - HIGH - 130.0)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and over:
			Game.ask_travel("weir", "from_choir")
	)
	add_child(area)

func _dark(kind: String) -> bool:
	for pane in panes:
		if pane.kind == kind:
			return pane.dark
	return false

func _on_dark(pane: SongPane) -> void:
	if over:
		return
	if pane.kind == "name":
		_end(false)
	elif _dark("lamp") and _dark("keeper"):
		_end(true)
	else:
		chorister.provoke()

func _end(true_verse: bool) -> void:
	if over:
		return
	over = true
	AudioBed.hush(5.0)
	chorister.hush()
	if true_verse:
		Game.set_flag("aviary_true")
	else:
		Game.set_flag("aviary_name_lost")
		for pane in panes:
			pane.put_out(true)
	Game.set_flag("aviary_sung")
	Game.set_flag("pendulum")
	var d := Game.director as Director
	if d != null:
		d.open(true)
		d.look(chorister.global_position + Vector2(0, -145 if true_verse else 200), 1.22 if true_verse else 1.8, 1.55)
		d.gesture(0.58 if true_verse else -0.8)
		await d.wait(1.8)
		if true_verse:
			await d.panels([{"art": Art.PANEL_FIELD, "lines": [
				"A mother lay down, and would not wake.",
				"Her griefs hang in glass. They have learned to breathe.",
				"And one of them is not a grief. One of them is a—",
				"#The water closes over the last word.",
			], "start": Vector2(0.52, 0.45), "from": 1.56, "to": 1.0, "move": 16.0,
				"quiet": 0.62, "silence_on": 3, "sound": "thaw"}])
		else:
			AudioBed.stillness = 1.0
			await d.wait(0.9)
			await d.say(chorister.global_position + Vector2(0, -620), PackedStringArray(["#A name goes out of the song."]))
			AudioBed.stillness = 0.0
		if not is_inside_tree():
			return
		d.look(gold.grip_point(), 1.27, 1.12)
		await d.wait(0.96)
		AudioBed.play("ring_catch")
		Fx.ring(self, gold.grip_point(), 300.0, Color(1.6, 1.3, 0.7, 0.9), 0.8)
		await d.wait(0.98)
		d.look_back()
		await d.wait(0.8)
		d.close()
	if door and ResourceLoader.exists(Art.WEIR_DOOR_OPEN):
		door.texture = load(Art.WEIR_DOOR_OPEN)
		AudioBed.play_at("door", door.global_position)
	AudioBed.set_room("choir")

func _process(_delta: float) -> void:
	var g := ground_y
	if not over and player_near(360, 760):
		whisper("hint_pane", Vector2(560, g - 420.0), "Light held on a window puts its line out of the song. It does not come back.")
	if over and player_near(2560, 3200):
		whisper("hint_ring", Vector2(2900, g - 380.0), "Leap near a ring of gold. The lantern will catch it. Leap again to let go.")
