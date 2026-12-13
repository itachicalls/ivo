class_name WeirRoom
extends SomnaRoom

# The Weir Stair: the way down from the conservatory into the Drowned Aviary.
# The floor is under water in two places. Cages hang over the water, and their
# reflections will bear a keeper for as long as the lantern has made them sure.

const HIGH := 540.0

var verger: Interactable
var first_cage: HangingCage

func compose() -> void:
	room_id = "weir"
	room_size = Vector2(5600, 1400)
	ground_y = 1040
	var g := ground_y
	spawns = {
		"default": Vector2(300, g),
		"from_hub": Vector2(300, g),
		"from_nave": Vector2(5320, g),
		"from_choir": Vector2(620, g - HIGH),
	}
	tour = [Vector2(820, g), Vector2(1400, g), Vector2(2480, g), Vector2(2840, g), Vector2(4320, g), Vector2(4760, g), Vector2(620, g - HIGH)]
	grade(Color(0.52, 0.68, 0.76))
	sky(Art.SKY_AVIARY)
	backdrop(Art.AVIARY_STAIR, 0.4, 0.62, -10)
	haze(0.62, g - 40.0, 0.36, 8.0, -6, 520.0, Color(0.72, 0.95, 0.95))
	pillar(380, 1000.0)
	pillar(1330, 940.0, true)
	pillar(2290, 1000.0)
	pillar(2760, 900.0, true)
	pillar(4080, 980.0)
	pillar(5060, 940.0, true)
	ground(-200, 1500, "aviary")
	ground(2100, 2900, "aviary")
	ground(3900, 5800, "aviary")
	water(1500, 2100)
	water(2900, 3900)
	# The high door, and the ledge under it. Nothing below reaches it: it is the way back from the choir.
	ledge(Art.LEDGE_AVIARY, 600, g - HIGH, 460.0, true, 0.1)
	var door := prop(Art.WEIR_DOOR_OPEN, Vector2(450, g - HIGH - 138.0), 300, 3)
	door.modulate = Color(0.8, 0.86, 0.92)
	lamp(Vector2(450, g - HIGH - 150.0), Color("58e0c8"), 0.45, 300.0)
	exit_to(Rect2(350, g - HIGH - 280.0, 110, 280), "choir", "from_weir")
	if Game.flags.get("aviary_sung", false):
		standing(Art.FOOTPRINTS, 340, 40.0, 5, true, g, 0.0)
	checkpoint(640)
	_verger()
	first_cage = cage(1800, g - 900.0, 0.07, 5.0)
	glints([Vector2(1690, g - 130.0), Vector2(1910, g - 130.0)])
	checkpoint(2240)
	gull(2540, g - 560.0)
	cage(3230, g - 900.0, 0.1, 4.4)
	cage(3570, g - 900.0, 0.1, 5.6)
	glints([Vector2(3060, g - 140.0), Vector2(3400, g - 150.0), Vector2(3740, g - 140.0)])
	checkpoint(4040)
	bell(4330, g - 250.0, Vector2(0, -30), 5.0)
	glints([Vector2(4330, g - 470.0), Vector2(4330, g - 560.0)])
	heron(4760, -1.0, 260.0)
	candle_cage(5200, PackedStringArray(["A cage with a candle and no bird. The door is open from the inside."]))
	lamp(Vector2(900, g - 420.0), Color("ffc48a"), 0.4, 520.0)
	lamp(Vector2(2500, g - 380.0), Color("58e0c8"), 0.3, 520.0)
	lamp(Vector2(4500, g - 380.0), Color("58e0c8"), 0.3, 560.0)
	exit_to(Rect2(-20, g - 500.0, 120, 620), "conservatory", "from_weir")
	exit_to(Rect2(5480, g - 500.0, 160, 620), "nave", "from_weir")
	aviary_foreground()
	fireflies(Color(0.8, 1.5, 1.4, 0.8), 0.8)

# He rang the hours here. He has no face now and still knows what the song should be.
func _verger() -> void:
	verger = listenable(Art.VERGER, Vector2(1000, ground_y), 286.0, _verger_lines)
	verger.turns = true
	verger.name = "Verger"
	lamp(Vector2(1000, ground_y - 250.0), Color("ffd9a0"), 0.35, 340.0)

func _verger_lines() -> PackedStringArray:
	AudioBed.play_at("verger_bell", verger.global_position)
	if Game.flags.get("aviary_sung", false):
		if Game.flags.get("aviary_true", false):
			return PackedStringArray(["It sang a line I had not heard since I had a mouth."])
		return PackedStringArray(["It is quieter now. Quiet is not the same as mended."])
	if not Game.flags.get("met_verger", false):
		Game.set_flag("met_verger")
		return PackedStringArray([
			"I rang the hours here. Then the weir was opened.",
			"No flood opens a weir from the inside.",
			"I tried to leave by the high door. A gull took my face for the trouble.",
		])
	return PackedStringArray([
		"They sing the lamp verse wrong. On purpose. The right words are heavier than water.",
		"If you must put out a window, put out a lie. Leave the song its people.",
	])

func _process(_delta: float) -> void:
	var g := ground_y
	# The first candle lends its light to the water, then takes it back at thaw.
	var lent := 1.0 if first_cage.is_held() else first_cage.charge
	first_cage.candle.energy = 0.55 - 0.32 * lent
	if player_near(1160, 1480):
		whisper("hint_reflect", Vector2(1500, g - 340.0), "Hold %s on a reflection. The water remembers it." % InputDevice.lantern_word())
	if player_near(2150, 2420):
		whisper("hint_gull", Vector2(2460, g - 360.0), "A gull falls on the light. Raise the cloak with %s, or step aside. It is slow to rise." % InputDevice.guard_word())
	if player_near(4080, 4250):
		whisper("hint_bell", Vector2(4330, g - 420.0), "A drowned bell. Strike down on it with %s, in the air, and it lifts you." % InputDevice.strike_word())
	if player_near(4420, 4560):
		whisper("hint_heron", Vector2(4700, g - 380.0), "The heron's neck is a drawn bow. Light holds it where it stands.")
