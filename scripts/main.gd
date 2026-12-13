extends Node2D

const Encounters := preload("res://scripts/story/encounters.gd")
var awaiting_entrance := false

var player: Ivo
var cinder: CinderFollow
var speech: Speech
var hud: Hud
var current: SomnaRoom
var title: CanvasLayer
var paper: TextureRect
var director: Director
var running := false
var beginning := false
var tour_failures := 0

func _ready() -> void:
	_shell()
	var args := OS.get_cmdline_user_args()
	if "--simulate" in args:
		var code := await _simulate()
		await _finish_check(code)
		return
	if "--play" in args:
		var result := await _play()
		await _finish_check(result)
		return
	if "--tour" in args:
		await _tour("--phone" in args)
		await _finish_check(1 if tour_failures else 0)
		return
	_show_title()

func _finish_check(code: int) -> void:
	# At fixed FPS the test clock can outrun the audio thread. Let the last
	# voices leave the mixer before tearing down their playback resources.
	process_mode = Node.PROCESS_MODE_DISABLED
	AudioBed.set_process(false)
	for voice in AudioBed.get_children():
		if voice is AudioStreamPlayer or voice is AudioStreamPlayer2D:
			voice.stop()
	var until := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	get_tree().quit(code)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_hand_back()

## The phone's back gesture. A page steps back. The walk pauses. The title lets go.
func _hand_back() -> void:
	if director and director.showing():
		director.skip()
		return
	if title and is_instance_valid(title) and title.has_method("retreat"):
		if title.retreat():
			return
		get_tree().quit()
		return
	if hud and hud.has_method("retreat") and hud.retreat():
		return
	if running and hud:
		hud._set_paused(true)

func _shell() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("120a1a")
	env.glow_enabled = true
	# A phone cannot afford the desktop bloom. A smaller glow still lifts the lantern.
	if Handset.on:
		env.glow_intensity = 0.22
		env.glow_strength = 0.35
		env.glow_bloom = 0.02
		env.glow_hdr_threshold = 1.05
	else:
		env.glow_intensity = 0.5
		env.glow_strength = 0.8
		env.glow_bloom = 0.06
		env.glow_hdr_threshold = 0.92
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	speech = Speech.new()
	add_child(speech)
	Game.speech = speech
	hud = Hud.new()
	add_child(hud)
	paper = TextureRect.new()
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.modulate.a = 0.0
	paper.visible = false
	if ResourceLoader.exists(Art.PAPER):
		paper.texture = load(Art.PAPER)
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.add_child(paper)
	add_child(layer)
	director = Director.new()
	add_child(director)
	Game.director = director
	Game.travel_requested.connect(_on_travel)
	Game.revised.connect(_on_revised)

func _show_title() -> void:
	if title:
		title.queue_free()
	Game.staged = false
	if player:
		player.hide()
		player.process_mode = Node.PROCESS_MODE_DISABLED
		cinder.hide()
		cinder.process_mode = Node.PROCESS_MODE_DISABLED
		AudioBed.hold("beam_loop", false)
	AudioBed.set_room("title")
	var menu := preload("res://scripts/ui/title_menu.gd").new()
	title = menu
	add_child(menu)
	menu.start_game.connect(_begin)
	menu.show_names.connect(_names_from_title)

func _names_from_title() -> void:
	await director.credits()
	AudioBed.music(AudioBed.room_music("title"))

func _begin(fresh: bool) -> void:
	if beginning:
		return
	beginning = true
	var first := fresh or not SaveGame.has_save()
	if fresh:
		SaveGame.wipe()
	if first and not Game.flags.get("prologue_seen", false):
		# The title stays up behind the dark until the story has been told.
		await _prologue()
	if title:
		title.queue_free()
		title = null
	_ensure_actor()
	running = true
	beginning = false
	_go(Game.checkpoint_room, "default", Game.checkpoint_pos)

# What the world is, in four paintings, before the first room.
func _prologue() -> void:
	await director.panels([
		{"art": Art.PANEL_FIELD, "lines": ["#The world lay down, and has not woken."],
			"from": 1.0, "to": 1.21, "focus": Vector2(0.52, 0.45), "prelude": 1.65, "quiet": 0.56},
		{"art": Art.PANEL_KEEPERS, "lines": ["#Its nightmares hang in glass, like lamps."],
			"start": Vector2(0.26, 0.28), "from": 1.68, "to": 1.03, "cut": 1.05, "sound": "bell", "quiet": 0.32},
		{"art": Art.PANEL_LANTERN, "lines": ["#A keeper tends. A keeper does not ask."],
			"start": Vector2(0.46, 0.36), "focus": Vector2(0.52, 0.55), "source": Vector2(0.48, 0.65),
			"from": 1.13, "to": 1.74, "light": 0.55, "sound": "coat", "quiet": 0.44},
		{"art": Art.PANEL_CRACK, "lines": ["#Tonight, on the east bough, a fruit has cracked."],
			"focus": Vector2(0.51, 0.54), "from": 1.15, "to": 1.94, "cut": 0.16, "sound": "glass_fall",
			"quiet": 0.92, "prelude": 1.52, "move": 6.0},
	])
	Game.set_flag("prologue_seen")

func _ensure_actor() -> void:
	if player == null:
		player = Ivo.new()
		player.z_index = 8
		var camera := GameCamera.new()
		camera.name = "Camera"
		player.add_child(camera)
		add_child(player)
		cinder = CinderFollow.new()
		add_child(cinder)

func _on_travel(room_id: String, entrance: String) -> void:
	if room_id == "__title":
		running = false
		speech.hush(false)
		director.close()
		if current:
			current.queue_free()
			current = null
		_show_title()
		return
	if not running:
		return
	# A door is an overlap reported in the middle of the physics step. The
	# old room cannot be torn down, nor the new one's triggers built, until
	# that step has finished.
	call_deferred("_cross", room_id, entrance)

func _cross(room_id: String, entrance: String) -> void:
	if not running or Game.revising or Game.staged or director.mode != "":
		return
	await director.shut_door()
	_go(room_id, entrance)
	await director.open_door()

func _physics_process(_delta: float) -> void:
	if awaiting_entrance and running and current and not Game.staged:
		if Encounters.try_start(current, player, director):
			awaiting_entrance = false

func _go(room_id: String, entrance: String, override: Vector2 = Vector2(-99999, -99999)) -> void:
	if current:
		current.queue_free()
		current = null
	if speech:
		speech.hush()
	var made: SomnaRoom = _make_room(room_id)
	if made == null:
		return
	current = made
	add_child(current)
	move_child(current, 1)
	_ensure_actor()
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.show()
	cinder.process_mode = Node.PROCESS_MODE_INHERIT
	player.offer = 0.0
	player.gesture = 0.0
	player.hold_footing = false
	cinder.pending = ""
	var pos: Vector2 = current.spawns.get(entrance, current.spawns["default"])
	if override.x > -90000.0:
		pos = override
	player.global_position = pos
	player.velocity = Vector2.ZERO
	player.suspended = false
	player.flock.gather(pos + Vector2(0, -90))
	if cinder:
		cinder.global_position = pos
	var camera := player.get_node("Camera") as GameCamera
	camera.limit_left = 0
	camera.limit_top = int(current.view_top)
	camera.limit_right = int(current.room_size.x)
	camera.limit_bottom = int(current.room_size.y)
	camera.reset_smoothing()
	Game.room = current.room_id
	Game.travel_lock = 0.65
	Game.staged = director.mode == "crossing"
	awaiting_entrance = Encounters.ready_for(current)
	player.led = false
	if room_id != "nursery" and bool(Game.flags.get("lent_burst", false)):
		Game.set_flag("lent_burst", false)
	# The first step into a country names it, once.
	var region := str(Pages.REGION.get(current.room_id, ""))
	if region != "" and hud and not bool(Game.flags.get("card_" + region, false)):
		Game.set_flag("card_" + region)
		hud.chapter(str(Pages.NUMERAL[region]), str(Pages.PLACE[region]))
	camera.frame(current.view_zoom, current.view_lift)
	camera.reset_smoothing()
	AudioBed.set_room(current.room_id)

func _make_room(room_id: String) -> SomnaRoom:
	match room_id:
		"conservatory":
			return ConservatoryRoom.new()
		"descent":
			return DescentRoom.new()
		"glade":
			return GladeRoom.new()
		"tombs":
			return TombsRoom.new()
		"bridge":
			return BridgeRoom.new()
		"pear":
			return PearRoom.new()
		"weir":
			return WeirRoom.new()
		"nave":
			return NaveRoom.new()
		"loft":
			return LoftRoom.new()
		"choir":
			return ChoirRoom.new()
		"ink":
			return InkRoom.new()
		"ribs":
			return RibsRoom.new()
		"salt":
			return SaltRoom.new()
		"nursery":
			return NurseryRoom.new()
		"canopy":
			return CanopyRoom.new()
	return ConservatoryRoom.new()

func _on_revised() -> void:
	AudioBed.play("revise")
	AudioBed.hush(1.6)
	Game.add_trauma(0.8)
	if paper and paper.texture:
		paper.visible = true
		paper.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(paper, "modulate:a", 0.82, 0.25)
		tw.tween_property(paper, "modulate:a", 0.0, 0.55)
	if speech and player:
		speech.play(player.global_position + Vector2(0, -220), PackedStringArray(["#The page revises."]), Callable(), 1.3)
	await get_tree().create_timer(0.48).timeout
	if player == null:
		Game.revising = false
		return
	_go(Game.checkpoint_room, "default", Game.checkpoint_pos)
	player.iframe = 1.15
	Game.revising = false

