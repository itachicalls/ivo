class_name PearRoom
extends SomnaRoom

func compose() -> void:
	room_id = "pear"
	room_size = Vector2(3600, 1280)
	ground_y = 1000
	var g := ground_y
	spawns = {
		"default": Vector2(280, g),
		"from_bridge": Vector2(280, g),
	}
	tour = [Vector2(620, g), Vector2(1330, g - 170.0), Vector2(1800, g), Vector2(2900, g)]
	grade(Color(0.56, 0.53, 0.78))
	sky(Art.SKY)
	backdrop(Art.PEAR_ROOM, 0.45, 0.62, -10)
	haze(0.66, g - 90.0, 0.4, 9.0, -6)
	tree(230, 700.0)
	tree(3380, 760.0, true)
	ground(-200, 3800)
	checkpoint(380)
	var pear := MourningPear.new()
	pear.position = Vector2(1800, g)
	add_child(pear)
	ledge(Art.LEDGE_ROOT, 1330, g - 170.0, 240.0)
	ledge(Art.LEDGE_ROOT, 1520, g - 360.0, 220.0)
	ledge(Art.LEDGE_ROOT, 2270, g - 170.0, 240.0)
	ledge(Art.LEDGE_ROOT, 2080, g - 360.0, 220.0)
	var mirrors: Array[GlassMirror] = []
	for at: Vector2 in [Vector2(560, g - 200.0), Vector2(1800, g - 585.0), Vector2(3040, g - 200.0)]:
		var mirror := GlassMirror.new()
		mirror.position = at
		add_child(mirror)
		mirrors.append(mirror)
	pear.bind(mirrors)
	chime(900, g - 215.0, 460.0)
	chime(2700, g - 215.0, 460.0)
	exit_to(Rect2(-20, g - 500.0, 120, 620), "bridge", "from_pear")
	foreground()
	fireflies(Color(1.7, 1.1, 0.6, 0.85))

func _process(_delta: float) -> void:
	if player_near(480, 900):
		whisper("hint_mirrors", Vector2(760, ground_y - 360.0), "She is not a foe. Hold %s on each mirror." % InputDevice.lantern_word())
