class_name SaltRoom
extends SomnaRoom

# A theater of rehearsals. The chorus holds its last gesture in the wings.
# On the stage, under the one lamp left burning, the mouth that is not yours says its lines.

var scene: Rehearsal

func compose() -> void:
	room_id = "salt"
	room_size = Vector2(5400, 1300)
	ground_y = 980
	var g := ground_y
	spawns = {
		"default": Vector2(260, g),
		"from_ribs": Vector2(260, g),
		"from_nursery": Vector2(5080, g),
	}
	tour = [Vector2(480, g), Vector2(1200, g), Vector2(2380, g - 360.0), Vector2(3300, g), Vector2(3950, g), Vector2(4900, g)]
	grade(Color(0.78, 0.66, 0.58))
	sky(Art.SKY)
	backdrop(Art.SALT_STAGE, 0.42, 0.6, -10, 1560.0)
	view_top = ground_y + 26.0 - 0.6 * 1560.0 + 4.0
	haze(0.5, g - 40.0, 0.18, 2.0, -6, 300.0, Color(0.7, 0.5, 0.55))
	ground(-200, 1500, "salt")
	ground(1900, 2600, "salt")
	ground(2900, 5600, "salt")
	pit_mist(1500, 1900)
	pit_mist(2600, 2900)
	# The wings: costumes, and the ones who never went on.
	checkpoint(400)
	var rack := listenable(Art.COSTUME_RACK, Vector2(760, g), 230.0, _rack_lines, 8.0)
	rack.freeze()
	lamp(Vector2(760, g - 200.0), Color("f0a14a"), 0.3, 300.0)
	_figure(1060)
	_figure(1300)
	ledge(Art.LEDGE_SALT, 1700, g - 110.0, 250.0, true, 0.06)
	glints([Vector2(1620, g - 230.0), Vector2(1700, g - 260.0), Vector2(1780, g - 230.0)])
	_figure(2260)
	ledge(Art.LEDGE_SALT, 2080, g - 180.0, 240.0, true, 0.06)
	ledge(Art.LEDGE_SALT, 2380, g - 360.0, 250.0, true, 0.06)
	page("salt", Vector2(2380, g - 364.0))
	glints([Vector2(2700, g - 190.0), Vector2(2780, g - 200.0)])
	# The leaps this room asks for.
	stand(Vector2(1400, g), 100.0, false)
	stand(Vector2(1700, g - 110.0), 105.0)
	stand(Vector2(2000, g), 100.0)
	stand(Vector2(2020, g), 60.0, false)
	stand(Vector2(2080, g - 180.0), 100.0)
	stand(Vector2(2380, g - 360.0), 105.0)
	stand(Vector2(2500, g), 100.0, false)
	stand(Vector2(3000, g), 100.0)
	# The stage.
	checkpoint(3060)
	var ghost := listenable(Art.GHOST_LIGHT, Vector2(3300, g), 300.0, _ghost_lines, 6.0)
	ghost.freeze()
	lamp(Vector2(3300, g - 250.0), Color("ffd9a0"), 0.75, 420.0)
	scene = Rehearsal.new()
	scene.position = Vector2(3950, g)
	add_child(scene)
	lamp(Vector2(3950, g - 440.0), Color("f0a14a"), 0.6, 560.0)
	exit_to(Rect2(-40, g - 400, 120, 500), "ribs", "from_salt")
	gate_to(5260, "nursery", "from_salt", func() -> bool: return bool(Game.flags.get("parry", false)), 400.0)
	fireflies(Color(1.3, 0.9, 0.6, 0.45), 0.35)

func _figure(x: float) -> void:
	var one := SaltChorus.new()
	one.position = Vector2(x, ground_y)
	add_child(one)

func _rack_lines() -> PackedStringArray:
	return PackedStringArray([
		"Five small cloaks. Each one nearer to finished.",
		"The sixth hanger is empty. You are wearing it.",
	])

func _ghost_lines() -> PackedStringArray:
	return PackedStringArray([
		"A lamp left burning on an empty stage.",
		"So the ones who never went on can find their marks.",
	])

func _process(_delta: float) -> void:
	if player_near(3300, 4500) and scene and not scene.broken:
		whisper("hint_parry", Vector2(3700, ground_y - 360.0), "Keep the lantern lit and raise the cloak. Catch the line. Do not answer it.")