func _missing() -> PackedStringArray:
	var miss := PackedStringArray()
	for path in Art.required():
		if not ResourceLoader.exists(path):
			miss.append(path)
	return miss

func _simulate() -> int:
	var miss := _missing()
	if not miss.is_empty():
		print("SIM_FAIL missing %d paintings" % miss.size())
		for path in miss:
			print("  ", path)
		return 1
	_ensure_actor()
	var room := DescentRoom.new()
	add_child(room)
	player.global_position = Vector2(400, room.ground_y - 4)
	for _i in 25:
		await get_tree().physics_frame
	if not player.is_on_floor():
		print("SIM_FAIL player did not find the floor at ", player.global_position)
		return 1
	var y0 := player.global_position.y
	player._jump(Feel.JUMP)
	for _i in 10:
		await get_tree().physics_frame
	if player.global_position.y > y0 - 30.0:
		print("SIM_FAIL jump rose only ", y0 - player.global_position.y)
		return 1
	for _i in 80:
		await get_tree().physics_frame
	# three-blow combo shatters a wickling
	var foe := Wickling.new()
	foe.position = player.global_position + Vector2(92, 0)
	room.add_child(foe)
	foe.set_physics_process(false)
	player.facing = 1.0
	var shattered_before := Game.shattered
	for _n in 3:
		player.strike_buffer = 0.2
		for _i in 26:
			await get_tree().physics_frame
		if not is_instance_valid(foe):
			break
	if is_instance_valid(foe) or Game.shattered != shattered_before + 1:
		print("SIM_FAIL lantern combo did not shatter the wickling")
		return 1
	# a strike from above bounces
	var bell := room.chime(player.global_position.x + 20.0, player.global_position.y - 60.0, 200.0)
	await get_tree().physics_frame
	player.global_position = bell.hit_center() + Vector2(-10, -40)
	player.velocity = Vector2(0, 200)
	player.strike_buffer = 0.2
	var bounced := false
	for _i in 20:
		await get_tree().physics_frame
		if player.velocity.y < -300.0:
			bounced = true
			break
	bell.queue_free()
	if not bounced:
		print("SIM_FAIL striking the chime-fruit from above did not bounce")
		return 1
	# vine
	var vine := SwingVine.new()
	vine.position = Vector2(700, 300)
	vine.length = 400
	vine.angle = 0.0
	room.add_child(vine)
	await get_tree().physics_frame
	player.global_position = vine.grip_point() + Vector2(0, 90)
	player.velocity = Vector2(220, 0)
	vine.grab(player)
	for _i in 20:
		await get_tree().physics_frame
	if not player.suspended or player.global_position.distance_to(vine.grip_point() + Vector2(0, 96)) > 8.0:
		print("SIM_FAIL vine did not carry Ivo")
		return 1
	vine._release()
	if player.suspended:
		print("SIM_FAIL vine did not let go")
		return 1
	vine.queue_free()
	for _i in 90:
		await get_tree().physics_frame
	# the cloak catches a blow, and a thrown shard finds a wickling
	player.global_position = Vector2(400, room.ground_y - 4)
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	player.iframe = 0.0
	Game.health = Game.health_max
	Input.action_press("guard")
	for _i in 4:
		await get_tree().physics_frame
	player.hurt_from(player.global_position + Vector2(60, -40))
	if Game.health != Game.health_max or not player.guarding:
		print("SIM_FAIL the cloak did not catch the blow, health ", Game.health, " guarding ", player.guarding)
		return 1
	Input.action_release("guard")
	player.iframe = 99999.0
	var shard_foe := Wickling.new()
	shard_foe.position = Vector2(520, room.ground_y)
	room.add_child(shard_foe)
	# Thrown the way Ivo throws: from the chest, a little above level, not at the body.
	# A straight shard passes over the wickling. The lock has to bend it down.
	var thrown_from := Vector2(460.0, room.ground_y - 88.0)
	GlassShot.cast(room, thrown_from, thrown_from + Vector2(420.0, -16.0), true)
	var stung := false
	for _i in 40:
		await get_tree().physics_frame
		if not is_instance_valid(shard_foe) or shard_foe.hp < 2:
			stung = true
			break
	if not stung:
		print("SIM_FAIL a shard of light did not reach the wickling")
		return 1
	if is_instance_valid(shard_foe):
		shard_foe.queue_free()
	player.iframe = 99999.0
	# walk the whole Descent
	player.iframe = 99999.0
	player.global_position = Vector2(300, room.ground_y - 4)
	player.velocity = Vector2.ZERO
	var crossed: bool = await _bot(5350.0, 70.0, [])
	if not crossed:
		print("SIM_FAIL bot could not cross the Descent, stopped at ", player.global_position)
		return 1
	room.queue_free()
	await get_tree().physics_frame
	# walk the Hollow Bridge, leaving light in each seed
	var bridge := BridgeRoom.new()
	add_child(bridge)
	Game.soot = 1.0
	player.global_position = Vector2(300, bridge.ground_y - 4)
	player.velocity = Vector2.ZERO
	crossed = await _bot(4700.0, 90.0, [640.0, 1830.0, 2910.0])
	if not crossed:
		print("SIM_FAIL bot could not cross the Bridge, stopped at ", player.global_position)
		return 1
	bridge.queue_free()
	await get_tree().physics_frame
	# both vines of the Glade, caught and let go by play
	var glade := GladeRoom.new()
	add_child(glade)
	player.global_position = Vector2(2300, glade.ground_y - 4)
	player.velocity = Vector2.ZERO
	for _i in 20:
		await get_tree().physics_frame
	var vines: Array[SwingVine] = []
	for node in get_tree().get_nodes_in_group("vine"):
		if node is SwingVine and glade.is_ancestor_of(node):
			vines.append(node as SwingVine)
	vines.sort_custom(func(a: SwingVine, b: SwingVine) -> bool: return a.position.x < b.position.x)
	if vines.size() != 2:
		print("SIM_FAIL the Glade should hang two vines, found ", vines.size())
		return 1
	if not await _swing_across(vines[0], 3060.0, 3400.0, 0.66):
		print("SIM_FAIL could not ride the first vine to the island, stopped at ", player.global_position)
		return 1
	if not await _swing_across(vines[1], 3980.0, 4700.0, 0.7):
		print("SIM_FAIL could not ride the second vine to the far ground, stopped at ", player.global_position)
		return 1
	glade.queue_free()
	await get_tree().physics_frame
	# the second leap clears the Tombs terrace
	var tombs := TombsRoom.new()
	add_child(tombs)
	Game.moth_burst = true
	player.global_position = Vector2(4480, tombs.ground_y - 4)
	player.velocity = Vector2.ZERO
	crossed = await _bot(5000.0, 20.0, [])
	if not crossed or player.global_position.y > TombsRoom.TERRACE + 10.0:
		print("SIM_FAIL second leap did not reach the terrace, stopped at ", player.global_position)
		return 1
	Game.moth_burst = false
	# a hand without keys listens by touching the thing itself
	var told := Interactable.new()
	told.position = Vector2(2500, tombs.ground_y)
	tombs.add_child(told)
	told.setup("", 120, PackedStringArray(["A smaller coat. The moths have not eaten it."]))
	player.global_position = Vector2(2450, tombs.ground_y - 4)
	player.velocity = Vector2.ZERO
	for _i in 12:
		await get_tree().physics_frame
	if player.listen_at(told.global_position + Vector2(400, -60)) or Game.talking:
		print("SIM_FAIL a touch far from the thing was heard as listening")
		return 1
	if not player.listen_at(told.global_position + Vector2(10, -60)) or not Game.talking:
		print("SIM_FAIL a touch on the thing did not open its line")
		return 1
	for _n in 2:
		speech.lock = 0.0
		speech.advance()
	if Game.talking or speech.active:
		print("SIM_FAIL the line did not close when advanced")
		return 1
	told.queue_free()
	for _i in 20:
		await get_tree().physics_frame
	# things with teeth must actually bite a keeper who stands still
	player.global_position = Vector2(1000, tombs.ground_y - 4)
	if not await _bitten(9.0):
		print("SIM_FAIL a wickling never hurt a keeper standing still")
		return 1
	player.global_position = Vector2(2960, tombs.ground_y - 4)
	if not await _bitten(12.0):
		print("SIM_FAIL the bell-mantis never hurt a keeper standing still")
		return 1
	tombs.queue_free()
	await get_tree().physics_frame
	var hall := PearRoom.new()
	add_child(hall)
	player.global_position = Vector2(2300, hall.ground_y - 4)
	if not await _bitten(10.0):
		print("SIM_FAIL the pear's roots never hurt a keeper standing still")
		return 1
	# the whole pear puzzle by play: three mirrors, the ledges, the seed
	player.global_position = Vector2(300, hall.ground_y - 4)
	player.velocity = Vector2.ZERO
	for _i in 20:
		await get_tree().physics_frame
	var grief_error: String = await _pear_by_play(hall)
	if grief_error != "":
		print("SIM_FAIL ", grief_error)
		return 1
	Game.set_flag("cinder_following", false)
	hall.queue_free()
	Game.health = Game.health_max
	player.iframe = 99999.0
	speech.hush()
	await get_tree().physics_frame
	player.set_physics_process(false)
	var mem := MemorySurface.new()
	add_child(mem)
	mem.build(Art.SPAN, Art.SPAN_SKETCH, 0, 420, 400)
	Game.lantern_position = mem.global_position
	Game.lantern_energy = 1.0
	Game.lantern_radius = 500.0
	await get_tree().physics_frame
	if mem.body == null or mem.body.collision_layer != 1:
		print("SIM_FAIL memory arch did not become solid")
		return 1
	mem.driven = true
	mem.forced = 0.0
	await get_tree().physics_frame
	await get_tree().create_timer(0.5).timeout
	if mem.solid:
		print("SIM_FAIL forgotten span stayed solid")
		return 1
	var wick := Wickling.new()
	add_child(wick)
	wick.global_position = Game.lantern_position
	var calmed_before := Game.calmed
	wick.receive_beam(1.0)
	if Game.calmed < calmed_before + 1 or not wick.calmed:
		print("SIM_FAIL wickling did not quiet")
		return 1
	var mantis := BellMantis.new()
	add_child(mantis)
	for _n in 12:
		mantis.receive_hit(Vector2.ZERO)
	if not bool(Game.flags.get("mantis_defeated", false)):
		print("SIM_FAIL mantis did not fold")
		return 1
	var span := MemorySurface.new()
	span.driven = true
	add_child(span)
	span.build(Art.SPAN, Art.SPAN_SKETCH, 2200, 2700, 400)
	var seed := LightSeed.new()
	add_child(seed)
	seed.targets = [span]
	for _step in 40:
		seed.receive_beam(0.05)
		seed._process(0.05)
	span._physics_process(0.05)
	if not span.solid:
		print("SIM_FAIL light seed did not hold the span")
		return 1
	var mirror := GlassMirror.new()
	add_child(mirror)
	mirror.receive_beam(2.0)
	if not mirror.locked:
		print("SIM_FAIL mirror did not lock")
		return 1
	var pear := MourningPear.new()
	add_child(pear)
	var mirrors: Array[GlassMirror] = [mirror]
	pear.bind(mirrors)
	pear._process(0.016)
	if pear.seed == null or not pear.seed.visible:
		print("SIM_FAIL pear did not offer the seed")
		return 1
	pear.note_spoken()
	if not bool(Game.flags.get("cinder_following", false)):
		print("SIM_FAIL cinder was not born")
		return 1
	pear.queue_free()
	player.set_physics_process(true)
	player.iframe = 99999.0
	Game.health = Game.health_max
	var chapter2 := await _chapter_two()
	if chapter2 != "":
		print("SIM_FAIL ", chapter2)
		return 1
	SaveGame.write_save()
	var rest := await _rest_of_the_book()
	if rest != "":
		print("SIM_FAIL ", rest)
		return 1
	print("SIM_OK floor jump combo pogo vine descent bridge vines terrace listen bite lunge sweep mirrors pearseed memory mercy mantis seed mirror birth aviary reflect armour gull heron ring verse ink ribs salt nursery canopy")
	SaveGame.wipe()
	return 0

