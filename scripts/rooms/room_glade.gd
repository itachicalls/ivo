class_name GladeRoom
extends SomnaRoom

var home_bough: ShaderMaterial

func compose() -> void:
	room_id = "glade"
	room_size = Vector2(6000, 1280)
	ground_y = 1000
	var g := ground_y
	spawns = {
		"default": Vector2(240, g),
		"from_descent": Vector2(240, g),
		"from_tombs": Vector2(5720, g),
	}
	tour = [Vector2(520, g), Vector2(1250, g), Vector2(1680, 850), Vector2(2260, g), Vector2(3200, g), Vector2(4400, g), Vector2(5150, 830)]
	grade(Color(0.58, 0.6, 0.82))
	sky(Art.SKY)
	backdrop(Art.GLADE, 0.26, 0.62, -10, 1500.0)
	haze(0.62, g - 90.0, 0.42, -9.0, -6)
	tree(380, 700.0)
	tree(1020, 800.0, true)
	tree(1700, 620.0, false, 0.55, 850.0)
	tree(4120, 760.0, true)
	tree(4700, 680.0)
	tree(5150, 600.0, true, 0.55, 830.0)
	home_bough = tree(5680, 740.0)
	ground(1450, 1900, "orchard", 850.0, 3)
	ground(4900, 5400, "orchard", 830.0, 3)
	ground(-200, 2500)
	ground(3060, 3400)
	ground(3980, 6200)
	pit_mist(2500, 3980)
	wickling(720, -1.0, 200.0)
	wickling(1180, -1.0, 160.0)
	glints([Vector2(1580, 760), Vector2(1680, 730), Vector2(1780, 760)])
	chime(1680, 610, 420.0)
	bramble(2120, -1.0, 4)
	checkpoint(2330)
	# Each vine's swing rises onto the cliff at either side. The gap itself is
	# wider than a leap, so the line is the only way across.
	_vine(2810, 466, 534.0, 0.82)
	_vine(3670, 420, 616.0, 0.82)
	glints([Vector2(2960, 800), Vector2(3200, 880), Vector2(3620, 800)])
	wickling(4260, -1.0, 180.0)
	beetle(4380, -1.0, 160.0)
	husk(1680, 560.0)
	wickling(4580, -1.0, 180.0)
	chime(5150, 590, 420.0)
	glints([Vector2(5060, 740), Vector2(5240, 740), Vector2(5150, 490)])
	bramble(5560, -1.0, 3)
	# A page of the bedtime story, on a root over the far mound. The moths, or the chime, reach it.
	ledge(Art.LEDGE_ROOT, 5330, 490.0, 230.0)
	page("orchard", Vector2(5330, 486.0))
	exit_to(Rect2(-20, g - 500.0, 120, 620), "descent", "from_glade")
	exit_to(Rect2(5880, g - 500.0, 160, 620), "tombs", "from_glade")
	foreground()
	fireflies(Color(1.2, 1.6, 1.3, 0.85))

func _vine(x: float, y: float, rope: float, arc: float) -> void:
	var vine := SwingVine.new()
	vine.position = Vector2(x, y)
	vine.length = rope
	vine.reach = arc
	add_child(vine)

func _process(_delta: float) -> void:
	answer_cinder(home_bough)
	if player_near(1850, 2060):
		whisper("hint_thorns", Vector2(2100, ground_y - 330.0), "Hold %s on the thorns until they draw back." % InputDevice.lantern_word())
	if player_near(2200, 2520):
		whisper("hint_vine", Vector2(2460, ground_y - 360.0), "The vine swings onto the edge. Leap into it with %s. It will catch you. Leap again to let go." % InputDevice.jump_word())
