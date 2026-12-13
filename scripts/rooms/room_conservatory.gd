class_name ConservatoryRoom
extends SomnaRoom

var flower: Sprite2D
var flower2: Sprite2D
var maren: Interactable
## Which staged scene is playing, so a second one cannot start over it.
var beat := ""

func compose() -> void:
	room_id = "conservatory"
	room_size = Vector2(3800, 1260)
	ground_y = 980
	spawns = {
		"default": Vector2(460, ground_y),
		"from_descent": Vector2(3300, ground_y),
		"from_weir": Vector2(420, ground_y),
		"from_ink": Vector2(500, ground_y),
	}
	tour = [Vector2(480, ground_y), Vector2(760, ground_y), Vector2(1500, ground_y), Vector2(2480, ground_y), Vector2(3250, ground_y)]
	grade(Color(0.7, 0.64, 0.8))
	sky(Art.SKY)
	backdrop(Art.CONSERVATORY, 0.6, 0.66, -10, 1340.0)
	haze(0.8, ground_y - 40.0, 0.3, 7.0, -6, 380.0)
	ground(-200, 4000, "stone")
	lamp(Vector2(700, ground_y - 420), Color("ffc48a"), 0.5, 560.0)
	lamp(Vector2(1760, ground_y - 330), Color("9ad7ff"), 0.35, 480.0)
	lamp(Vector2(2360, ground_y - 200), Color("d8c2ff"), 0.3, 420.0)
	_coat()
	_letter()
	_footprints()
	_maren()
	_mural()
	_loom()
	checkpoint(2920)
	_weir_door()
	_later_ways()
	exit_to(Rect2(3640, ground_y - 500, 200, 620), "descent", "from_conservatory")
	foreground()
	fireflies(Color(1.5, 1.25, 0.8, 0.8), 0.6)
	call_deferred("_maybe_talk")

var weir_door: Sprite2D
var flower_ink: Sprite2D
var flower_ribs: Sprite2D
var flower_salt: Sprite2D
var flower_nursery: Sprite2D
var flower_canopy: Sprite2D
var way_doors := {}

# The later flowers are a way, up above the hall, once each one has opened.
func _later_ways() -> void:
	var g := ground_y
	# The lintel used to hang almost to Maren's head. Keep the walk row and
	# collision where they are, and compress only the stone below that row.
	var gallery := ledge(Art.LEDGE_STONE, 860, g - 440.0, 1100.0, true, 0.16)
	for piece in gallery.get_children():
		if piece is Sprite2D:
			piece.scale.y *= 0.32
			piece.position.y *= 0.32
			piece.modulate = Color(0.77, 0.72, 0.86)
	flower_ink = _bud(1788, g - 410.0, Color(0.85, 0.55, 0.35), "ink_open")
	flower_ribs = _bud(1864, g - 360.0, Color(0.95, 0.55, 0.6), "ribs_open")
	flower_salt = _bud(1936, g - 418.0, Color(0.95, 0.8, 0.55), "salt_open")
	flower_nursery = _bud(2008, g - 352.0, Color(1.05, 0.9, 0.75), "nursery_open")
	flower_canopy = _bud(2076, g - 400.0, Color(1.1, 1.0, 0.7), "canopy_open")
	_way_door(420, "ink_open", "ink")
	_way_door(620, "ribs_open", "ribs")
	_way_door(820, "salt_open", "salt")
	_way_door(1020, "nursery_open", "nursery")
	_way_door(1220, "canopy_open", "canopy")

func _bud(x: float, y: float, tint: Color, flag: String) -> Sprite2D:
	var sprite := prop(Art.FLOWER, Vector2(x, y), 54, -1)
	sprite.material = Art.unshaded()
	sprite.modulate = tint
	sprite.visible = bool(Game.flags.get(flag, false))
	return sprite

func _way_door(x: float, flag: String, room: String) -> void:
	var open: bool = Game.flags.get(flag, false)
	var door := prop(Art.WEIR_DOOR_OPEN if open else Art.WEIR_DOOR, Vector2(x, ground_y - 440.0 - 91.0), 200, 3)
	door.modulate = Color(0.75, 0.7, 0.85)
	way_doors[flag] = door
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(90, 180)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(x, ground_y - 440.0 - 80.0)
	area.add_child(col)
	area.body_entered.connect(_enter_way.bind(flag, room))
	add_child(area)

