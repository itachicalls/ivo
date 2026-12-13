extends Node2D

## Godot_v4.7-stable_win64_console.exe --path . --fixed-fps 60 --disable-vsync
##   --resolution 640x360 res://tools/enemy_review.tscn -- --tour
## Seed existing states, then let each actor tick normally against a real floor.
## Columns: rest, anticipation, execution, release, reaction, end pose.
class Mark extends Ivo:
	func _ready() -> void:
		add_to_group("player")
		process_mode = Node.PROCESS_MODE_DISABLED

	func hurt_from(_from: Vector2) -> void:
		pass

	func is_quiet() -> bool:
		return false

var cases := [
	[Wickling, 68, "prowl", "crouch", "pounce", "recover", "hurt", "death"],
	[InkBlot, 96, "prowl", "crouch", "lunge", "recover", "hurt", "death"],
	[MarginHound, 110, "pad", "crouch", "lunge", "recover", "hurt", "death"],
	[SnuffBeetle, 104, "graze", "notice", "charge", "skid", "turned", "death"],
	[WeirHeron, 262, "wait", "coil", "thrust", "spent", "reel", "death"],
	[BellMantis, 230, "idle", "wind_lunge", "lunge", "recover", "stagger", "death"],
	[HuskMoth, 150, "sleep", "aim", "dart", "recoil", "beam", "death"],
	[InkMoth, 150, "circle", "mark", "dive", "rise", "hurt", "death"],
	[MaskGull, 206, "circle", "mark", "dive", "landed", "reel", "death"],
	[Chorister, 540, "sing", "wind_gust", "gust", "wind_call", "provoke", "hush"],
	[DrownedBell, 250, "", "", "hurt", "", "hurt", ""],
	[MourningPear, 520, "", "telegraph", "live", "", "shudder", "open"],
	[Borrower, 110, "roam", "reach", "flee", "roam", "hurt", "death"],
	[SaltChorus, 240, "", "brace", "clap", "", "hurt", "death"],
	[Auditor, 340, "walk", "file", "stamp", "walk", "hurt", "death"],
	[DraftDaughter, 300, "sulk", "inhale", "wail", "dash", "winded", "death"],
	[Rehearsal, 280, "wait", "wind", "lunge", "recover", "stagger", "death"],
	[Registrar, 620, "sweep", "notice", "stamp", "lift", "seal", "fold"],
]

var mark := Mark.new()
var camera := Camera2D.new()
var stage: Node2D
var actor: Node2D
var focus := Vector2.ZERO
var offset := Vector2.ZERO
var distance := 1600.0
var failed := false