# Runs to the lip, leaps, catches the vine on the way down, rides it out,
# lets go past `let_go` radians and steers onto the ground between the marks.
func _swing_across(vine: SwingVine, land_from: float, land_to: float, let_go: float, way: float = 1.0) -> bool:
	var deaths := Game.deaths
	var phase := 0
	var pressed_for := 0
	var aim := (land_from + land_to) * 0.5
	var ok := false
	Input.action_press("move_right" if way > 0.0 else "move_left")
	for _i in 60 * 22:
		await get_tree().physics_frame
		if Game.deaths != deaths:
			break
		var at := player.global_position
		# A knock can put him on a line before the leap. Ride the one that
		# crosses, and step off any other.
		if player.suspended and phase < 3:
			if player.ride == vine:
				Input.action_release("jump")
				phase = 3
			elif player.ride != null:
				player.ride._release()
		match phase:
			0:
				if player.is_on_floor() and not _probe(at + Vector2(58 * way, -20), 150.0):
					Input.action_press("jump")
					phase = 1
			1:
				# A vine in reach may take him on the way up, before the leap has turned.
				if player.suspended:
					Input.action_release("jump")
					phase = 3
				elif not player.is_on_floor() and player.velocity.y >= 0.0:
					Input.action_release("jump")
					phase = 2
			2:
				if player.suspended:
					Input.action_release("jump")
					phase = 3
				elif Input.is_action_pressed("jump"):
					pressed_for += 1
					if pressed_for > 5:
						Input.action_release("jump")
						pressed_for = 0
				elif vine.grip_point().distance_to(at + Vector2(0, -90)) < 150.0:
					Input.action_press("jump")
			3:
				var gx := vine.grip_point().x
				var over := gx > land_from + 24.0 and gx < land_to - 24.0
				# Let go while the line is still moving onto the far ground.
				# At the end of the swing it has stopped, and it would only catch him again.
				var toward := vine.ang_vel * way > 0.3
				if absf(vine.angle) > 1.02 and absf(vine.ang_vel) < 0.45:
					Input.action_release("move_left")
					Input.action_release("move_right")
				elif over and toward:
					vine._release()
					player.grab_lock = 0.9
					phase = 4
				elif absf(vine.angle) < 0.55:
					Input.action_press("move_right" if way > 0.0 else "move_left")
				elif not player.suspended:
					phase = 0
					Input.action_press("move_right" if way > 0.0 else "move_left")
			4:
				if player.suspended and player.ride == vine:
					phase = 3
				elif player.suspended and player.ride != null:
					player.ride._release()
				elif not player.suspended:
					Input.action_release("jump")
					InputDevice.set_move(clampf((aim - at.x) / 60.0, -1.0, 1.0))
					if player.is_on_floor() and at.x > land_from and at.x < land_to:
						ok = true
						break
					elif player.is_on_floor():
						phase = 0
						Input.action_press("move_right" if way > 0.0 else "move_left")
	for action in ["move_left", "move_right", "jump"]:
		Input.action_release(action)
	return ok

func _walk_to(x: float, seconds: float = 14.0) -> bool:
	var there := false
	for _i in int(seconds * 60.0):
		await get_tree().physics_frame
		var dx := x - player.global_position.x
		if absf(dx) < 14.0 and player.is_on_floor():
			there = true
			break
		InputDevice.set_move(clampf(dx / 40.0, -1.0, 1.0))
	InputDevice.set_move(0.0)
	return there

# One leap from where he stands onto a surface at `surface`, steering to `x`.
func _hop_to(x: float, surface: float) -> bool:
	Input.action_press("jump")
	var falling := false
	for i in 170:
		await get_tree().physics_frame
		if not falling and i > 3 and player.velocity.y >= 0.0:
			Input.action_release("jump")
			falling = true
		InputDevice.set_move(clampf((x - player.global_position.x) / 40.0, -1.0, 1.0))
		if falling and player.is_on_floor():
			break
	Input.action_release("jump")
	InputDevice.set_move(0.0)
	return player.is_on_floor() and absf(player.global_position.y - surface) < 20.0

# Faces right and holds the lantern on a mirror until it wakes.
func _pour(mirror: GlassMirror) -> bool:
	player.facing = 1.0
	Game.soot = 1.0
	Input.action_press("lantern")
	for _i in 300:
		await get_tree().physics_frame
		if mirror.locked:
			break
	Input.action_release("lantern")
	return mirror.locked

# A real key event, sent through the engine the way a keyboard sends it.
func _key(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)

# Presses the listening key (E) and reports whether somebody answered.
func _ask() -> bool:
	speech.hush()
	for _i in 14:
		await get_tree().physics_frame
	_key(KEY_E, true)
	for _i in 6:
		await get_tree().physics_frame
	_key(KEY_E, false)
	for _i in 3:
		await get_tree().physics_frame
	return Game.talking

# Reads a conversation to its end with real presses of the listening key.
func _read_on() -> bool:
	for _n in 70:
		if not Game.talking:
			return true
		_key(KEY_E, true)
		await get_tree().create_timer(0.08).timeout
		_key(KEY_E, false)
		await get_tree().create_timer(0.24).timeout
	return not Game.talking

# The whole Mourning Pear by play, from wherever the keeper stands on the
# pear room's floor. Returns what went wrong, or nothing.
func _pear_by_play(hall: SomnaRoom) -> String:
	var glasses: Array[GlassMirror] = []
	var grief: MourningPear = null
	for node in hall.get_children():
		if node is GlassMirror:
			glasses.append(node as GlassMirror)
		elif node is MourningPear:
			grief = node as MourningPear
	if glasses.size() != 3 or grief == null:
		return "the pear room should hold three mirrors and the pear"
	var floor_y: float = hall.ground_y
	if not await _walk_to(300.0) or not await _pour(glasses[0]):
		return "the near mirror would not wake from the ground, stood at %s" % player.global_position
	if not await _walk_to(1330.0) or not await _hop_to(1330.0, floor_y - 170.0):
		return "could not climb to the first ledge, stopped at %s" % player.global_position
	if not await _walk_to(1415.0) or not await _hop_to(1520.0, floor_y - 360.0):
		return "could not climb to the high ledge, stopped at %s" % player.global_position
	if not await _walk_to(1590.0) or not await _pour(glasses[1]):
		return "the high mirror would not wake from the ledge, stood at %s" % player.global_position
	if not await _walk_to(2800.0) or not await _pour(glasses[2]):
		return "the far mirror would not wake, stood at %s" % player.global_position
	for _i in 10:
		await get_tree().physics_frame
	if not grief.opened or grief.seed == null or not grief.seed.visible:
		return "three woken mirrors did not open the pear"
	if not await _walk_to(1800.0):
		return "could not walk back to the seed, stopped at %s" % player.global_position
	if not await _ask():
		return "the seed did not answer when asked"
	if not await _read_on() or not bool(Game.flags.get("cinder_following", false)):
		return "taking the seed did not bring Cinder"
	return ""

