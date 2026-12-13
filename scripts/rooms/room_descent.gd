class_name DescentRoom
extends SomnaRoom

var home_bough: ShaderMaterial

func compose() -> void:
	room_id = "descent"
	room_size = Vector2(5600, 1280)
	ground_y = 1000
	var g := ground_y
	spawns = {
		"default": Vector2(260, g),
		"from_conservatory": Vector2(260, g),
		"from_glade": Vector2(5320, g),
	}
	tour = [Vector2(620, g), Vector2(1440, g), Vector2(1940, g), Vector2(2900, g), Vector2(3700, 840), Vector2(4150, 880), Vector2(4950, g)]
	grade(Color(0.62, 0.6, 0.82))
	sky(Art.SKY)
	backdrop(Art.DESCENT, 0.34, 0.62, -10, 1350.0)
	haze(0.62, g - 90.0, 0.42, 10.0, -6)
	tree(430, 760.0)
	home_bough = tree(1180, 660.0, true)
	tree(2760, 720.0)
	tree(3300, 640.0, true)
	tree(4720, 780.0)
	tree(5280, 680.0, true)
	ground(3480, 3900, "orchard", 840.0, 3)
	ground(-200, 1500)
	ground(2380, 3900)
	ground(4400, 5800)
	pit_mist(1500, 2380)
	pit_mist(3900, 4400)
	memory_span(Art.SPAN, Art.SPAN_SKETCH, 1690, 2190, g, false)
	ledge(Art.LEDGE_ROOT, 800, g - 170.0, 230.0)
	glints([Vector2(760, g - 250.0), Vector2(840, g - 250.0), Vector2(1940, g - 150.0)])
	chime(1130, g - 215.0, 420.0)
	checkpoint(2560)
	wickling(3080, -1.0, 200.0)
	beetle(980, -1.0, 160.0)
	husk(2760, g - 340.0)
	glints([Vector2(3620, 750), Vector2(3760, 750)])
	ledge(Art.LEDGE_ROOT, 4150, 880, 250.0)
	chime(4150, 640, 460.0)
	glints([Vector2(4150, 540)])
	wickling(4860, -1.0, 150.0)
	wickling(5140, -1.0, 150.0)
	exit_to(Rect2(-20, g - 500.0, 120, 620), "conservatory", "from_descent")
	exit_to(Rect2(5480, g - 500.0, 160, 620), "glade", "from_descent")
	foreground()
	fireflies()

func _process(_delta: float) -> void:
	answer_cinder(home_bough)
	if player_near(1250, 1480):
		whisper("hint_leap", Vector2(1400, ground_y - 330.0), "Leap with %s, and hold it. The cloak carries you across." % InputDevice.jump_word())
	if player_near(880, 1080):
		whisper("hint_strike", Vector2(1130, ground_y - 400.0), "Press %s. This fruit rings." % InputDevice.strike_word())
	if player_near(820, 1140):
		whisper("hint_armour", Vector2(980, ground_y - 280.0), "Armour. The cloak turns it over, or come down on it from above.")
	if player_near(2420, 2620):
		whisper("hint_hold", Vector2(2620, ground_y - 330.0), "Hold %s. The light changes what it touches." % InputDevice.lantern_word())
	if player_near(2650, 2900):
		whisper("hint_light", Vector2(2900, ground_y - 330.0), "Hold %s on them. Light quiets them." % InputDevice.lantern_word())
	if player_near(3000, 3280):
		whisper("hint_guard", Vector2(3120, ground_y - 340.0), "Hold %s. The cloak catches a blow. %s throws a shard of light." % [InputDevice.guard_word(), InputDevice.throw_word()])