func _ready() -> void:
	if not SaveGame.testing():
		push_error("Requires --tour")
		get_tree().quit(1)
		return
	RenderingServer.set_default_clear_color(Color("4e465d"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tour_shots"))
	add_child(camera)
	add_child(mark)
	var ground := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10000, 40)
	col.shape = rect
	ground.add_child(col)
	ground.position.y = 20
	add_child(ground)
	var line := Line2D.new()
	line.points = PackedVector2Array([Vector2(-5000, 1), Vector2(5000, 1)])
	line.default_color = Color("696078")
	line.width = 1
	add_child(line)
	var sheet := Image.create_empty(1920, 1080, false, Image.FORMAT_RGB8)
	for index in cases.size():
		var test: Array = cases[index]
		stage = Node2D.new()
		add_child(stage)
		distance = 1600
		actor = test[0].new()
		var high := float(test[1])
		var flying := actor is MaskGull or actor is InkMoth or actor is HuskMoth
		offset = Vector2.ZERO if flying else Vector2(0, -high * 0.5)
		if flying or actor is DrownedBell:
			actor.position.y = -450
		if actor is DrownedBell:
			offset.y = 60
		if actor is Registrar:
			actor.sweep_from = -720
			actor.sweep_to = -260
		camera.zoom = Vector2.ONE * 720.0 / high
		stage.add_child(actor)
		for slot in 6:
			var cue: String = test[slot + 2]
			var frames := _cue(cue, slot)
			for tick in frames:
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			var image := get_viewport().get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			if get_viewport().use_hdr_2d:
				image.linear_to_srgb()
			image.resize(320, 180, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(image, Rect2i(0, 0, 320, 180), Vector2i(slot * 320, (index % 6) * 180))
			if cue == "death" and not test[0] in [BellMantis, DraftDaughter, Rehearsal]:
				if is_instance_valid(actor) or not _has_afterimage():
					failed = true
					push_error("Death did not leave only a painting: %d" % index)
				for tick in 30:
					await get_tree().physics_frame
				if _has_afterimage():
					failed = true
					push_error("Stranded painting: %d" % index)
		print("ENEMY_POSES ", index, " ", test.slice(2))
		if index % 6 == 5:
			var file := "res://tour_shots/enemy_pose_%d.png" % (index / 6)
			if sheet.save_png(file) != OK:
				failed = true
		stage.queue_free()
		await get_tree().process_frame
	# Fixed-fps review can finish before the audio thread drains the last
	# strike. Retire those voices in the fixture before exiting the engine.
	AudioBed.set_process(false)
	for voice in AudioBed.get_children():
		if voice is AudioStreamPlayer or voice is AudioStreamPlayer2D:
			voice.stop()
			voice.stream = null
	for frame in 12:
		await get_tree().process_frame
	print("ENEMY_REVIEW_FAIL" if failed else "ENEMY_REVIEW_OK")
	get_tree().quit(1 if failed else 0)

func _has_afterimage() -> bool:
	for child in stage.get_children():
		if child is MeshInstance2D:
			return true
	return false

func _physics_process(_delta: float) -> void:
	if is_instance_valid(actor):
		mark.position = Vector2(actor.position.x + distance, 0)
		Game.lantern_position = mark.position - Vector2(0, 90)

func _process(_delta: float) -> void:
	if is_instance_valid(actor):
		focus = actor.position + offset
	camera.position = focus
	camera.force_update_scroll()

func _cue(cue: String, slot: int) -> int:
	distance = 1600 if slot == 0 else 155
	var frames := 14
	match cue:
		"":
			distance = 1600
		"hurt", "death":
			actor.call("receive_hit", actor.position + Vector2(80, 0), 99 if cue == "death" else 1)
			if actor is BellMantis or actor is Rehearsal or actor is DraftDaughter:
				return 56
			return 14 if cue == "death" else 6
		"beam":
			actor.call("receive_beam", 0.17)
		"provoke", "fold", "hush":
			actor.call(cue)
			frames = 14 if cue == "provoke" else 75
		"telegraph", "live", "shudder":
			actor.set(cue, 0.4 if cue != "shudder" else 1.0)
		"open":
			actor.set("opened", true)
			frames = 64
		"seal":
			actor.call("_seal_opened", false)
		"brace":
			distance = 102
		"clap":
			distance = 59
			frames = 4
		_:
			actor.set("state", cue)
			if actor is Auditor:
				distance = 62 if cue == "stamp" else (105 if cue == "file" else 1600)
			elif actor is Borrower:
				Game.soot = 1
				if cue == "flee":
					actor.set("carry", 3.2)
					actor.set("cool", 2.6)
					actor.set("dir", -1.0)
			else:
				actor.set("timer", 0.47)
			if slot == 1 and not (actor is Auditor or actor is Borrower):
				actor.set("timer", 0.34)
			match cue:
				"coil":
					actor.set("dir", 1.0)
				"wind_lunge":
					actor.set("toward", 1.0)
				"pounce":
					actor.set("velocity", Vector2(330, -410))
					frames = 6
				"thrust", "lunge", "dash":
					actor.set("timer", 0.2)
					frames = 8
				"dart", "dive":
					actor.set("vel", Vector2(80, 380))
					if actor is HuskMoth:
						actor.set("dart_to", Vector2(0.2, 0.98))
				"stamp", "lift":
					if actor is Registrar:
						actor.set("timer", 0.26 if cue == "stamp" else 1.1)
						actor.set("stamp_x", -240)
						actor.get("stamp").visible = true
				"turned":
					actor.set("timer", 2.8)
	return frames