# Walks up to the bell-mantis and brings it down with the lantern alone.
func _fell_mantis(seconds: float) -> bool:
	var mantis: BellMantis = null
	for node in current.get_children():
		if node is BellMantis:
			mantis = node as BellMantis
	if mantis == null:
		return false
	for i in int(seconds * 60.0):
		await get_tree().physics_frame
		if bool(Game.flags.get("mantis_defeated", false)):
			break
		var dx := mantis.global_position.x - player.global_position.x
		if absf(dx) > 125.0:
			InputDevice.set_move(signf(dx))
		else:
			InputDevice.set_move(signf(dx) * 0.3)
		if i % 14 == 0 and absf(dx) < 170.0:
			Input.action_press("strike")
		elif i % 14 == 5:
			Input.action_release("strike")
	Input.action_release("strike")
	InputDevice.set_move(0.0)
	return bool(Game.flags.get("mantis_defeated", false))

# One unbroken run of the chapter through the real doors. The keeper is
# made unhurtable, because the walkers do not dodge; what this proves is
# that every room hands on to the next and every lock has its key.
func _play() -> int:
	var miss := _missing()
	if not miss.is_empty():
		print("PLAY_FAIL missing %d paintings" % miss.size())
		return 1
	_ensure_actor()
	running = true
	player.iframe = 99999.0
	_go("conservatory", "default")
	await get_tree().create_timer(1.2).timeout
	if not Game.talking:
		print("PLAY_FAIL Maren did not speak at the first waking")
		return 1
	if not await _read_on() or not bool(Game.flags.get("met_maren", false)):
		print("PLAY_FAIL Maren's lines would not end")
		return 1
	if not await _walk_to(690.0) or not await _ask() or not await _read_on():
		print("PLAY_FAIL the coat did not answer, stood at ", player.global_position)
		return 1
	if not await _bot(99999.0, 30.0, [], "descent"):
		print("PLAY_FAIL never left the conservatory, stopped at ", player.global_position)
		return 1
	print("PLAY conservatory")
	if not await _bot(99999.0, 80.0, [], "glade"):
		print("PLAY_FAIL never left the descent, stopped at ", player.global_position)
		return 1
	print("PLAY descent")
	if not await _bot(2300.0, 40.0, []):
		print("PLAY_FAIL could not reach the glade vines, stopped at ", player.global_position)
		return 1
	var vines: Array[SwingVine] = []
	for node in get_tree().get_nodes_in_group("vine"):
		if node is SwingVine and current.is_ancestor_of(node):
			vines.append(node as SwingVine)
	vines.sort_custom(func(a: SwingVine, b: SwingVine) -> bool: return a.position.x < b.position.x)
	if vines.size() != 2 or not await _swing_across(vines[0], 3060.0, 3400.0, 0.66) or not await _swing_across(vines[1], 3980.0, 4700.0, 0.7):
		print("PLAY_FAIL the glade vines did not carry, stopped at ", player.global_position)
		return 1
	if not await _bot(99999.0, 50.0, [], "tombs"):
		print("PLAY_FAIL never left the glade, stopped at ", player.global_position)
		return 1
	print("PLAY glade")
	if not await _bot(2900.0, 40.0, []):
		print("PLAY_FAIL could not reach the mantis, stopped at ", player.global_position)
		return 1
	if not await _fell_mantis(40.0):
		print("PLAY_FAIL the mantis would not fall to the lantern")
		return 1
	if not await _walk_to(4350.0, 20.0):
		print("PLAY_FAIL the gate did not open after the bell, stopped at ", player.global_position)
		return 1
	if not await _ask() or not await _read_on() or not Game.moth_burst:
		print("PLAY_FAIL the moths did not go into the cloak")
		return 1
	if not await _bot(99999.0, 60.0, [], "bridge"):
		print("PLAY_FAIL never left the tombs, stopped at ", player.global_position)
		return 1
	print("PLAY tombs")
	if not await _bot(99999.0, 100.0, [640.0, 1830.0, 2910.0], "pear"):
		print("PLAY_FAIL never crossed the bridge, stopped at ", player.global_position)
		return 1
	print("PLAY bridge")
	var grief_error: String = await _pear_by_play(current)
	if grief_error != "":
		print("PLAY_FAIL ", grief_error)
		return 1
	if cinder == null or not cinder.visible:
		print("PLAY_FAIL Cinder was born but does not follow")
		return 1
	print("PLAY pear")
	# The walk back, every room, through the same doors, the other way.
	if not await _bot(-99999.0, 40.0, [], "bridge", -1.0):
		print("PLAY_FAIL could not leave the pear, stopped at ", player.global_position)
		return 1
	if not await _bot(-99999.0, 100.0, [], "tombs", -1.0):
		print("PLAY_FAIL could not walk home over the bridge, stopped at ", player.global_position)
		return 1
	print("PLAY home: bridge")
	if not await _bot(-99999.0, 80.0, [], "glade", -1.0):
		print("PLAY_FAIL could not walk home through the tombs, stopped at ", player.global_position)
		return 1
	print("PLAY home: tombs")
	if not await _bot(4400.0, 40.0, [], "", -1.0):
		print("PLAY_FAIL could not reach the glade vines going home, stopped at ", player.global_position)
		return 1
	vines.clear()
	for node in get_tree().get_nodes_in_group("vine"):
		if node is SwingVine and current.is_ancestor_of(node):
			vines.append(node as SwingVine)
	vines.sort_custom(func(a: SwingVine, b: SwingVine) -> bool: return a.position.x < b.position.x)
	if vines.size() != 2 or not await _swing_across(vines[1], 3060.0, 3400.0, 0.62, -1.0) or not await _swing_across(vines[0], 2000.0, 2520.0, 0.74, -1.0):
		print("PLAY_FAIL the glade vines did not carry him home, stopped at ", player.global_position)
		return 1
	if not await _bot(-99999.0, 60.0, [], "descent", -1.0):
		print("PLAY_FAIL could not walk home through the glade, stopped at ", player.global_position)
		return 1
	print("PLAY home: glade")
	if not await _bot(-99999.0, 90.0, [], "conservatory", -1.0):
		print("PLAY_FAIL could not climb home through the descent, stopped at ", player.global_position)
		return 1
	print("PLAY home: descent")
	# Stop short of Maren, then step into the hall. The scene starts on its own.
	if not await _walk_to(1700.0):
		print("PLAY_FAIL could not reach the hall, stopped at ", player.global_position)
		return 1
	InputDevice.set_move(-1.0)
	var returned := false
	for _i in 300:
		await get_tree().physics_frame
		if Game.staged:
			returned = true
			break
	InputDevice.set_move(0.0)
	if not returned:
		print("PLAY_FAIL the return did not happen, at ", player.global_position)
		return 1
	if not await _read_on():
		print("PLAY_FAIL the return would not end")
		return 1
	if not bool(Game.flags.get("orchard_open", false)) or not Game.flags.get("maren_witnessed", false) or Game.talking:
		print("PLAY_FAIL the first flower did not open")
		return 1
	if not SaveGame.has_save():
		print("PLAY_FAIL nothing was saved")
		return 1
	print("PLAY_OK out: conservatory descent glade tombs bridge pear; home: bridge tombs glade descent; return sting; calmed %d, shattered %d, glints %d, revisions %d" % [Game.calmed, Game.shattered, Game.glints, Game.deaths])
	if "--book" in OS.get_cmdline_user_args():
		# Loaded when asked. A preload would fail the web build, which does not ship tools/.
		var walker = load("res://tools/book_walk.gd").new()
		var error: String = await walker.run(self)
		if not error.is_empty():
			print("BOOK_FAIL ", error)
			return 1
		print("BOOK_OK assisted journey through all 15 rooms to Tended")
	SaveGame.wipe()
	return 0

# Stands the keeper still, unguarded, and waits to be hurt.
func _bitten(seconds: float) -> bool:
	player.velocity = Vector2.ZERO
	player.iframe = 0.0
	Game.health = Game.health_max
	var deaths := Game.deaths
	var hurt := false
	for _i in int(seconds * 60.0):
		await get_tree().physics_frame
		if Game.health < Game.health_max or Game.deaths != deaths:
			hurt = true
			break
	Game.health = Game.health_max
	player.iframe = 99999.0
	return hurt

# The second chapter, by its pieces: each new room holds a keeper, a reflection can be
# stood on, armour turns over, the birds and the heron do bite, a ring waits to be
# learned, and both lies bring the true verse.
func _chapter_two() -> String:
	speech.hush()
	Game.staged = false
	player.suspended = false
	for id in ["weir", "nave", "loft", "choir"]:
		var stood := await _stands(id)
		if stood != "":
			return stood
	_go("weir", "default")
	var reflected := await _held_reflection()
	if reflected != "":
		return reflected
	var armour := await _armour_turns()
	if armour != "":
		return armour
	var bird := await _bird_hurts("gull")
	if bird != "":
		return bird
	var wader := await _bird_hurts("heron")
	if wader != "":
		return wader
	var learned := await _ring_learns()
	if learned != "":
		return learned
	return await _true_verse()

func _stands(id: String) -> String:
	_go(id, "default")
	player.suspended = false
	player.velocity = Vector2.ZERO
	player.global_position = current.spawns["default"]
	for _i in 45:
		await get_tree().physics_frame
	if Game.revising or not player.is_on_floor():
		return "%s did not hold the keeper, at %s" % [id, player.global_position]
	return ""

