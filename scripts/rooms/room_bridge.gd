class_name BridgeRoom
extends SomnaRoom

var seeds: Array[LightSeed] = []
var home_bough: ShaderMaterial

func compose() -> void:
	room_id = "bridge"
	room_size = Vector2(5000, 1280)
	ground_y = 1000
	var g := ground_y
	spawns = {
		"default": Vector2(280, g),
		"from_tombs": Vector2(280, g),
		"from_pear": Vector2(4720, g),
	}
	tour = [Vector2(560, g), Vector2(1880, g), Vector2(2960, g), Vector2(4420, g)]
	grade(Color(0.6, 0.57, 0.82))
	sky(Art.SKY)
	backdrop(Art.BRIDGE, 0.34, 0.6, -10)
	haze(0.6, g + 60.0, 0.5, 14.0, -6, 620.0)
	tree(300, 700.0)
	home_bough = tree(4560, 760.0, true)
	ground(-200, 820, "cliff")
	ground(1790, 1970, "cliff")
	ground(2870, 3050, "cliff")
	ground(4100, 5200, "cliff")
	pit_mist(820, 1790)
	pit_mist(1970, 2870)
	pit_mist(3050, 4100)
	var span_a := memory_span(Art.SPAN, Art.SPAN_SKETCH, 980, 1680, g, true)
	var span_b := memory_span(Art.SPAN, Art.SPAN_SKETCH, 2080, 2760, g, true)
	var span_c := memory_span(Art.SPAN, Art.SPAN_SKETCH, 3160, 3920, g, true)
	_seed(Vector2(690, g), span_a)
	_seed(Vector2(1880, g), span_b)
	_seed(Vector2(2960, g), span_c)
	checkpoint(360)
	chime(1330, g - 215.0, 520.0)
	chime(3540, g - 215.0, 520.0)
	glints([Vector2(1150, g - 130.0), Vector2(1510, g - 130.0), Vector2(2420, g - 160.0), Vector2(3350, g - 130.0), Vector2(3730, g - 130.0)])
	wickling(4480, -1.0, 150.0)
	beetle(520, -1.0, 120.0)
	husk(340, 660.0)
	exit_to(Rect2(-20, g - 500.0, 120, 620), "tombs", "from_bridge")
	exit_to(Rect2(4880, g - 500.0, 160, 620), "pear", "from_bridge")
	foreground()
	fireflies(Color(1.6, 1.2, 0.8, 0.8), 0.7)

func _seed(at: Vector2, span: MemorySurface) -> void:
	var seed := LightSeed.new()
	seed.position = at
	add_child(seed)
	seed.targets = [span]
	seeds.append(seed)

func _process(_delta: float) -> void:
	answer_cinder(home_bough)
	# Coming home, the seeds are on the far side of every gap. They burn on
	# their own once Cinder exists, or there would be no walk back at all.
	var home: bool = bool(Game.flags.get("cinder_following", false))
	for seed in seeds:
		seed.kept = home
	if not home and player_near(480, 760):
		whisper("hint_bridge", Vector2(690, ground_y - 330.0), "Hold %s on a seed, then leave it burning behind you." % InputDevice.lantern_word())