func _enter_way(body: Node, flag: String, room: String) -> void:
	if body.is_in_group("player") and bool(Game.flags.get(flag, false)):
		Game.ask_travel(room, "from_hub")

# The way down to the weir stair, at the hall's west end. Shut until the second flower.
func _weir_door() -> void:
	var open: bool = Game.flags.get("weir_open", false)
	weir_door = prop(Art.WEIR_DOOR_OPEN if open else Art.WEIR_DOOR, Vector2(230, ground_y - 160.0), 330, -1)
	weir_door.modulate = Color(0.8, 0.82, 0.92)
	lamp(Vector2(230, ground_y - 170.0), Color("58e0c8"), 0.4, 300.0)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(120, 300)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(150, ground_y - 150.0)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and Game.flags.get("weir_open", false):
			Game.ask_travel("weir", "from_hub")
	)
	add_child(area)

func _coat() -> void:
	var coat := Interactable.new()
	coat.position = Vector2(700, ground_y)
	add_child(coat)
	coat.setup(Art.COAT, 150, PackedStringArray())
	if Game.flags.get("parry", false) and coat.art:
		# Keep the hook's listening mark after the little coat has gone.
		coat.art.hide()
	coat.source = _coat_lines
	coat.voice = "coat"

func _letter() -> void:
	# The desk appears again on the near ink bank. Here the chair faces Maren.
	var desk := standing(Art.INK_DESK, 940, 168.0, 2)
	desk.modulate = Color(0.92, 0.78, 0.82)
	lamp(Vector2(941, ground_y - 149), Color("ffbc72"), 0.42, 216.0)
	var letter := Interactable.new()
	letter.position = Vector2(978, ground_y - 119)
	add_child(letter)
	letter.setup(Art.LETTER, 56, PackedStringArray(), 0.0)
	letter.freeze()
	letter.art.rotation = -0.14
	letter.source = _letter_lines
	letter.voice = "letter"

func _maren() -> void:
	maren = Interactable.new()
	maren.name = "Maren"
	maren.position = Vector2(1280, ground_y)
	add_child(maren)
	maren.setup(Art.MAREN, 262, PackedStringArray())
	Art.contact(maren, 165.0)
	maren.turns = true
	maren.source = _maren_lines

func _coat_lines() -> PackedStringArray:
	if bool(Game.flags.get("parry", false)):
		if Game.calmed > 0:
			return PackedStringArray(["She is wearing it. The moths are quieter."])
		return PackedStringArray(["The hook is empty. Maren put it somewhere dark."])
	return PackedStringArray(["A smaller coat. The moths have not eaten it."])

func _letter_lines() -> PackedStringArray:
	if bool(Game.flags.get("sentence", false)):
		return PackedStringArray(["A page in your handwriting. You did not write it.", "The pin is gone."])
	return PackedStringArray(["The pin went through the last line. The name is gone."])

func _maren_lines() -> PackedStringArray:
	if bool(Game.flags.get("ending_spoken", false)):
		return PackedStringArray(["The field is empty.", "Go and be someone."])
	if bool(Game.flags.get("ending_shared", false)):
		return PackedStringArray(["The coat is on the hook.", "I put it there."])
	if bool(Game.flags.get("ending_tended", false)):
		return PackedStringArray(["She is quiet.", "That is what I asked."])
	if bool(Game.flags.get("canopy_open", false)):
		return PackedStringArray(["The last door is open.", "I will not tell you which way to walk."])
	if bool(Game.flags.get("lend", false)):
		return PackedStringArray(["You gave a road away.", "She would have liked that."])
	if bool(Game.flags.get("parry", false)):
		return PackedStringArray(["You did not say it.", "Good."])
	if bool(Game.flags.get("quiet", false)):
		return PackedStringArray(["You saw my hands.", "They are still mine."])
	if bool(Game.flags.get("sentence", false)):
		return PackedStringArray(["That stroke.", "I know it."])
	if bool(Game.flags.get("ink_open", false)):
		return PackedStringArray(["The page is wet.", "Do not bring it to the fire."])
	if Game.flags.get("aviary_told", false):
		if Game.flags.get("aviary_true", false):
			return PackedStringArray(["Ivo.", "Do not sing it here."])
		return PackedStringArray(["It is quiet now.", "Let it be quiet."])
	if Game.flags.get("maren_witnessed", false):
		return PackedStringArray(["Ivo.", "The flower will not close."])
	return PackedStringArray([
		"The fruit on the east bough is cracked.",
		"Where it shines, the dream remembers itself.",
		"Come back before the breath turns.",
	])