func _held_reflection() -> String:
	var cage: HangingCage = null
	for n in get_tree().get_nodes_in_group("reflection"):
		var one := n as HangingCage
		if one and absf(one.position.x - 1800.0) < 80.0:
			cage = one
	if cage == null:
		return "the weir has no reflection to remember"
	player.global_position = Vector2(1460, current.ground_y - 4.0)
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	Game.soot = 1.0
	for _i in 20:
		await get_tree().physics_frame
	if not player.is_on_floor():
		return "the keeper was not on the weir bank, at %s" % player.global_position
	Input.action_press("lantern")
	for _i in 60:
		await get_tree().physics_frame
		if cage.is_held():
			break
	Input.action_release("lantern")
	if not cage.is_held():
		return "lantern-light did not make the reflection bear weight"
	player.global_position = cage.foot() + Vector2(0, -14.0)
	player.velocity = Vector2.ZERO
	var borne := false
	for _i in 30:
		await get_tree().physics_frame
		if Game.revising:
			return "the keeper fell through the reflection"
		if player.is_on_floor() and player.global_position.y < cage.surface + 8.0:
			borne = true
			break
	if not borne:
		return "the held reflection did not bear the keeper, at %s" % player.global_position
	player.global_position = Vector2(400, current.ground_y - 4.0)
	player.velocity = Vector2.ZERO
	for _i in 20:
		await get_tree().physics_frame
	return ""

func _armour_turns() -> String:
	var shell := SnuffBeetle.new()
	shell.position = Vector2(700, current.ground_y)
	current.add_child(shell)
	for _i in 25:
		await get_tree().physics_frame
	shell.state = "charge"
	shell.dir = -1.0
	shell.velocity = Vector2.ZERO
	# Freeze it there. If it is allowed to charge, it runs past the cloak before the block lands.
	shell.set_physics_process(false)
	player.global_position = shell.global_position + Vector2(-46, -4)
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	player.iframe = 99999.0
	Game.health = Game.health_max
	Input.action_press("guard")
	for _i in 10:
		await get_tree().physics_frame
		if player.guarding:
			break
	player.hurt_from(shell.global_position)
	Input.action_release("guard")
	var turned := shell.on_back()
	var safe := Game.health == Game.health_max
	shell.queue_free()
	player.iframe = 99999.0
	if not turned or not safe:
		return "a cloak block did not turn the beetle, health %s" % Game.health
	return ""

func _bird_hurts(kind: String) -> String:
	player.global_position = Vector2(500, current.ground_y - 4.0)
	player.velocity = Vector2.ZERO
	player.iframe = 0.0
	Game.health = Game.health_max
	for _i in 15:
		await get_tree().physics_frame
	if kind == "gull":
		var gull := MaskGull.new()
		gull.position = player.global_position + Vector2(0, -100)
		current.add_child(gull)
		gull.state = "dive"
		gull.vel = Vector2(0, 500)
		gull.floor_y = current.ground_y
		gull.timer = 1.2
	else:
		var wader := WeirHeron.new()
		wader.position = player.global_position + Vector2(90, 0)
		current.add_child(wader)
		for _i in 20:
			await get_tree().physics_frame
		wader.state = "thrust"
		wader.dir = -1.0
		wader.timer = 0.3
		wader.struck = false
	var hurt := false
	for _i in 40:
		await get_tree().physics_frame
		if Game.health < Game.health_max:
			hurt = true
			break
	for n in current.get_children():
		if n is MaskGull or n is WeirHeron:
			(n as Node).queue_free()
	Game.health = Game.health_max
	player.iframe = 99999.0
	if not hurt:
		return "the %s never hurt a still keeper" % kind
	return ""

func _ring_learns() -> String:
	var hoop := PerchRing.new()
	hoop.position = Vector2(900, current.ground_y - 640.0)
	hoop.length = 280.0
	current.add_child(hoop)
	await get_tree().physics_frame
	Game.flags["pendulum"] = false
	if hoop.can_grab(player):
		hoop.queue_free()
		return "a ring could be caught before it was learned"
	Game.set_flag("pendulum")
	player.global_position = hoop.grip_point() + Vector2(0, 80)
	player.velocity = Vector2(60, 0)
	hoop.grab(player)
	var caught := player.suspended
	if caught:
		hoop._release()
	var let_go := not player.suspended
	player.suspended = false
	Game.flags["pendulum"] = false
	hoop.queue_free()
	if not caught:
		return "the learned ring did not catch the keeper"
	if not let_go:
		return "the ring did not let go"
	return ""

func _true_verse() -> String:
	_go("choir", "default")
	speech.hush()
	Game.staged = false
	player.iframe = 99999.0
	var lamp: SongPane = null
	var keeper: SongPane = null
	var name_pane: SongPane = null
	var bird: Chorister = null
	for n in current.get_children():
		if n is SongPane:
			var pane := n as SongPane
			if pane.kind == "lamp":
				lamp = pane
			elif pane.kind == "keeper":
				keeper = pane
			else:
				name_pane = pane
		elif n is Chorister:
			bird = n as Chorister
	if lamp == null or keeper == null or name_pane == null or bird == null:
		return "the choir is missing a window or its singer"
	lamp.receive_beam(2.0)
	if not lamp.dark or bird.darkened != 1 or bool(Game.flags.get("aviary_sung", false)):
		return "one darkened lie did not stir the song"
	keeper.receive_beam(2.0)
	for _i in 520:
		await get_tree().physics_frame
		if director.mode == "panels":
			director.skip()
		if bool(Game.flags.get("aviary_sung", false)) and not Game.staged and director.mode == "":
			break
	if not bool(Game.flags.get("aviary_true", false)):
		director.skip()
		Game.staged = false
		return "both lies did not bring the true verse"
	if name_pane.dark:
		return "the true verse put out the name"
	if not bool(Game.flags.get("pendulum", false)):
		return "the song did not teach the pendulum"
	Game.staged = false
	return ""

# The ink banks end where they look like they end, the wet things quiet and break,
# the page says what it has always said, and the far door stays shut until then.
func _ink_holds() -> String:
	var blots: Array[InkBlot] = []
	var moths: Array[InkMoth] = []
	var hound: MarginHound = null
	var page: Interactable = null
	for n in current.get_children():
		if n is InkBlot:
			blots.append(n)
		elif n is InkMoth:
			moths.append(n)
		elif n is MarginHound and hound == null:
			hound = n
		elif n is Interactable and not (n is PressedPage) and (n as Interactable).voice == "letter":
			page = n
	if blots.size() < 3:
		return "the ink page is missing its animals, found %d" % blots.size()
	if moths.size() < 2:
		return "the ink page is missing its moths, found %d" % moths.size()
	if hound == null:
		return "the ink page has no hound"
	if page == null or not page.source.is_valid():
		return "the ink page has no letter"
	var lines: PackedStringArray = page.source.call()
	if lines.size() != 2 or lines[0] != "The stroke is yours. It was always yours." or lines[1] != "A sentence will hold, if you write it with the moths.":
		return "the ink page did not say its lines"
	player.global_position = Vector2(1200, current.ground_y - 4.0)
	player.velocity = Vector2.ZERO
	for _i in 10:
		await get_tree().physics_frame
	if not player.is_on_floor():
		return "the near ink bank did not hold, at %s" % player.global_position
	player.global_position = Vector2(1620, current.ground_y - 8.0)
	player.velocity = Vector2.ZERO
	var y0 := player.global_position.y
	var dropped := false
	for _i in 24:
		await get_tree().physics_frame
		if Game.revising:
			return "the drop off the ink bank revised him"
		if player.global_position.y > y0 + 48.0 and not player.is_on_floor():
			dropped = true
			break
	if not dropped:
		return "the ink bank held him in the air at %s" % player.global_position
	player.velocity = Vector2.ZERO
	Game.set_flag("sentence", false)
	player.global_position = Vector2(4600, current.ground_y - 4.0)
	player.velocity = Vector2.ZERO
	Input.action_press("move_left")
	for _i in 16:
		await get_tree().physics_frame
		if current == null or current.room_id != "ink":
			Input.action_release("move_left")
			return "the ink door opened before the page was read"
	Input.action_release("move_left")
	player.velocity = Vector2.ZERO
	var blot := blots[0]
	var calmed_before := Game.calmed
	blot.receive_beam(1.0)
	if Game.calmed < calmed_before + 1 or not blot.calmed:
		return "a wet animal did not quiet"
	var shattered_before := Game.shattered
	var moth := moths[0]
	moth.receive_beam(1.0)
	if not moth.calmed:
		return "a moth of the page did not quiet"
	hound.receive_beam(2.0)
	if not hound.calmed:
		return "the hound did not quiet"
	var other := blots[1]
	other.receive_hit(other.global_position, 1)
	other.receive_hit(other.global_position, 1)
	await get_tree().physics_frame
	if is_instance_valid(other) or Game.shattered < shattered_before + 1:
		return "a wet animal would not break"
	return ""

