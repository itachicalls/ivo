class_name NaveRoom
extends SomnaRoom

# The Flooded Nave: a tall shaft of chapel with the water risen to its first
# gallery. The way on is up. Ledges where the choir stood, one drowned bell
# that will not sink, and the organ gallery at the top.

const GALLERY := 620.0

var hour_bell: DrownedBell
var perch: Interactable

func compose() -> void:
	room_id = "nave"
	room_size = Vector2(2600, 2400)
	ground_y = 2160
	var g := ground_y
	spawns = {
		"default": Vector2(260, g),
		"from_weir": Vector2(260, g),
		"from_loft": Vector2(2360, GALLERY),
	}
	tour = [Vector2(560, g), Vector2(1400, 1840), Vector2(1380, 1510), Vector2(1000, 1340), Vector2(330, 860), Vector2(1180, 620), Vector2(2140, GALLERY)]
	grade(Color(0.5, 0.66, 0.76))
	sky(Art.SKY_AVIARY)
	# One tall painting of the shaft, hung so its floor is the water and its vault is above the gallery.
	backdrop(Art.AVIARY_NAVE, 0.5, 0.8503, -10, 3100.0)
	haze(0.6, g - 60.0, 0.4, 7.0, -6, 560.0, Color(0.72, 0.95, 0.95))
	haze(0.7, 1300.0, 0.2, -6.0, -6, 620.0, Color(0.72, 0.95, 0.95))
	haze(0.8, 560.0, 0.16, 5.0, -6, 560.0, Color(0.72, 0.95, 0.95))
	pillar(300, 1100.0)
	pillar(700, 1000.0, true)
	ground(-200, 820, "aviary")
	water(820, 2800)
	# The organ gallery: a block of the old masonry, standing clear of the water.
	ground(1900, 2800, "aviary", GALLERY, 3, 430.0)
	checkpoint(420)
	# The climb, right and then back to the left.
	_step(1040, 2000, 300.0)
	_step(1400, 1840, 300.0)
	_step(1760, 1680, 320.0)
	_step(1380, 1510, 300.0)
	_step(1000, 1340, 300.0)
	hour_bell = bell(640, 1160, Vector2(0, -24), 5.2)
	# A ledge under the bell, so a missed blow costs one climb and not the whole nave.
	_step(600, 1520, 340.0)
	_step(330, 860, 440.0)
	checkpoint(250, false, 860)
	perch = candle_cage(430, PackedStringArray(["A perch worn smooth by one bird. It sat here every hour and was never let out."]), 150.0, 860.0)
	_step(760, 720, 300.0)
	_step(1180, 620, 300.0)
	_step(1580, 600, 300.0)
	glints([Vector2(1220, 1930), Vector2(1580, 1770), Vector2(1560, 1600), Vector2(1190, 1430), Vector2(640, 1010), Vector2(640, 940), Vector2(960, 590), Vector2(1380, 500), Vector2(1760, 500)])
	gull(1960, 1380)
	gull(1300, 250)
	heron(2260, GALLERY, 200.0)
	lamp(Vector2(1400, 1700), Color("58e0c8"), 0.3, 620.0)
	lamp(Vector2(700, 1100), Color("ffc27a"), 0.3, 560.0)
	lamp(Vector2(1400, 480), Color("58e0c8"), 0.3, 620.0)
	lamp(Vector2(2300, GALLERY - 380.0), Color("ffc48a"), 0.4, 520.0)
	exit_to(Rect2(-20, g - 500.0, 120, 620), "weir", "from_nave")
	exit_to(Rect2(2480, GALLERY - 500.0, 160, 620), "loft", "from_nave")
	aviary_foreground(-210.0)
	fireflies(Color(0.8, 1.5, 1.4, 0.8), 0.9, 1250.0, 1100.0)

func _step(x: float, y: float, wide: float) -> void:
	ledge(Art.LEDGE_AVIARY, x, y, wide, true, 0.1)

func _process(_delta: float) -> void:
	# The empty perch still answers the hour, unless the name was put out.
	if perch.art and not Game.flags.get("aviary_name_lost", false):
		perch.art.modulate = Color.WHITE.lerp(Color(1.5, 1.28, 1.05), hour_bell.ring_t)
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if body == null:
		return
	var at := body.global_position
	if at.y < 1400.0 and at.y > 1280.0 and at.x < 1160.0:
		whisper("hint_bell_climb", Vector2(760, 1080), "The next ledge is past a leap. The bell is between. Strike down on it with %s, then let the moths lift you." % InputDevice.strike_word())