func _mural() -> void:
	var mural := prop(Art.MURAL, Vector2(1760, ground_y - 330), 250, -2)
	mural.modulate = Color(0.6, 0.56, 0.72)
	flower = prop(Art.FLOWER, Vector2(1612, ground_y - 392), 74, -1)
	flower.material = Art.unshaded()
	flower.modulate = Color(1.3, 1.2, 1.1)
	flower.visible = Game.flags.get("orchard_open", false)
	flower2 = prop(Art.FLOWER, Vector2(1692, ground_y - 352), 62, -1)
	flower2.material = Art.unshaded()
	flower2.modulate = Color(0.75, 1.15, 1.2)
	flower2.visible = Game.flags.get("weir_open", false)
	var talk := Interactable.new()
	talk.position = Vector2(1760, ground_y)
	add_child(talk)
	talk.setup("", 150, PackedStringArray())
	talk.source = _mural_lines

func _mural_lines() -> PackedStringArray:
	if bool(Game.flags.get("canopy_open", false)):
		return PackedStringArray(["All seven are open.", "The eye is the last room."])
	if bool(Game.flags.get("nursery_open", false)):
		return PackedStringArray(["The nursery flower is open.", "Canopy. Still shut."])
	if bool(Game.flags.get("salt_open", false)):
		return PackedStringArray(["The salt flower is open.", "Nursery. Canopy. Still shut."])
	if bool(Game.flags.get("ribs_open", false)):
		return PackedStringArray(["The ribs flower is open.", "Salt. Nursery. Canopy. Still shut."])
	if bool(Game.flags.get("ink_open", false)):
		return PackedStringArray(["The ink flower is open.", "Ribs. Salt. Nursery. Canopy. Still shut."])
	if Game.flags.get("weir_open", false):
		return PackedStringArray([
			"The orchard flower is open. The aviary flower is open.",
			"Ink. Ribs. Salt. Nursery. Canopy. Still shut.",
		])
	if Game.flags.get("orchard_open", false):
		return PackedStringArray([
			"The orchard flower opens.",
			"Aviary. Ink. Ribs. Salt. Nursery. Canopy. Still shut.",
		])
	return PackedStringArray(["Six buds, and one that has not decided."])

func _loom() -> void:
	var loom := Interactable.new()
	loom.position = Vector2(2360, ground_y)
	add_child(loom)
	loom.setup(Art.LOOM, 190, PackedStringArray())
	loom.source = _loom_lines

func _loom_lines() -> PackedStringArray:
	if bool(Game.flags.get("ending_spoken", false)):
		return PackedStringArray(["The verb is whole. Take it with you."])
	if bool(Game.flags.get("ending_shared", false)):
		return PackedStringArray(["The verb is in pieces. They still sew."])
	if bool(Game.flags.get("ending_tended", false)):
		return PackedStringArray(["I left the thread in the needle."])
	if bool(Game.flags.get("lend", false)):
		return PackedStringArray(["You lent the second leap. I sewed the road."])
	if Game.syllables >= 2:
		return PackedStringArray(["Two syllables. They do not touch. Something goes between."])
	if Game.syllables > 0:
		return PackedStringArray(["One syllable. It is not a name. Not yet."])
	return PackedStringArray(["Bring me a syllable. I only sew what is given."])