# One room stood, one verb proved, and the three endings closed.
func _rest_of_the_book() -> String:
	player.iframe = 99999.0
	for id in ["ink", "ribs", "salt", "nursery", "canopy"]:
		var held := await _stands(id)
		if held != "":
			return held
	_go("ink", "default")
	player.iframe = 99999.0
	var ink_error := await _ink_holds()
	if ink_error != "":
		return ink_error
	Game.set_flag("sentence")
	player.facing = 1.0
	player.global_position = Vector2(1600, current.ground_y - 40.0)
	player.velocity = Vector2.ZERO
	var from_x := player.global_position.x
	player._sentence()
	var carried := false
	for _i in 10:
		await get_tree().physics_frame
		if player.global_position.x > from_x + 70.0:
			carried = true
			break
	if not carried:
		return "the sentence did not carry him, at %s" % player.global_position
	var stroke: InkStroke = null
	for n in get_tree().get_nodes_in_group("room")[0].get_children():
		if n is InkStroke and (n as InkStroke).life < 100.0:
			stroke = n
	if stroke == null:
		return "the sentence did not write a floor"
	player.sentence_t = 0.0
	player.global_position = stroke.global_position + Vector2(0, -36.0)
	player.velocity = Vector2.ZERO
	var held_ink := false
	for _i in 30:
		await get_tree().physics_frame
		if Game.revising:
			return "the written stroke dropped him"
		if player.is_on_floor() and player.global_position.y < current.ground_y - 2.0:
			held_ink = true
			break
	if not held_ink:
		return "the written stroke did not hold, at %s" % player.global_position
	_go("ribs", "default")
	player.iframe = 99999.0
	Game.set_flag("quiet")
	var auditor: Auditor = null
	for n in current.get_children():
		if n is Auditor:
			auditor = n
			break
	if auditor == null:
		return "the ribs have no auditor"
	player.global_position = auditor.global_position + Vector2(-200, -4)
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	Input.action_press("guard")
	var quiet := false
	for _i in 20:
		await get_tree().physics_frame
		player.velocity.x = 0.0
		if player.is_quiet():
			quiet = true
			break
	if not quiet:
		return "the cloak did not make the step quiet"
	var seen := false
	var health_before := Game.health
	for _i in 30:
		await get_tree().physics_frame
		player.velocity.x = 0.0
		if auditor.sees(player):
			seen = true
	Input.action_release("guard")
	if seen:
		return "a quiet step was still filed"
	if Game.health < health_before:
		return "the auditor filed a quiet step"
	_go("salt", "default")
	player.iframe = 99999.0
	Game.soot = 1.0
	var scene: Rehearsal = null
	for n in current.get_children():
		if n is Rehearsal:
			scene = n
			break
	if scene == null:
		return "the salt stage has no scene"
	scene.timer = 99.0
	player.global_position = scene.global_position + Vector2(-90, -4)
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	player.guard_pool = 1.0
	Input.action_press("guard")
	Input.action_press("lantern")
	for _i in 8:
		await get_tree().physics_frame
	var hp := Game.health
	# One caught line staggers the scene. It takes three before there is no scene left.
	scene.strike_now()
	if scene.broken or scene.catches != 1:
		Input.action_release("guard")
		Input.action_release("lantern")
		return "one caught line should stagger the scene, and it counted %d" % scene.catches
	for _n in 2:
		for _i in 3:
			await get_tree().physics_frame
		scene.strike_now()
	Input.action_release("guard")
	Input.action_release("lantern")
	if not scene.broken or not bool(Game.flags.get("parry", false)):
		return "the cloak and the lantern did not catch the line"
	if Game.health < hp:
		return "the caught line still landed"
	# The hall of record: a lamp that reads, a quiet step it cannot, and three seals.
	_go("ribs", "default")
	player.iframe = 99999.0
	var clerk: Registrar = null
	var seals: Array[WaxSeal] = []
	for n in current.get_children():
		if n is Registrar:
			clerk = n
		elif n is WaxSeal:
			seals.append(n)
	if clerk == null or seals.size() != 3:
		return "the hall of record is missing its clerk or its seals, found %d" % seals.size()
	# The cloak comes down first: the last room left it raised.
	for _i in 4:
		await get_tree().physics_frame
	player.global_position = Vector2(clerk.gaze_x, current.ground_y - 4.0)
	player.velocity = Vector2.ZERO
	if not clerk.reads(player):
		return "the lamp did not read a keeper standing in it"
	player.guard_pool = 1.0
	Input.action_press("guard")
	var unread := false
	for _i in 20:
		await get_tree().physics_frame
		player.velocity.x = 0.0
		player.global_position.x = clerk.gaze_x
		if player.is_quiet() and not clerk.reads(player):
			unread = true
			break
	Input.action_release("guard")
	if not unread:
		return "the lamp still read a quiet step"
	seals[0].receive_hit(seals[0].global_position + Vector2(-60, 0), 1)
	seals[0].receive_hit(seals[0].global_position + Vector2(-60, 0), 1)
	seals[1].receive_beam(2.0)
	if clerk.folded:
		return "the record closed with a seal still on it"
	seals[2].receive_beam(2.0)
	if not clerk.folded or not bool(Game.flags.get("registrar", false)):
		return "three open seals did not close the record"
	# The Draft: a reach turned by the cloak leaves her winded, and light held on her then keeps her.
	_go("nursery", "default")
	player.iframe = 99999.0
	var sister: DraftDaughter = null
	for n in current.get_children():
		if n is DraftDaughter:
			sister = n
	if sister == null:
		return "the nursery has no draft"
	sister.receive_beam(1.0)
	if sister.done:
		return "the draft was kept before she was winded"
	player.global_position = sister.global_position + Vector2(-70, -4)
	player.velocity = Vector2.ZERO
	player.facing = 1.0
	player.guard_pool = 1.0
	Input.action_press("guard")
	for _i in 8:
		await get_tree().physics_frame
	sister._grab(player)
	Input.action_release("guard")
	if sister.state != "winded":
		return "the cloak did not turn the draft's reach, she is %s" % sister.state
	var kept_before := Game.calmed
	sister.receive_beam(2.0)
	if not sister.done or not sister.kept or Game.calmed != kept_before + 1 or not bool(Game.flags.get("draft_done", false)):
		return "light held on the winded draft did not keep her"
	if not sister.ready_to_speak():
		return "the kept draft has nothing to say"
	_go("nursery", "default")
	player.iframe = 99999.0
	var nursery := current as NurseryRoom
	if nursery == null:
		return "the nursery did not build"
	nursery._borrow()
	if not bool(Game.flags.get("lend", false)) or not bool(Game.flags.get("lent_burst", false)):
		return "the borrower did not take the second leap"
	# The room before this one is still leaving the tree, so the road is asked of this room.
	var road: StaticBody2D = nursery.path
	if road == null or not road.is_in_group("lent_path") or road.collision_layer == 0:
		return "the lent road did not appear"
	player.global_position = road.global_position + Vector2(400, -40)
	player.velocity = Vector2.ZERO
	var on_road := false
	for _i in 30:
		await get_tree().physics_frame
		if player.is_on_floor() and player.global_position.y < current.ground_y - 2.0:
			on_road = true
			break
	if not on_road:
		return "the lent road did not hold, at %s" % player.global_position
	_go("canopy", "default")
	player.iframe = 99999.0
	var canopy := current as CanopyRoom
	if canopy == null:
		return "the canopy did not build"
	# The stage is kept after each ending here, so the next one can be played on it.
	canopy.curtain = false
	var top := Vector2(1560, canopy.ground_y - CanopyRoom.HIGH - 4.0)
	player.global_position = top
	player.velocity = Vector2.ZERO
	for _i in 30:
		await get_tree().physics_frame
	if Game.revising or not player.is_on_floor() or absf(player.global_position.y - top.y) > 40.0:
		return "the root under the eye did not hold the keeper, at %s" % player.global_position
	await _clear_stage()
	canopy._end_tended()
	if await _skip_panels() != "" or not bool(Game.flags.get("ending_tended", false)):
		return "turning away did not tend the crack"
	await _clear_stage()
	canopy._end_spoken()
	if await _skip_panels() != "" or not bool(Game.flags.get("ending_spoken", false)):
		return "the eye did not take the spoken name"
	Game.calmed = 4
	Game.syllables = 2
	Game.set_flag("sentence")
	Game.set_flag("quiet")
	Game.set_flag("parry")
	Game.set_flag("lend")
	await _clear_stage()
	canopy._end_shared()
	if await _skip_panels() != "" or not bool(Game.flags.get("ending_shared", false)):
		return "the moths did not share the name"
	Game.staged = false
	Input.action_release("guard")
	Input.action_release("lantern")
	Input.action_release("move_left")
	Input.action_release("move_right")
	return await _routes_hold()

# Every leap the later rooms ask for, made with one jump from the edge of one surface onto the
# next. The weather is rested and the drifting roots are held where a keeper would wait for them.
func _routes_hold() -> String:
	for id: String in ["ribs", "salt", "nursery", "canopy"]:
		_go(id, "default")
		player.iframe = 99999.0
		for _i in 4:
			await get_tree().physics_frame
		for n in current.get_children():
			if n is WindGust:
				(n as WindGust).set_physics_process(false)
		var steps: Array[Dictionary] = current.route
		if steps.size() < 2:
			return "%s has no path marked" % id
		for i in range(1, steps.size()):
			var a: Dictionary = steps[i - 1]
			var b: Dictionary = steps[i]
			if not bool(b["hop"]):
				continue
			var from_body := a["body"] as DriftLedge
			var to_body := b["body"] as DriftLedge
			if from_body != null and from_body == to_body:
				continue
			for pose: Dictionary in [a, b]:
				var body := pose["body"] as DriftLedge
				if body:
					body.set_physics_process(false)
					body.position = body.origin + (pose["offset"] as Vector2)
			var p: Vector2 = a["at"]
			var q: Vector2 = b["at"]
			var way := signf(q.x - p.x)
			if way == 0.0:
				way = 1.0
			player.global_position = Vector2(p.x + way * (float(a["half"]) - 26.0), p.y - 4.0)
			player.velocity = Vector2.ZERO
			for _i in 12:
				await get_tree().physics_frame
			if Game.revising or not player.is_on_floor():
				return "%s: nothing to stand on at step %d, at %s" % [id, i - 1, player.global_position]
			if not await _hop_to(q.x - way * float(b["half"]) * 0.4, q.y):
				return "%s: one leap does not reach step %d, he is at %s and wanted %s" % [id, i, player.global_position, q]
	return ""

