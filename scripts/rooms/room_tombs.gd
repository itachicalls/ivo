class_name TombsRoom
extends SomnaRoom

const TERRACE := 800.0

var gate_body: StaticBody2D
var gate_art: Sprite2D
var gate_scale := 1.0
var shard: Interactable

func compose() -> void:
	room_id = "tombs"
	room_size = Vector2(6400, 1400)
	ground_y = 1120
	var g := ground_y
	spawns = {
		"default": Vector2(260, g),
		"from_glade": Vector2(260, g),
		"from_bridge": Vector2(6080, TERRACE),
	}
	tour = [Vector2(640, g), Vector2(1800, g), Vector2(2950, g), Vector2(4300, g), Vector2(5100, TERRACE), Vector2(5900, TERRACE)]
	grade(Color(0.56, 0.56, 0.8))
	sky(Art.SKY)
	backdrop(Art.TOMBS, 0.18, 0.62, -10, 1570.0)
	haze(0.62, g - 90.0, 0.45, 8.0, -6)
	tree(420, 760.0)
	tree(1320, 700.0, true)
	tree(2640, 820.0)
	tree(3860, 780.0, true)
	tree(5500, 700.0, false, 0.55, TERRACE)
	tree(6150, 640.0, true, 0.55, TERRACE)
	ground(4760, 6700, "orchard", TERRACE, 3)
	ground(-200, 6700)
	checkpoint(700)
	wickling(1120, -1.0, 200.0)
	chime(1320, g - 215.0, 440.0)
	checkpoint(1560)
	bramble(1900, -1.0, 4)
	beetle(2140, -1.0, 180.0)
	husk(3860, g - 460.0)
	glints([Vector2(1820, g - 230.0), Vector2(1900, g - 260.0), Vector2(1980, g - 230.0)])
	checkpoint(2280, true)
	if Game.flags.get("mantis_defeated", false):
		var fallen := prop(Art.MANTIS, Vector2(3300, g - 50.0), 230, 3)
		fallen.rotation = 1.25
		fallen.modulate = Color(0.62, 0.7, 0.86)
	else:
		var mantis := BellMantis.new()
		mantis.position = Vector2(3300, g)
		add_child(mantis)
	_gate()
	var shrine := MothShrine.new()
	shrine.position = Vector2(4350, g)
	add_child(shrine)
	checkpoint(4980, false, TERRACE)
	ledge(Art.LEDGE_ROOT, 5450, TERRACE - 170.0, 240.0)
	if not Game.flags.get("shard_tombs", false):
		shard = Interactable.new()
		shard.position = Vector2(5450, TERRACE - 176.0)
		add_child(shard)
		shard.setup(Art.SHARD, 70, PackedStringArray(), 0.0)
		shard.art.material = Art.unshaded()
		shard.source = _shard_lines
		shard.after = Callable(self, "_hide_shard")
		lamp(Vector2(5450, TERRACE - 210.0), Color("ffc27a"), 0.5, 260.0)
	glints([Vector2(5250, TERRACE - 120.0), Vector2(5650, TERRACE - 120.0)])
	# A ring of gold, dull until the Aviary has taught the lantern to catch one,
	# and a syllable hung where only the ring can set him down.
	ledge(Art.LEDGE_ROOT, 6080, 320.0, 260.0)
	ring(5480, -261.0, 555.0, 0.84)
	if not Game.flags.get("shard_high", false):
		var high := Interactable.new()
		high.position = Vector2(6080, 314.0)
		add_child(high)
		high.setup(Art.SHARD, 70, PackedStringArray(), 0.0)
		high.art.material = Art.unshaded()
		high.source = _high_lines
		high.after = func() -> void:
			high.visible = false
		lamp(Vector2(6080, 220.0), Color("ffd27a"), 0.45, 240.0)
	wickling(5880, TERRACE, 150.0)
	exit_to(Rect2(-20, g - 500.0, 120, 620), "glade", "from_tombs")
	exit_to(Rect2(6280, TERRACE - 500.0, 160, 620), "bridge", "from_tombs")
	foreground(g - 1260.0)
	fireflies(Color(1.0, 1.4, 1.7, 0.85))

func _gate() -> void:
	gate_body = StaticBody2D.new()
	gate_body.collision_layer = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60, 900)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(3920, ground_y - 450.0)
	gate_body.add_child(col)
	add_child(gate_body)
	gate_art = Sprite2D.new()
	if ResourceLoader.exists(Art.GATE):
		var tex: Texture2D = load(Art.GATE)
		gate_art.texture = tex
		gate_scale = 470.0 / tex.get_height()
		gate_art.scale = Vector2(gate_scale, gate_scale)
		gate_art.centered = false
		gate_art.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	gate_art.position = Vector2(3920, ground_y + 16.0)
	gate_art.z_index = 7
	gate_art.modulate = Color(0.6, 0.58, 0.78)
	add_child(gate_art)
	if Game.flags.get("mantis_defeated", false):
		# It was opened on an earlier visit: it is simply open.
		gate_body.collision_layer = 0
		gate_art.scale.y = gate_scale * 0.12

func _shard_lines() -> PackedStringArray:
	if Game.flags.get("shard_tombs", false):
		return PackedStringArray(["The loom already holds it."])
	Game.syllables += 1
	Game.set_flag("shard_tombs")
	AudioBed.play("shard_take")
	return PackedStringArray(["A syllable, still warm."])

func _high_lines() -> PackedStringArray:
	if Game.flags.get("shard_high", false):
		return PackedStringArray(["The loom already holds it."])
	Game.syllables += 1
	Game.set_flag("shard_high")
	AudioBed.play("shard_take")
	return PackedStringArray(["A second syllable. Higher than the first."])

func _hide_shard() -> void:
	if shard:
		shard.visible = false

func _process(delta: float) -> void:
	var shut: bool = not bool(Game.flags.get("mantis_defeated", false))
	if gate_body:
		if not shut and gate_body.collision_layer == 1:
			AudioBed.play_at("gate", gate_art.global_position if gate_art else Vector2(3920, ground_y))
		gate_body.collision_layer = 1 if shut else 0
	if gate_art:
		var want := gate_scale if shut else gate_scale * 0.12
		gate_art.scale.y = lerpf(gate_art.scale.y, want, 1.0 - exp(-3.0 * delta))
		gate_art.skew = sin(Time.get_ticks_msec() * 0.0011) * 0.012
	if player_near(2600, 2900):
		whisper("hint_mantis", Vector2(2950, ground_y - 360.0), "This one does not quiet. Hold %s to catch the blow, or strike." % InputDevice.guard_word())
	if Game.moth_burst and player_near(4480, 4740):
		whisper("hint_burst", Vector2(4620, ground_y - 380.0), "While you are in the air, press %s. The moths lift you a second time." % InputDevice.burst_word())
	if Game.flags.get("pendulum", false) and player_near(5300, 5750):
		whisper("hint_high_ring", Vector2(5620, 360.0), "Leap near a ring of gold. The lantern will catch it. Leap again to let go.")