func _footprints() -> void:
	if not Game.flags.get("aviary_sung", false):
		return
	var marks := Interactable.new()
	marks.position = Vector2(500, ground_y + 8.0)
	add_child(marks)
	marks.setup(Art.FOOTPRINTS, 40, PackedStringArray(["Wet footprints. Larger than yours. They go down to the weir, and they come back."]), 0.0)
	marks.freeze()

func _process(_delta: float) -> void:
	if beat == "" and not Game.staged and Game.flags.get("met_maren", false) and player_near(560, 840):
		whisper("hint_listen", Vector2(700, ground_y - 330.0), "A moth is waiting. " + InputDevice.listen_prompt())
	_flowers()
	_maybe_beat()

func _flowers() -> void:
	var sway := sin(Time.get_ticks_msec() * 0.0012) * 0.06
	if flower:
		flower.visible = bool(Game.flags.get("orchard_open", false))
		if flower.visible:
			flower.rotation = sway
	if flower2:
		flower2.visible = bool(Game.flags.get("weir_open", false))
		if flower2.visible:
			flower2.rotation = -sway
	_show_bud(flower_ink, "ink_open", sway)
	_show_bud(flower_ribs, "ribs_open", -sway)
	_show_bud(flower_salt, "salt_open", sway)
	_show_bud(flower_nursery, "nursery_open", -sway)
	_show_bud(flower_canopy, "canopy_open", sway)
	for flag in way_doors:
		var door := way_doors[flag] as Sprite2D
		if door and bool(Game.flags.get(str(flag), false)) and ResourceLoader.exists(Art.WEIR_DOOR_OPEN):
			door.texture = load(Art.WEIR_DOOR_OPEN)

func _show_bud(sprite: Sprite2D, flag: String, sway: float) -> void:
	if sprite == null:
		return
	sprite.visible = bool(Game.flags.get(flag, false))
	if sprite.visible:
		sprite.rotation = sway

func _next_way() -> String:
	if bool(Game.flags.get("aviary_told", false)) and not bool(Game.flags.get("ink_open", false)):
		return "ink"
	if bool(Game.flags.get("sentence", false)) and not bool(Game.flags.get("ribs_open", false)):
		return "ribs"
	# A verb alone does not open the next flower. The room that taught it has to be finished.
	if bool(Game.flags.get("quiet", false)) and bool(Game.flags.get("registrar", false)) and not bool(Game.flags.get("salt_open", false)):
		return "salt"
	if bool(Game.flags.get("parry", false)) and not bool(Game.flags.get("nursery_open", false)):
		return "nursery"
	if bool(Game.flags.get("lend", false)) and bool(Game.flags.get("draft_done", false)) and not bool(Game.flags.get("canopy_open", false)):
		return "canopy"
	return ""

func _open_way(way: String) -> void:
	var line := ""
	var bloom_s: Sprite2D = null
	var tint := Color.WHITE
	match way:
		"ink":
			line = "A third flower. The page under it is still wet."
			bloom_s = flower_ink
			tint = Color(0.95, 0.6, 0.35)
		"ribs":
			line = "The flower opens inward. Like a rib."
			bloom_s = flower_ribs
			tint = Color(1.05, 0.6, 0.65)
		"salt":
			line = "Salt on the petal. It was rehearsed."
			bloom_s = flower_salt
			tint = Color(1.05, 0.85, 0.55)
		"nursery":
			line = "This one was never finished. It opens anyway."
			bloom_s = flower_nursery
			tint = Color(1.1, 0.95, 0.8)
		"canopy":
			line = "The last flower. It opens toward the eye."
			bloom_s = flower_canopy
			tint = Color(1.15, 1.05, 0.7)
	Game.set_flag(way + "_open")
	if bloom_s:
		_bloom(bloom_s, tint)
	var d := Game.director as Director
	if d == null:
		beat = ""
		return
	d.open()
	d.look(bloom_s.global_position + Vector2(0, 60), 1.82, 1.1)
	await d.say(bloom_s.global_position, PackedStringArray(["#" + line]))
	if is_inside_tree():
		d.close()
	beat = ""