func _clear_stage() -> void:
	if speech:
		speech.hush()
	if director and director.mode != "":
		director.skip()
	for _i in 90:
		await get_tree().physics_frame
		if director == null or (director.mode == "" and not Game.staged):
			break
	Game.staged = false

func _skip_panels() -> String:
	# An ending is its paintings and then the names. Both are passed over, and the stage is let go.
	var saw := false
	var named := false
	for _i in 600:
		await get_tree().physics_frame
		if director and director.mode == "panels":
			saw = true
			director.skip()
		elif director and director.mode == "credits":
			named = true
			director.skip()
		if saw and director.mode == "" and not Game.staged:
			return "" if named else "the ending closed without the names"
	return "the ending would not close"

# The parts of the book a walk through the rooms does not show: the title once endings are
# known, a country's name card, the pause and its pages, and each painting of the three endings.
func _tour_finale() -> void:
	SaveGame.endings.assign(["spoken", "shared"])
	_show_title()
	await get_tree().create_timer(0.6).timeout
	await _snap("title_endings")
	SaveGame.endings.clear()
	if title:
		title.queue_free()
		title = null
	running = true
	_go("canopy", "default")
	speech.hush()
	await get_tree().create_timer(3.0).timeout
	await _snap("card")
	for id: String in ["orchard", "ink", "salt"]:
		Game.set_flag("page_" + id)
	hud._set_paused(true)
	await get_tree().create_timer(0.3).timeout
	await _snap("pause")
	hud.pause_layer._activate("pages", 0)
	await get_tree().create_timer(0.3).timeout
	await _snap("pages")
	hud._set_paused(false)
	var cards := [
		["end_voice", Art.PANEL_VOICE, "The voice comes home to the throat."],
		["end_dawn", Art.PANEL_DAWN, "It comes as a kindness. The lamps go out one at a time."],
		["end_children", Art.PANEL_CHILDREN, "One of them was a word. Now there is the rest to learn."],
		["end_moths", Art.PANEL_MOTHS, "The name is broken into moths."],
		["end_rain", Art.PANEL_RAIN, "She opens only her eyes. Light rains."],
		["end_door", Art.PANEL_DOOR, "The coat is on the hook. The door is open onto real air."],
		["end_glass", Art.PANEL_GLASS, "The crack closes. She stays inside the glass."],
		["end_keeper", Art.PANEL_KEEPER, "A keeper tends. A keeper does not ask."],
		["memory_hands", Art.PANEL_HANDS, "She did not make a mouth."],
	]
	for one: Array in cards:
		await _tour_card(str(one[0]), str(one[1]), str(one[2]))

# One painted card from the story, or the names, held long enough to photograph and then passed over.
func _tour_card(file: String, art: String, line: String) -> void:
	if art == "":
		director.credits()
	else:
		director.panels([{"art": art, "lines": ["#" + line], "drift": Vector2(0.04, 0.02)}])
	# Long enough for a line to finish, and for the names to rise onto the sky.
	await get_tree().create_timer(4.6 if art == "" else 2.4).timeout
	speech.hush()
	await _snap(file)
	director.skip()
	for _i in 100:
		await get_tree().physics_frame
		if not director.showing():
			break
	AudioBed.music("moment")

func _probe(from: Vector2, depth: float) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, depth), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

# A plain walker: goes right, leaps gaps and walls, settles onto whatever is
# under it, leaps again in the air if the moths allow, and stops to pour
# light wherever `pours` says to.
func _bot(goal_x: float, limit: float, pours: Array, until_room: String = "", way: float = 1.0) -> bool:
	var deaths := Game.deaths
	var frames := int(limit * 60.0)
	var holding := false
	var pour_left := 0.0
	var poured := 0
	var ok := false
	var stride := "move_right" if way > 0.0 else "move_left"
	for _i in frames:
		await get_tree().physics_frame
		if Game.deaths != deaths:
			break
		if until_room != "" and current != null and current.room_id == until_room:
			ok = true
			break
		var at := player.global_position
		if (at.x - goal_x) * way >= 0.0 and player.is_on_floor():
			ok = true
			break
		if pour_left > 0.0:
			pour_left -= 1.0 / 60.0
			if pour_left <= 0.0:
				Input.action_release("lantern")
			continue
		if poured < pours.size() and at.x >= float(pours[poured]) and player.is_on_floor():
			poured += 1
			pour_left = 1.5
			Input.action_release(stride)
			Input.action_press("lantern")
			continue
		var go := true
		if player.is_on_floor():
			Input.action_release("burst")
			var ahead := _probe(at + Vector2(58 * way, -20), 150.0)
			if not ahead or player.is_on_wall():
				if not holding:
					Input.action_press("jump")
					holding = true
			elif holding:
				Input.action_release("jump")
				holding = false
		else:
			if player.velocity.y > 0.0:
				if holding:
					Input.action_release("jump")
					holding = false
				if _probe(at + Vector2(0, -10), 420.0) and not player.is_on_wall():
					go = false
			if player.velocity.y > -60.0 and player.is_on_wall() and Game.moth_burst and not player.burst_used and not Input.is_action_pressed("burst"):
				Input.action_press("burst")
		if go:
			Input.action_press(stride)
		else:
			Input.action_release(stride)
	for action in ["move_left", "move_right", "jump", "lantern", "burst"]:
		Input.action_release(action)
	return ok

