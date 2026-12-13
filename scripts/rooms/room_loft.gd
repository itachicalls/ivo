class_name LoftRoom
extends SomnaRoom

# The Cage Loft: where the Aviary kept its birds between services. The floor
# is cut by two channels. The cages still hang, every door open from the inside.

func compose() -> void:
	room_id = "loft"
	room_size = Vector2(5000, 1400)
	ground_y = 1040
	var g := ground_y
	spawns = {
		"default": Vector2(260, g),
		"from_nave": Vector2(260, g),
		"from_choir": Vector2(4740, g),
	}
	tour = [Vector2(700, g), Vector2(1380, g), Vector2(2560, g), Vector2(3180, g), Vector2(3900, g), Vector2(4500, g)]
	grade(Color(0.54, 0.66, 0.76))
	sky(Art.SKY_AVIARY)
	backdrop(Art.AVIARY_LOFT, 0.4, 0.62, -10)
	haze(0.62, g - 40.0, 0.36, -8.0, -6, 520.0, Color(0.72, 0.95, 0.95))
	pillar(520, 1000.0)
	pillar(1360, 920.0, true)
	pillar(2560, 1000.0)
	pillar(3160, 940.0, true)
	pillar(3860, 1000.0)
	pillar(4640, 920.0, true)
	ground(-200, 1500, "aviary")
	ground(2400, 3300, "aviary")
	ground(3700, 5200, "aviary")
	water(1500, 2400)
	water(3300, 3700)
	checkpoint(420)
	candle_cage(760, PackedStringArray(["Forty cages. Every door is open from the inside. Nothing left by the doors."]))
	gull(1060, g - 560.0)
	cage(1790, g - 900.0, 0.12, 4.2)
	cage(2110, g - 900.0, 0.12, 5.4)
	glints([Vector2(1640, g - 140.0), Vector2(1950, g - 150.0), Vector2(2270, g - 140.0)])
	checkpoint(2520)
	heron(2900, -1.0, 240.0)
	# A bell that never sank, drifting back and forth over the narrow channel.
	bell(3400, g - 150.0, Vector2(200, 0), 6.4)
	glints([Vector2(3500, g - 330.0), Vector2(3500, g - 410.0)])
	checkpoint(3840)
	# A page of the bedtime story, on a perch-ledge over the heron's bank.
	ledge(Art.LEDGE_AVIARY, 2660, g - 350.0, 260.0, true, 0.1)
	page("aviary", Vector2(2660, g - 354.0))
	gull(4200, g - 560.0)
	candle_cage(4420, PackedStringArray(["A choir-book, swollen with water. One verse has been cut out with a keeper's knife."]))
	var spill := Color("86bbc5") if Game.flags.get("aviary_name_lost", false) else Color("ffc48a")
	lamp(Vector2(900, g - 400.0), spill, 0.35, 520.0)
	lamp(Vector2(2850, g - 380.0), Color("58e0c8"), 0.3, 560.0)
	lamp(Vector2(4300, g - 400.0), spill, 0.35, 520.0)
	exit_to(Rect2(-20, g - 500.0, 120, 620), "nave", "from_loft")
	exit_to(Rect2(4880, g - 500.0, 160, 620), "choir", "from_loft")
	aviary_foreground()
	fireflies(Color(0.8, 1.5, 1.4, 0.8), 0.8)

func _process(_delta: float) -> void:
	if not Game.flags.get("aviary_sung", false) and player_near(4480, 4760):
		whisper("hint_song", Vector2(4700, ground_y - 360.0), "Past this door it is singing. Listen to each window before you choose.")