func _maybe_beat() -> void:
	if beat != "" or Game.staged:
		return
	var voice := Game.speech as Speech
	if voice != null and voice.active:
		return
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if body == null:
		return
	var x := body.global_position.x
	var with_her: bool = bool(Game.flags.get("cinder_following", false))
	if with_her and not Game.flags.get("maren_witnessed", false) and x < 1620.0:
		beat = "return"
		_return_scene()
	elif with_her and Game.flags.get("maren_witnessed", false) and not Game.flags.get("weir_open", false) and x < 1000.0:
		beat = "flower"
		_second_flower()
	elif Game.flags.get("aviary_sung", false) and not Game.flags.get("aviary_told", false) and x > 900.0:
		beat = "telling"
		_telling()
	elif x > 2300.0:
		var way := _next_way()
		if way != "":
			beat = way
			_open_way(way)

func _cinder_at() -> Vector2:
	for n in get_tree().get_nodes_in_group("talkable"):
		if n is CinderFollow:
			return (n as Node2D).global_position + Vector2(0, -CinderFollow.TALL - 30.0)
	return Vector2(1460, ground_y - 280)

func _bloom(sprite: Sprite2D, tint: Color) -> void:
	if sprite == null:
		return
	var full := sprite.scale
	sprite.visible = true
	sprite.modulate = tint
	sprite.scale = full * 0.04
	var tw := create_tween()
	tw.tween_property(sprite, "scale", full, 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioBed.play("flower")
	Fx.ring(self, sprite.global_position, 260.0, Color(tint.r, tint.g, tint.b, 0.85), 0.7)
	Fx.moths(self, sprite.global_position, 8, tint)

func _open_door() -> void:
	if weir_door and ResourceLoader.exists(Art.WEIR_DOOR_OPEN):
		weir_door.texture = load(Art.WEIR_DOOR_OPEN)
		AudioBed.play_at("door", weir_door.global_position)

# He comes home with her. Maren says his name, and the first flower opens.
func _return_scene() -> void:
	var d := Game.director as Director
	Game.soot = 1.0
	if d == null:
		Game.set_flag("maren_witnessed")
		Game.set_flag("orchard_open")
		beat = ""
		return
	d.open()
	await d.lead(1520.0, 8.0)
	if not is_inside_tree():
		return
	d.look(Vector2(1440, ground_y - 178), 1.94, 1.35)
	await d.say(Vector2(1280, ground_y - 360), PackedStringArray([
		"You were to mend the crack.",
		"Not stand inside it.",
	]))
	if not is_inside_tree():
		return
	d.gesture(0.55)
	d.look(Vector2(1500, ground_y - 155), 2.31, 1.25)
	await d.say(_cinder_at(), PackedStringArray(["*You opened me once already."]))
	if not is_inside_tree():
		return
	d.look(Vector2(1375, ground_y - 170), 2.52, 1.12)
	await d.say(maren.global_position, PackedStringArray(["That was not—"]))
	maren.freeze()
	d.gesture(-0.52)
	AudioBed.stillness = 0.94
	await d.wait(1.15)
	await d.say(maren.global_position, PackedStringArray(["Ivo."]))
	AudioBed.stillness = 0.0
	maren.frozen = false
	maren.bob = true
	if not is_inside_tree():
		return
	d.look(Vector2(1580, ground_y - 308), 1.72, 1.28)
	await d.wait(0.96)
	if not is_inside_tree():
		return
	# Quitting mid-conversation must not permanently skip the first flower.
	Game.set_flag("orchard_open")
	Game.set_flag("maren_witnessed")
	_bloom(flower, Color(1.35, 1.2, 1.05))
	await d.say(Vector2(1660, ground_y - 480), PackedStringArray(["#The first flower opens."]))
	if is_inside_tree():
		d.close()
	beat = ""

# The water under the house is singing the lamp verse wrong. The second flower opens the weir.
func _second_flower() -> void:
	var d := Game.director as Director
	if d == null:
		Game.set_flag("weir_open")
		_open_door()
		beat = ""
		return
	d.open()
	await d.say(_cinder_at(), PackedStringArray(["*The water is singing."]))
	if not is_inside_tree():
		return
	d.look(Vector2(570, ground_y - 205), 1.54, 1.4)
	await d.say(Vector2(1280, ground_y - 360), PackedStringArray(["Nothing sings there. The Aviary drowned."]))
	if not is_inside_tree():
		return
	await d.say(_cinder_at(), PackedStringArray(["*It sings the lamp verse. It sings it wrong."]))
	if not is_inside_tree():
		return
	d.look(Vector2(1530, ground_y - 285), 1.55, 1.65)
	await d.wait(1.32)
	if not is_inside_tree():
		return
	Game.set_flag("weir_open")
	_bloom(flower2, Color(0.75, 1.2, 1.25))
	_open_door()
	await d.say(Vector2(1692, ground_y - 460), PackedStringArray(["#A second flower opens. No one asked it to."]))
	if not is_inside_tree():
		return
	await d.say(Vector2(1280, ground_y - 360), PackedStringArray([
		"Then go down the weir stair, and bring me what it sings.",
		"Bring it to me. Not to her.",
	]))
	if is_inside_tree():
		d.close()
	beat = ""

# What the song did, told in the hall. Five countries are still waiting.
func _telling() -> void:
	var d := Game.director as Director
	if d == null:
		Game.set_flag("aviary_told")
		beat = ""
		return
	var true_verse: bool = bool(Game.flags.get("aviary_true", false))
	d.open()
	d.look(Vector2(1070, ground_y - 192), 1.8)
	await d.say(Vector2(1280, ground_y - 360), PackedStringArray(["You were gone a long time."]))
	if not is_inside_tree():
		return
	if true_verse:
		await d.say(Vector2(1280, ground_y - 360), PackedStringArray(["What did it sing?"]))
		await d.say(_cinder_at(), PackedStringArray(["*A mother lay down."]))
		await d.say(Vector2(1280, ground_y - 360), PackedStringArray(["Stop.", "That is not how it goes."]))
		await d.say(_cinder_at(), PackedStringArray(["*It is how it went."]))
		d.look(Vector2(535, ground_y - 94), 2.6, 1.55)
		await d.wait(1.95)
	else:
		await d.say(Vector2(1280, ground_y - 360), PackedStringArray(["It is quiet down there.", "Good."]))
		d.look(Vector2(1250, ground_y - 184), 2.46, 1.4)
		AudioBed.hush(3.0)
		await d.wait(1.4)
		await d.say(maren.global_position, PackedStringArray(["…Good."]))
	if not is_inside_tree():
		return
	d.look(Vector2(1570, ground_y - 310), 1.46, 1.72)
	await d.wait(1.1)
	await d.say(Vector2(1760, ground_y - 470), PackedStringArray(["#Two flowers are open. Five buds are still shut."]))
	if not is_inside_tree():
		return
	Game.set_flag("aviary_told")
	d.close()
	beat = ""

func _maybe_talk() -> void:
	if Game.speech == null or Game.flags.get("maren_witnessed", false):
		return
	if Game.flags.get("cinder_following", false) or Game.flags.get("met_maren", false):
		return
	await get_tree().create_timer(0.1, false).timeout
	if not is_inside_tree() or Game.flags.get("met_maren", false) or Game.speech == null or Game.staged:
		return
	var lines: PackedStringArray = PackedStringArray()
	if Game.deaths > 0 and not Game.flags.get("death_acknowledged", false):
		lines.append("You have stood here before. The room pretends not to know.")
		Game.set_flag("death_acknowledged")
	var d := Game.director as Director
	beat = "waking"
	d.open()
	d.look(Vector2(524, ground_y - 132), 2.46, 0.78)
	d.gesture(0.74)
	await d.wait(1.36)
	d.look(Vector2(1150, ground_y - 166), 2.13, 1.74)
	lines.append("The fruit on the east bough is cracked.")
	await d.say(maren.global_position, lines)
	d.look(Vector2(862, ground_y - 196), 1.54, 1.45)
	d.gesture(1.0)
	await d.say(maren.global_position, PackedStringArray(["Take the lantern. Where it shines, the dream remembers itself."]))
	d.gesture(0.0)
	await d.say(maren.global_position, PackedStringArray(["Come back before the breath turns."]))
	Game.set_flag("met_maren")
	d.close()
	beat = ""