func _snap(file: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.get_format() != Image.FORMAT_RGBA8:
		if image.get_width() > 1100 and not ("--full" in OS.get_cmdline_user_args()):
			image.resize(960, 540, Image.INTERPOLATE_BILINEAR)
		image.convert(Image.FORMAT_RGBAF)
		var w := image.get_width()
		var h := image.get_height()
		var data := image.get_data().to_float32_array()
		var out := PackedByteArray()
		out.resize(w * h * 3)
		for i in w * h:
			for c in 3:
				var v := clampf(data[i * 4 + c], 0.0, 1.0)
				v = v * 12.92 if v <= 0.0031308 else 1.055 * pow(v, 1.0 / 2.4) - 0.055
				out[i * 3 + c] = int(v * 255.0 + 0.5)
		image = Image.create_from_data(w, h, false, Image.FORMAT_RGB8, out)
	var error := image.save_png(ProjectSettings.globalize_path("res://tour_shots/%s.png" % file))
	if error != OK:
		push_error("Cannot save capture %s: %s" % [file, error_string(error)])
		tour_failures += 1
		return
	print("TOUR ", file)

func _tour(phone: bool) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tour_shots"))
	if phone:
		DisplayServer.window_set_size(Vector2i(1024, 480))
		Game.force_touch = true
		Handset.on = true
		Handset.measure()
	else:
		DisplayServer.window_set_size(Vector2i(1280, 720))
	_ensure_actor()
	running = true
	player.iframe = 99999.0
	var args := OS.get_cmdline_user_args()
	var only := ""
	for arg in args:
		if arg.begins_with("--room="):
			only = arg.substr(7)
	if only == "menus":
		var menus = load("res://tools/menu_tour.gd").new()
		tour_failures += await menus.run(self, phone)
		SaveGame.wipe()
		return
	if only == "motion":
		await _motion_strip()
		SaveGame.wipe()
		return
	if only in ["birth", "cinema"]:
		var reel = load("res://tools/cinema_tour.gd").new()
		await reel.run(self, only, phone)
		tour_failures += reel.failures
		SaveGame.wipe()
		return
	var rooms: Array[String] = ["conservatory", "descent", "glade", "tombs", "bridge", "pear", "weir", "nave", "loft", "choir", "ink", "ribs", "salt", "nursery", "canopy"]
	var tag := "phone_" if phone else ""
	var camera := player.get_node("Camera") as GameCamera
	var landscapes := "--landscapes" in args
	# These tours bypass the first title tap that selects touch prompts.
	if phone and (landscapes or only in ["conservatory", "runes"]):
		InputDevice.last = "touch"
	if landscapes:
		# Use the authored walk marks after the chapter titles have passed.
		tag += "place_"
		Game.flags.met_maren = true
		for region in Pages.ORDER:
			Game.flags["card_" + region] = true
	elif only == "" or only == "title":
		await get_tree().create_timer(0.3).timeout
		_show_title()
		await get_tree().create_timer(0.5).timeout
		await _snap("%stitle" % tag)
		if phone:
			# Wake the game the way a hand on glass would: a touch on the first row.
			running = false
			var wake := title.find_child("Wake", true, false) as Control
			var mid := wake.get_global_rect().get_center() if wake else get_viewport().get_visible_rect().size * Vector2(0.5, 0.5)
			_touch_hud(mid, true, 5)
			await get_tree().create_timer(0.1).timeout
			_touch_hud(mid, false, 5)
			# The first waking tells the prologue. Pass over it, then wait until the hall is up.
			var waited := 0.0
			while waited < 8.0 and not (title == null and running and current != null):
				if director.mode == "panels":
					var pass_at := director.pass_label.get_global_rect().get_center()
					_touch_hud(pass_at, true, 5)
					_touch_hud(pass_at, false, 5)
				await get_tree().create_timer(0.1).timeout
				waited += 0.1
			var started := title == null and running and current != null
			# Follow the skip into Maren's first conversation and finish it by hand.
			for i in 36:
				if not started or Game.flags.get("met_maren", false):
					break
				if speech.active:
					_touch_hud(mid, true, 5)
					_touch_hud(mid, false, 5)
				await get_tree().create_timer(0.34).timeout
			var woke := not Game.staged and bool(Game.flags.get("met_maren", false))
			print("TOUCH_TITLE started=%s device=%s waking=%s" % [started, InputDevice.last, woke])
			if not started or not woke:
				tour_failures += 1
				SaveGame.wipe()
				return
			running = true
			player.iframe = 99999.0
		if title:
			title.queue_free()
			title = null
	if not phone and only == "" and not landscapes:
		await _tour_card("prologue", Art.PANEL_FIELD, "The world lay down, and has not woken.")
		await _tour_card("credits", "", "")
	if not phone and only == "finale":
		await _tour_finale()
	if phone and not landscapes and (only == "" or only == "conservatory"):
		await _phone_listen()
	if phone and not landscapes and (only == "" or only == "runes"):
		await _phone_runes()
	for room_id in rooms:
		if only != "" and only != room_id:
			continue
		_go(room_id, "default")
		# The static atlas moves between landmarks. Only the cinema reel
		# should trigger the one-off moving introductions.
		awaiting_entrance = false
		speech.hush()
		var points: Array[Vector2] = []
		points.assign(current.tour)
		if points.is_empty():
			points.append(current.spawns["default"])
		if phone and not landscapes:
			points.resize(mini(points.size(), 2))
		var index := 0
		for point in points:
			player.global_position = point + Vector2(0, -3)
			player.velocity = Vector2.ZERO
			player.flock.gather(point + Vector2(0, -90))
			camera.reset_smoothing()
			await get_tree().create_timer(0.9).timeout
			speech.hush()
			await _snap("%s%s_%d" % [tag, room_id, index])
			index += 1
		if landscapes and (current == null or current.room_id != room_id or Game.staged or Game.revising):
			push_error("Unexpected interruption of " + room_id)
			tour_failures += 1
	if not landscapes and not phone and (only == "" or only == "action"):
		await _action_strip()
	SaveGame.wipe()

# Sends a real touch event through the engine at a place in the world.
func _touch_world(world: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 4
	ev.pressed = pressed
	ev.position = get_viewport().get_final_transform() * (get_viewport().get_canvas_transform() * world)
	Input.parse_input_event(ev)

# Phone only: touch the coat, read its line with the bars in, touch it away.
func _phone_listen() -> void:
	_go("conservatory", "default")
	Game.set_flag("met_maren")
	speech.hush()
	var camera := player.get_node("Camera") as GameCamera
	player.global_position = Vector2(640, current.ground_y - 3)
	camera.reset_smoothing()
	await get_tree().create_timer(1.6).timeout
	await _snap("phone_hint")
	speech.hush()
	var coat := Vector2(700, current.ground_y - 70.0)
	_touch_world(coat, true)
	await get_tree().create_timer(0.1).timeout
	_touch_world(coat, false)
	var opened := Game.talking
	await get_tree().create_timer(1.6).timeout
	await _snap("phone_listen")
	for _n in 3:
		_touch_world(coat + Vector2(300, -200), true)
		await get_tree().create_timer(0.1).timeout
		_touch_world(coat + Vector2(300, -200), false)
		await get_tree().create_timer(0.3).timeout
	print("TOUCH_LISTEN opened=%s closed=%s" % [opened, not Game.talking])
	if not opened or Game.talking:
		tour_failures += 1
	speech.hush()

# Sends a real touch at a place on the HUD canvas.
func _touch_hud(at: Vector2, pressed: bool, finger: int) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.pressed = pressed
	ev.position = get_viewport().get_final_transform() * at
	Input.parse_input_event(ev)

# Phone only: every rune is driven by real touches, several fingers at once.
func _phone_runes() -> void:
	_go("descent", "default")
	speech.hush()
	var camera := player.get_node("Camera") as GameCamera
	player.global_position = Vector2(420, current.ground_y - 3)
	camera.reset_smoothing()
	await get_tree().create_timer(0.8).timeout
	var leap: Vector2 = (hud.buttons["jump"] as Sprite2D).position
	var lamp: Vector2 = (hud.buttons["lantern"] as Sprite2D).position
	_touch_hud(leap, true, 1)
	await get_tree().create_timer(0.12).timeout
	var leapt := player.velocity.y < -100.0
	_touch_hud(leap, false, 1)
	await get_tree().create_timer(1.0).timeout
	_touch_hud(lamp, true, 2)
	await get_tree().create_timer(0.3).timeout
	_touch_hud(leap, true, 1)
	await get_tree().create_timer(0.1).timeout
	_touch_hud(leap, false, 1)
	await get_tree().create_timer(0.9).timeout
	var kept := Input.is_action_pressed("lantern") and player.beaming
	var thumb := hud.ring.position
	var pushed := thumb + Vector2(hud.stick_throw, 0.0)
	_touch_hud(thumb, true, 0)
	await get_tree().create_timer(0.05).timeout
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = get_viewport().get_final_transform() * pushed
	Input.parse_input_event(drag)
	await get_tree().create_timer(0.5).timeout
	var walked := player.velocity.x > 60.0
	await _snap("phone_runes")
	_touch_hud(pushed, false, 0)
	_touch_hud(lamp, false, 2)
	await get_tree().create_timer(0.2).timeout
	var let_go := not Input.is_action_pressed("lantern") and not Input.is_action_pressed("move_right")
	_touch_hud(hud.mask.position + hud.mask.size * 0.5, true, 3)
	await get_tree().create_timer(0.1).timeout
	_touch_hud(hud.mask.position + hud.mask.size * 0.5, false, 3)
	await get_tree().create_timer(0.3).timeout
	var held_breath := get_tree().paused
	await _snap("phone_pause")
	var resume_at := hud.pause_layer.leaf.rows[0].get_global_rect().get_center()
	_touch_hud(resume_at, true, 3)
	await get_tree().create_timer(0.1).timeout
	_touch_hud(resume_at, false, 3)
	await get_tree().create_timer(0.2).timeout
	var resumed := not get_tree().paused
	get_tree().paused = false
	print("TOUCH_RUNES leap=%s lantern_kept=%s stick=%s released=%s pause=%s resume=%s" % [leapt, kept, walked, let_go, held_breath, resumed])
	if not (leapt and kept and walked and let_go and held_breath and resumed):
		tour_failures += 1

func _motion_strip() -> void:
	# Follow the real controller at a fixed scale for side-by-side foot,
	# cloth and wick checks. No teleports between the sampled poses.
	Game.flags.met_maren = true
	_go("conservatory", "default")
	speech.hush()
	player.global_position = Vector2(3120, current.ground_y - 2)
	var camera := player.get_node("Camera") as GameCamera
	camera.set_physics_process(false)
	camera.position_smoothing_enabled = false
	camera.position = Vector2(0, -98)
	camera.zoom = Vector2.ONE * 3.05
	hud.hide()
	await get_tree().create_timer(0.6).timeout
	var reel := "--reel" in OS.get_cmdline_user_args()
	if reel:
		DisplayServer.window_set_size(Vector2i(640, 360))
		await get_tree().process_frame
	var frames := [0, 10, 19, 27, 32, 36, 41, 44, 47, 52, 60, 70, 80, 85, 89, 94, 102, 108, 113, 120,
		125, 127, 129, 132, 135, 137, 139, 142, 146, 148, 152, 160]
	for tick in 164:
		match tick:
			5: Input.action_press("move_right", 0.45)
			23: Input.action_press("move_right")
			42:
				Input.action_release("move_right")
				Input.action_press("move_left")
			55: Input.action_press("jump")
			69:
				Input.action_release("jump")
				Input.action_release("move_left")
			92: Input.action_press("lantern")
			105: Input.action_press("move_right")
			109: Input.action_release("move_right")
			110: Input.action_release("lantern")
			124, 134, 144: Input.action_press("strike")
			125, 135, 145: Input.action_release("strike")
		await get_tree().process_frame
		if reel:
			await _snap("reel_%03d" % tick)
		elif tick in frames:
			await _snap("motion_%03d" % tick)
		if player.beaming:
			var aligned := player.beam.global_transform.x.x * player.facing > 0.0
			if not aligned or player.beam.global_position.distance_to(player.lantern_point()) > 0.1:
				push_error("The stream left the wick or pointed backwards.")
				tour_failures += 1
	if not player.is_on_floor() or player.open_light > 0.05 or player.strike_step != 2:
		tour_failures += 1
	print("MOTION frames=", 164 if reel else frames.size(), " failures=", tour_failures)

func _action_strip() -> void:
	_go("descent", "default")
	speech.hush()
	var camera := player.get_node("Camera") as GameCamera
	player.global_position = Vector2(2700, current.ground_y - 3)
	camera.reset_smoothing()
	await get_tree().create_timer(0.6).timeout
	Input.action_press("move_right")
	await get_tree().create_timer(0.45).timeout
	await _snap("act_0_run")
	Input.action_press("jump")
	await get_tree().create_timer(0.22).timeout
	await _snap("act_1_leap")
	Input.action_release("jump")
	await get_tree().create_timer(0.5).timeout
	Input.action_release("move_right")
	await get_tree().create_timer(0.3).timeout
	for step in 3:
		player.strike_buffer = 0.2
		await get_tree().create_timer(0.11).timeout
		await _snap("act_%d_strike" % (2 + step))
		await get_tree().create_timer(0.16 if step < 2 else 0.4).timeout
	Input.action_press("lantern")
	await get_tree().create_timer(0.5).timeout
	await _snap("act_5_beam")
	Input.action_release("lantern")
	Game.moth_burst = true
	await get_tree().create_timer(0.4).timeout
	Input.action_press("jump")
	await get_tree().create_timer(0.3).timeout
	Input.action_release("jump")
	Input.action_press("burst")
	await get_tree().create_timer(0.14).timeout
	await _snap("act_6_burst")
	Input.action_release("burst")
	Game.moth_burst = false
	await get_tree().create_timer(0.8).timeout
