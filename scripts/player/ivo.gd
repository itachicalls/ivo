class_name Ivo
extends CharacterBody2D

const TALL := 190.0
const SRC_TOP := 87.0
const SRC_FEET := 1079.0
const SRC_MID_X := 381.0
const BOOT_SRC := Vector2(438.5, 1016.0)
const STRIKE_LEN: Array[float] = [0.22, 0.22, 0.34]
const STRIKE_LUNGE: Array[float] = [210.0, 240.0, 380.0]
const SWING_FROM: Array[float] = [0.9, -1.6, 1.3]
const SWING_TO: Array[float] = [-1.7, 0.7, -2.3]

var facing := 1.0
var coyote := 0.0
var jump_buffer := 0.0
var burst_used := false
var sentence_t := 0.0
var parry_landed := false
var iframe := 0.0
var grab_lock := 0.0
var talk_cool := 0.0
var suspended := false
var ride: SwingVine
var guarding := false
var guard_pool := 1.0
var guard_lock := 0.0
var throw_cool := 0.0
var moth_glide := 0.0
## A push from outside (the Chorister's wings), in pixels a second. The cloak, held, sheds most of it.
var wind := 0.0
var hurt_t := 0.0
var footfall := 0
var was_guarding := false
var was_beaming := false
## Where a staged scene is leading him, while it leads him.
var led := false
var led_x := 0.0
var hold_footing := false

var strike_t := 0.0
var strike_len := 0.22
var strike_step := -1
var strike_buffer := 0.0
var strike_cool := 0.0
var combo_window := 0.0
var struck: Array[Node] = []
var beaming := false

var sc := 0.19
var land_squash := 0.0
var stride := 0.0
var idle_t := 0.0
var sway := 0.0
var billow := 0.0
var lantern_ang := 0.0
var lantern_vel := 0.0
var stride_weight := 0.0
var flight := 0.0
var impact := 0.0
var launch := 0.0
var listen := 0.0
var open_light := 0.0
var wrist_lag := 0.0
var wrist_speed := 0.0
var swing_entry := 0.0
var last_speed := 0.0

var visual: Node2D
var contact: Sprite2D
var flip: Node2D
var pose: Node2D
var cloak: Sprite2D
var cloak_mat: ShaderMaterial
var boots: Sprite2D
var far_boot: Sprite2D
var hand: Node2D
var wrist: Node2D
var flame: Sprite2D
var lantern: Sprite2D
var slash: Sprite2D
var beam: Sprite2D
var ward: Sprite2D
var light: PointLight2D
var halo: Sprite2D
var flock: MothFlock
var cloak_home := Vector2.ZERO
var boots_home := Vector2.ZERO
var hand_home := Vector2(25, -98)
var ward_scale := Vector2.ONE

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 8.0
	floor_max_angle = deg_to_rad(50)
	up_direction = Vector2.UP
	var shape := CapsuleShape2D.new()
	shape.radius = 20
	shape.height = 150
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -76)
	add_child(col)
	contact = Art.contact(self, 172.0)
	_build_rig()
	light = PointLight2D.new()
	light.color = Color("ffc48a")
	light.energy = 0.9
	light.height = 230.0
	light.shadow_enabled = false
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
	add_child(light)
	flock = MothFlock.new()
	flock.keeper = self
	add_child(flock)
	# The cloak's ward: a wing of light, painted, bowed toward whatever is coming.
	ward = Sprite2D.new()
	if ResourceLoader.exists(Art.FX_WARD):
		ward.texture = load(Art.FX_WARD)
		var ws: float = 250.0 / ward.texture.get_width()
		ward.scale = Vector2(ws, ws)
	ward.material = Art.unshaded(true)
	ward.visible = false
	ward.modulate = Color(1.35, 1.15, 1.3, 0.0)
	ward.position = Vector2(50, -98)
	ward_scale = ward.scale
	pose.add_child(ward)
	hand_home = hand.position
	add_child(Cue.new())

func _build_rig() -> void:
	# The lantern's own bloom, behind the keeper, so the cloak is always a
	# clear shape no matter how dark the thing he walks in front of.
	halo = Sprite2D.new()
	if ResourceLoader.exists(Art.COOKIE):
		halo.texture = load(Art.COOKIE)
		var hs := 400.0 / halo.texture.get_width()
		halo.scale = Vector2(hs, hs)
	halo.material = Art.unshaded(true)
	halo.z_index = 9
	halo.top_level = true
	add_child(halo)
	visual = Node2D.new()
	visual.z_index = 10
	add_child(visual)
	flip = Node2D.new()
	visual.add_child(flip)
	# Keep the original turn and pendulum as the gameplay socket. The paint
	# can foreshorten, anticipate and follow through independently of it.
	pose = Node2D.new()
	visual.add_child(pose)
	sc = TALL / (SRC_FEET - SRC_TOP)
	boots = Sprite2D.new()
	if ResourceLoader.exists(Art.IVO_BOOTS):
		boots.texture = load(Art.IVO_BOOTS)
	var boot_grow := 1.28
	boots.scale = Vector2(boot_grow, boot_grow)
	boots_home = Vector2((BOOT_SRC.x - SRC_MID_X) * sc, (BOOT_SRC.y - SRC_FEET) * sc)
	# A taller boot, sole kept on the ground, so the ankle stays inside the hem.
	if boots.texture:
		boots_home.y -= boots.texture.get_height() * 0.5 * sc * (boot_grow - 1.0)
	cloak = Sprite2D.new()
	var path := Art.IVO_CLOAK if ResourceLoader.exists(Art.IVO_CLOAK) else Art.IVO
	if ResourceLoader.exists(path):
		cloak.texture = load(path)
	cloak.scale = Vector2(sc, sc)
	cloak_home = Vector2((432.0 - SRC_MID_X) * sc, (576.0 - SRC_FEET) * sc)
	cloak.position = cloak_home
	cloak_mat = ShaderMaterial.new()
	cloak_mat.shader = load("res://shaders/cloak.gdshader")
	cloak.material = cloak_mat
	boots.scale *= sc
	far_boot = Sprite2D.new()
	far_boot.texture = boots.texture
	far_boot.scale = boots.scale
	far_boot.modulate = Color("96859f")
	pose.add_child(far_boot)
	pose.add_child(boots)
	pose.add_child(cloak)
	hand = Node2D.new()
	hand.position = Vector2(25, -98)
	flip.add_child(hand)
	wrist = Node2D.new()
	pose.add_child(wrist)
	lantern = Sprite2D.new()
	if ResourceLoader.exists(Art.LANTERN):
		lantern.texture = load(Art.LANTERN)
		var ls := 60.0 / lantern.texture.get_height()
		lantern.scale = Vector2(ls, ls)
		lantern.centered = false
		lantern.offset = Vector2(-lantern.texture.get_width() * 0.5, 0)
		lantern.material = Art.unshaded()
	wrist.add_child(lantern)
	flame = Sprite2D.new()
	flame.texture = load(Art.COOKIE)
	flame.position.y = 44.0
	flame.material = Art.unshaded(true)
	wrist.add_child(flame)
	slash = Sprite2D.new()
	if ResourceLoader.exists(Art.FX_SLASH):
		slash.texture = load(Art.FX_SLASH)
	slash.material = Art.unshaded(true)
	slash.visible = false
	slash.position = Vector2(64, -96)
	pose.add_child(slash)
	beam = Sprite2D.new()
	beam.visible = false
	if ResourceLoader.exists(Art.BEAM):
		beam.texture = load(Art.BEAM)
		beam.offset = Vector2(beam.texture.get_width() * 0.42, 0)
		beam.scale = Vector2(430.0 / beam.texture.get_width(), 0.36)
		var stream := ShaderMaterial.new()
		stream.shader = preload("res://shaders/lantern_stream.gdshader")
		beam.material = stream
	beam.modulate = Color(1.5, 1.15, 0.7, 0.9)
	pose.add_child(beam)

func lantern_point() -> Vector2:
	if lantern == null or lantern.texture == null:
		return global_position + Vector2(0, -70)
	return wrist.to_global(flame.position)

func _light_socket() -> Vector2:
	return hand.to_global(Vector2(0, 60.0 * 0.62))

func _physics_process(delta: float) -> void:
	iframe = maxf(0.0, iframe - delta)
	grab_lock = maxf(0.0, grab_lock - delta)
	hurt_t = maxf(0.0, hurt_t - delta)
	wind = move_toward(wind, 0.0, 700.0 * delta)
	# A window can go dark mid-leap. Keep momentum until the camera is back.
	if suspended or (hold_footing and Game.staged):
		beaming = false
		guarding = false
		strike_t = 0.0
		_hum()
		_visuals(delta)
		_publish_light()
		return
	# The press that closes a line must not also become a leap or a strike.
	talk_cool = 0.16 if Game.talking else maxf(0.0, talk_cool - delta)
	if Game.talking or Game.revising or talk_cool > 0.0:
		beaming = false
		guarding = false
		strike_t = 0.0
		# A staged scene may lead him somewhere. He goes on his own feet.
		var led_pace := 0.0
		if led and Game.staged:
			var gap := led_x - global_position.x
			if absf(gap) < 10.0:
				led = false
			else:
				led_pace = signf(gap) * Feel.SPEED * 0.5
				facing = signf(gap)
		else:
			led = false
		velocity.x = move_toward(velocity.x, led_pace, Feel.FRICTION * delta)
		velocity.y += Feel.GRAVITY * delta
		move_and_slide()
		_hum()
		_visuals(delta)
		_publish_light()
		return
	var input_x := Input.get_axis("move_left", "move_right")
	var striking := strike_t > 0.0
	if absf(input_x) > 0.05 and not striking:
		facing = signf(input_x)
	var pace := Feel.SPEED
	if beaming:
		pace *= 0.45
	if guarding:
		pace *= 0.38
		if bool(Game.flags.get("quiet", false)):
			pace = 64.0
	if sentence_t > 0.0:
		sentence_t = maxf(0.0, sentence_t - delta)
		velocity.y = minf(velocity.y + Feel.GRAVITY * delta, 1500.0)
		move_and_slide()
		_combat(delta)
		_hum()
		_talk()
		_visuals(delta)
		_publish_light()
		return
	var target := input_x * pace
	var accel := Feel.ACCEL if is_on_floor() else Feel.AIR
	if absf(input_x) < 0.05 and is_on_floor():
		accel = Feel.FRICTION
	if striking and is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, target, accel * delta)
	if is_on_floor():
		coyote = Feel.COYOTE
		burst_used = false
	else:
		coyote = maxf(0.0, coyote - delta)
	var jumped := Input.is_action_just_pressed("jump")
	# A fresh tap and a release can land in the same breath when a finger retaps a held rune.
	var let_go := Input.is_action_just_released("jump") and not jumped
	if jumped:
		jump_buffer = Feel.BUFFER
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)
	var want_burst := Input.is_action_just_pressed("burst")
	if want_burst and is_on_floor() and bool(Game.flags.get("sentence", false)) and not bool(Game.flags.get("lent_burst", false)):
		_sentence()
		want_burst = false
	if jump_buffer > 0.0 and coyote > 0.0:
		_jump(Feel.JUMP)
	elif not is_on_floor() and grab_lock <= 0.0:
		var lent := bool(Game.flags.get("lent_burst", false))
		# The second leap wins over a vine, so a tap in the air is the moth burst.
		var can_burst := (jump_buffer > 0.0 or want_burst) and Game.moth_burst and not burst_used and not lent
		if can_burst:
			_burst()
		elif jump_buffer > 0.0 or Input.is_action_just_pressed("interact"):
			var vine := _nearest_vine()
			if vine:
				vine.grab(self)
				jump_buffer = 0.0
	elif want_burst and not is_on_floor() and Game.moth_burst and not burst_used and not bool(Game.flags.get("lent_burst", false)):
		_burst()
	if let_go and velocity.y < 0.0:
		velocity.y *= Feel.CUT
	var grav := Feel.GRAVITY
	var hang := Feel.APEX * (1.0 + float(Game.rank_moth) * 0.28)
	var hang_grav := lerpf(Feel.APEX_MULT, 0.28, float(Game.rank_moth) / 3.0)
	if absf(velocity.y) < hang and velocity.y < 0.0 and Input.is_action_pressed("jump"):
		grav *= hang_grav
	if moth_glide > 0.0:
		moth_glide = maxf(0.0, moth_glide - delta)
		grav *= lerpf(0.62, 0.34, float(Game.rank_moth) / 3.0)
	elif velocity.y > 0.0:
		grav *= Feel.FALL_MULT
	if is_on_wall() and not is_on_floor() and velocity.y > 0.0:
		var into := get_wall_normal().x * input_x
		if into < -0.1:
			velocity.y = minf(velocity.y, Feel.WALL_SLIDE)
	velocity.y = minf(velocity.y + grav * delta, 1500.0)
	var was_floor := is_on_floor()
	var fall_speed := velocity.y
	# Wind carries him without becoming his own speed, so letting go of the stick still stops him.
	var carried := wind * (0.12 if guarding else 1.0)
	velocity.x += carried
	move_and_slide()
	velocity.x -= carried
	if is_on_floor() and not was_floor and fall_speed >= 0.0:
		impact = clampf(fall_speed / 1080.0, 0.14, 1.0)
		land_squash = 0.29
		wrist_speed += 2.6 * impact
		AudioBed.play("land", clampf(fall_speed / 900.0, 0.0, 1.0) * 4.0 - 3.0)
		_dust(5 + int(fall_speed / 260.0))
		if fall_speed > 880.0:
			Fx.ring(get_parent(), global_position + Vector2(0, -6), 200.0, Color(0.9, 0.8, 1.1, 0.5), 0.35)
	_combat(delta)
	_hum()
	_talk()
	_visuals(delta)
	_publish_light()

# The sounds that follow what the keeper is holding: the lantern open, the cloak up.
func _hum() -> void:
	if beaming and not was_beaming:
		AudioBed.play("beam_on")
	AudioBed.hold("beam_loop", beaming, -25.0)
	was_beaming = beaming
	if guarding and not was_guarding:
		AudioBed.play("guard_up")
	was_guarding = guarding

func _jump(power: float) -> void:
	launch = 1.0
	land_squash = 0.0
	velocity.y = power
	coyote = 0.0
	jump_buffer = 0.0
	AudioBed.play("jump")
	_dust(4)

func is_quiet() -> bool:
	return bool(Game.flags.get("quiet", false)) and guarding and absf(velocity.x) < 100.0

func _sentence() -> void:
	sentence_t = 0.34
	velocity = Vector2(facing * 920.0, -150.0)
	var stroke := InkStroke.new()
	stroke.life = 2.4
	var room: Node = get_parent()
	var rooms := get_tree().get_nodes_in_group("room")
	if rooms.size() > 0:
		room = rooms[0]
	if room:
		room.add_child(stroke)
	stroke.global_position = global_position + Vector2(facing * 70.0, -4.0)
	AudioBed.play("page")
	Fx.ring(room, stroke.global_position, 180.0, Color(0.9, 0.55, 0.3, 0.8), 0.35)

func _burst() -> void:
	launch = 1.0
	velocity.y = Feel.BURST * (1.0 + 0.05 * float(Game.rank_moth))
	moth_glide = 0.16 * float(Game.rank_moth)
	burst_used = true
	jump_buffer = 0.0
	AudioBed.play("burst")
	Game.add_trauma(0.1)
	flock.burst(global_position + Vector2(0, -8))
	Art.sparks(get_parent(), global_position + Vector2(0, -10), 10, Color(1.5, 1.3, 1.0, 0.9), 200.0, 0.5)
	Fx.ring(get_parent(), global_position + Vector2(0, -20), 230.0, Color(1.5, 1.3, 1.0, 0.8), 0.4)

func _nearest_vine() -> SwingVine:
	var best: SwingVine = null
	var best_d := 250.0
	var chest := global_position + Vector2(0, -90)
	for n in get_tree().get_nodes_in_group("vine"):
		var vine := n as SwingVine
		if vine == null or not vine.can_grab(self):
			continue
		var d := chest.distance_to(vine.grip_point())
		if d < best_d:
			best = vine
			best_d = d
	return best

# ---------------------------------------------------------------- lantern work

func _combat(delta: float) -> void:
	strike_buffer = maxf(0.0, strike_buffer - delta)
	strike_cool = maxf(0.0, strike_cool - delta)
	combo_window = maxf(0.0, combo_window - delta)
	throw_cool = maxf(0.0, throw_cool - delta)
	guard_lock = maxf(0.0, guard_lock - delta)
	var want_guard := Input.is_action_pressed("guard") and guard_lock <= 0.0 and strike_t <= 0.0 and guard_pool > 0.08
	if Input.is_action_just_pressed("strike"):
		want_guard = false
		strike_buffer = 0.2
	guarding = want_guard
	if guarding:
		guard_pool = maxf(0.0, guard_pool - delta * Game.ward_drain())
		if guard_pool <= 0.08:
			guarding = false
			guard_lock = 0.7
	else:
		guard_pool = minf(1.0, guard_pool + delta * 0.42)
	if Input.is_action_just_pressed("throw") and throw_cool <= 0.0 and strike_t <= 0.0 and not guarding and Game.soot > 0.1 and Game.shards > 0:
		_throw()
	if strike_buffer > 0.0 and strike_t <= 0.0 and strike_cool <= 0.0:
		_begin_strike()
	beaming = Input.is_action_pressed("lantern") and Game.soot > 0.04 and strike_t <= 0.0
	if beaming:
		Game.soot = maxf(0.0, Game.soot - delta * 0.2)
		_beam_hits(delta)
	else:
		Game.soot = minf(1.0, Game.soot + delta * 0.12)
	if strike_t > 0.0:
		strike_t = maxf(0.0, strike_t - delta)
		var u := 1.0 - strike_t / strike_len
		if u > 0.16 and u < 0.7:
			_strike_hits()
		if strike_t <= 0.0:
			if strike_step >= 2:
				strike_cool = 0.22
				combo_window = 0.0
			else:
				combo_window = 0.38

func _begin_strike() -> void:
	swing_entry = wrist.rotation
	strike_buffer = 0.0
	strike_step = (strike_step + 1) % 3 if combo_window > 0.0 else 0
	strike_len = STRIKE_LEN[strike_step]
	strike_t = strike_len
	struck.clear()
	var input_x := Input.get_axis("move_left", "move_right")
	if absf(input_x) > 0.05:
		facing = signf(input_x)
	if is_on_floor():
		velocity.x = facing * STRIKE_LUNGE[strike_step]
	AudioBed.play("strike_%d" % (strike_step + 1))

func _hit_point(n: Node) -> Vector2:
	if n.has_method("hit_center"):
		return n.hit_center()
	return (n as Node2D).global_position + Vector2(0, -40)

func _strike_hits() -> void:
	var chest := global_position + Vector2(0, -90)
	var reach := 108.0 + (34.0 if strike_step == 2 else 0.0)
	var airborne := not is_on_floor()
	var landed := false
	var bounce := false
	for n in get_tree().get_nodes_in_group("hittable"):
		if n in struck or not n.has_method("receive_hit"):
			continue
		var at := _hit_point(n)
		var to := at - chest
		var ahead := to.x * facing
		var front := ahead > -34.0 and ahead < reach + 60.0 and to.y > -210.0 and to.y < 112.0
		var under := airborne and absf(to.x) < 96.0 and to.y > 0.0 and to.y < 200.0
		if not front and not under:
			continue
		struck.append(n)
		landed = true
		if airborne and to.y > 20.0:
			bounce = true
		Art.sparks(get_parent(), at, 8, Color(1.9, 1.4, 0.8), 240.0, 0.4)
		Fx.burst(get_parent(), at.lerp(chest, 0.25), 230.0 if strike_step == 2 else 170.0)
		n.receive_hit(global_position, 2 if strike_step == 2 else 1)
	if landed:
		Game.add_trauma(0.2 if strike_step == 2 else 0.12)
		Game.hitstop(0.09 if strike_step == 2 else 0.055)
		flock.scatter(0.45)
		AudioBed.play("hit", 2.0 if strike_step == 2 else 0.0)
		if bounce:
			velocity.y = -660.0
			burst_used = false
			AudioBed.play("pogo")
			Fx.ring(get_parent(), global_position + Vector2(0, 10), 210.0, Color(1.6, 1.35, 0.9, 0.9), 0.35)
		elif not airborne:
			velocity.x = -facing * 60.0

func _beam_hits(delta: float) -> void:
	var origin := _light_socket()
	for n in get_tree().get_nodes_in_group("beamed"):
		if not n.has_method("receive_beam"):
			continue
		var to := _hit_point(n) - origin
		var close := to.length() < 110.0
		var ahead := to.x * facing
		var aimed := ahead > -20.0 and ahead < 430.0 and to.y > -240.0 and to.y < 175.0
		if close or aimed:
			n.receive_beam(delta)

func _talk() -> void:
	if not Input.is_action_just_pressed("interact") or Game.talking:
		return
	var best: Node = talk_target()
	if best:
		best.speak()

# A touch on the thing itself is how a hand without keys listens.
func listen_at(point: Vector2) -> bool:
	if suspended or Game.talking or Game.revising or talk_cool > 0.0:
		return false
	var best: Node2D = talk_target() as Node2D
	if best == null:
		return false
	var height := 130.0
	var own: Variant = best.get("tall")
	if own is float:
		height = own
	var to := point - best.global_position
	if absf(to.x) > 100.0 or to.y > 30.0 or to.y < -height - 90.0:
		return false
	best.speak()
	return true

func talk_target() -> Node:
	var best: Node = null
	var best_d := 150.0
	for n in get_tree().get_nodes_in_group("talkable"):
		if not n.has_method("speak") or not (n as Node2D).is_visible_in_tree():
			continue
		if n.has_method("ready_to_speak") and not n.ready_to_speak():
			continue
		var d := absf(global_position.x - (n as Node2D).global_position.x) + absf(global_position.y - (n as Node2D).global_position.y) * 0.5
		if d < best_d:
			best = n
			best_d = d
	return best

func _throw() -> void:
	if not Game.take_shard():
		return
	throw_cool = 0.42
	Game.soot = maxf(0.0, Game.soot - 0.1)
	Game.note_soot()
	var from := global_position + Vector2(facing * 28.0, -88)
	var to := from + Vector2(facing * 420.0, -16)
	GlassShot.cast(get_parent(), from, to, true)
	AudioBed.play("throw")
	Game.set_flag("hands_answered")

func hurt_from(from: Vector2) -> void:
	parry_landed = false
	if _blocked(from):
		return
	if iframe > 0.0 or Game.revising or Game.talking:
		return
	iframe = 1.0
	var away := signf(global_position.x - from.x)
	if away == 0.0:
		away = -facing
	velocity = Vector2(away * 330.0, -300.0)
	strike_t = 0.0
	hurt_t = 0.34
	flock.scatter(1.0)
	Art.sparks(get_parent(), global_position + Vector2(0, -90), 12, Color(1.8, 0.8, 0.6), 260.0, 0.5)
	Fx.burst(get_parent(), global_position + Vector2(0, -90), 210.0, Color(1.8, 0.7, 0.6))
	AudioBed.play("hurt")
	Game.hitstop(0.09)
	Game.hurt()

func _blocked(from: Vector2) -> bool:
	if not guarding:
		return false
	var side := from.x - global_position.x
	if absf(side) >= 10.0 and side * facing < 0.0:
		return false
	guard_pool = maxf(0.0, guard_pool - Game.ward_chip())
	iframe = 0.32
	velocity.x = -facing * 70.0
	AudioBed.play("guard_block")
	Art.sparks(get_parent(), global_position + Vector2(facing * 36.0, -90), 8, Color(1.5, 1.25, 0.85), 180.0, 0.35)
	Fx.burst(get_parent(), global_position + Vector2(facing * 56.0, -96), 190.0, Color(1.4, 1.2, 1.5))
	Fx.ring(get_parent(), global_position + Vector2(facing * 50.0, -96), 250.0, Color(1.3, 1.1, 1.5, 0.8), 0.3)
	Game.add_trauma(0.08)
	Game.set_flag("hands_answered")
	parry_landed = beaming
	# Once the Salt Theater has taught it, a blow caught with the lantern lit goes back where it came from.
	var glass := beaming and bool(Game.flags.get("parry", false))
	if glass:
		AudioBed.play("mirror", -4.0)
		Fx.ring(get_parent(), global_position + Vector2(facing * 50.0, -96), 340.0, Color(0.7, 1.4, 1.3, 0.85), 0.4)
	for n in get_tree().get_nodes_in_group("foe"):
		if n == null or not n.has_method("receive_hit"):
			continue
		var at := (n as Node2D).global_position
		if at.distance_to(from) < 80.0 and at.distance_to(global_position) < 220.0:
			n.receive_hit(global_position, 0)
			if glass and is_instance_valid(n) and not n.is_queued_for_deletion():
				n.receive_hit(global_position, 1)
	return true

# What he is standing on, when the thing under him says (a root, a held reflection).
func _floor_kind() -> String:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y < -0.5:
			var under := hit.get_collider() as Node
			if under and under.has_meta("surface"):
				return str(under.get_meta("surface"))
	return ""

func _dust(count: int) -> void:
	Art.sparks(get_parent(), global_position + Vector2(0, -4), count, Color(0.85, 0.75, 1.0, 0.5), 90.0, 0.42)

# ---------------------------------------------------------------- the painting moves

## Signed performance cue: offer the light (+), draw it in (-). Never a beam.
var offer := 0.0
var gesture := 0.0

func _visuals(delta: float) -> void:
	var on_floor := is_on_floor() and not suspended
	contact.visible = on_floor
	contact.position.x = -facing * (8.0 + absf(velocity.x) * 0.035)
	var speed := absf(velocity.x)
	var moving := speed > 30.0 and on_floor
	idle_t += delta
	var pace := clampf(speed / Feel.SPEED, 0.0, 1.0)
	var walk := smoothstep(20.0, 130.0, speed) if on_floor else 0.0
	stride_weight = lerpf(stride_weight, walk, 1.0 - exp(-18.0 * delta))
	if moving:
		stride += delta * speed * lerpf(0.056, 0.036, pace)
	flip.scale.x = move_toward(flip.scale.x, facing, delta * 13.0)
	if absf(flip.scale.x) < 0.08:
		flip.scale.x = 0.08 * facing
	var turn := 1.0 - absf(flip.scale.x)
	var side := signf(flip.scale.x)
	pose.scale = Vector2(side * (1.0 - 0.27 * turn), 1.0)
	var breath := sin(idle_t * 2.05 + 0.32 * sin(idle_t * 0.83))
	var rest := (1.0 - stride_weight) if on_floor else 0.0
	var step_height := pow(sin(stride), 2.0) * stride_weight
	var lift := step_height * (2.6 + 3.5 * pace)
	var lean := (0.028 + 0.096 * pace) * stride_weight * signf(velocity.x) * side
	lean += rest * (0.012 * breath + 0.009 * sin(idle_t * 0.73))
	flight = lerpf(flight, 0.0 if on_floor or suspended else 1.0, 1.0 - exp(-22.0 * delta))
	var rise := clampf(velocity.y / 900.0, -1.0, 1.0)
	launch = maxf(0.0, launch - delta * 5.5)
	var push := launch * (1.0 - 2.0 * smoothstep(0.72, 1.0, launch))
	var sy := 1.0 + rest * breath * 0.012 - turn * 0.045 + push * 0.057
	sy += flight * (-rise * 0.045 + 0.012) + 0.016 * step_height
	var settle := 0.0
	if moving:
		# Each time a boot comes down, the floor answers.
		var beat := int(floor(stride / PI))
		if beat != footfall:
			footfall = beat
			AudioBed.step(_floor_kind())
	elif not on_floor:
		lean += clampf(velocity.x * side * 0.0003, -0.1, 0.14) - rise * 0.065
	if strike_t > 0.0:
		# A blow is drawn back before it is thrown.
		var su := 1.0 - strike_t / strike_len
		lean += lerpf(-0.14, 0.22, smoothstep(0.08, 0.34, su)) * (1.0 - smoothstep(0.6, 1.0, su))
	var flame_speed := 32.0 if strike_t > 0.0 else 19.0
	open_light = lerpf(open_light, float(beaming), 1.0 - exp(-flame_speed * delta))
	listen = lerpf(listen, rest if Game.talking and not Game.staged else 0.0, 1.0 - exp(-6.0 * delta))
	lean += 0.075 * listen - 0.06 * open_light
	if hurt_t > 0.0:
		var hq := hurt_t / 0.34
		lean -= 0.5 * hq
		sy = lerpf(sy, 0.9, hq)
	if land_squash > 0.0:
		land_squash = maxf(0.0, land_squash - delta)
		var q := 1.0 - land_squash / 0.29
		settle = impact * (smoothstep(0.0, 0.18, q) - 1.16 * smoothstep(0.18, 0.68, q) + 0.16 * smoothstep(0.68, 1.0, q))
		sy -= 0.14 * settle
		lean += 0.19 * settle
	var sx := 1.0 - 0.64 * (sy - 1.0)
	gesture = lerpf(gesture, offer if Game.staged and not moving else 0.0, 1.0 - exp(-4.6 * delta))
	lean -= gesture * 0.072
	cloak.rotation = lerpf(cloak.rotation, lean, 1.0 - exp(-12.0 * delta))
	cloak.scale = Vector2(sc * sx, sc * sy)
	cloak.position = cloak_home + Vector2(0, -lift + (1.0 - sy) * TALL * 0.5)
	var trail := clampf(velocity.x * facing / Feel.SPEED, -1.0, 1.0)
	if strike_t > 0.0:
		trail += 0.6
	sway = lerpf(sway, trail + clampf(wind * facing * 0.002, -0.5, 0.5), 1.0 - exp(-7.0 * delta))
	if suspended and ride:
		sway = lerpf(sway, clampf(-ride.ang_vel * 0.22, -0.45, 0.45), 1.0 - exp(-3.2 * delta))
		visual.rotation = lerpf(visual.rotation, clampf(-ride.angle * 0.08 - ride.ang_vel * 0.04, -0.18, 0.18), 1.0 - exp(-3.2 * delta))
		hand.position = hand.position.lerp(Vector2(14, -112), 1.0 - exp(-3.2 * delta))
	else:
		visual.rotation = lerpf(visual.rotation, 0.0, 1.0 - exp(-8.0 * delta))
		var home := hand_home + Vector2(19.0 * gesture, -48.0 * maxf(gesture, 0.0) - 15.0 * minf(gesture, 0.0))
		hand.position = hand.position.lerp(home, 1.0 - exp(-10.0 * delta))
	if guarding:
		cloak.rotation = lerpf(cloak.rotation, -0.42, 1.0 - exp(-14.0 * delta))
	billow = lerpf(billow, rise * flight + 0.35 * settle, 1.0 - exp(-8.0 * delta))
	cloak_mat.set_shader_parameter("bow", 0.5 * listen + open_light * 0.32 + 0.18 * rest * sin(idle_t * 1.23))
	cloak_mat.set_shader_parameter("fold", sin(stride - 0.6) * stride_weight + turn * 0.65)
	cloak_mat.set_shader_parameter("sway", sway)
	cloak_mat.set_shader_parameter("lift", billow)
	cloak_mat.set_shader_parameter("flutter", 0.35 + speed / Feel.SPEED * 0.9 + absf(billow))
	var blink := iframe > 0.0 and iframe <= 1.0 and int(iframe * 16.0) % 2 == 0
	cloak_mat.set_shader_parameter("flash", 1.0 if blink else 0.0)
	_foot(boots, stride, pace, rise, 1.0)
	_foot(far_boot, stride + PI, pace, rise, -1.0)
	_swing_lantern(delta, trail)
	var drive := (velocity.x - last_speed) * side
	last_speed = velocity.x
	wrist_speed += clampf(drive * 0.005, -0.9, 0.9)
	wrist_speed += (sin(stride - 0.7) * stride_weight * 13.0 - wrist_lag * 108.0 - wrist_speed * 10.5) * delta
	wrist_lag = clampf(wrist_lag + wrist_speed * delta, -0.38, 0.38)
	wrist.rotation = hand.rotation + wrist_lag * (1.0 - open_light) + rest * 0.045 * sin(idle_t * 1.85)
	wrist.rotation -= 0.48 * maxf(0.0, gesture) + 0.085 * open_light
	if strike_t > 0.0 and strike_step >= 0:
		var u := 1.0 - strike_t / strike_len
		var windup := lerpf(swing_entry, SWING_FROM[strike_step], smoothstep(0.0, 0.15, u))
		wrist.rotation = lerpf(windup, SWING_TO[strike_step], _sweep(u))
	wrist.position = hand.position + Vector2(-6.0 * cos(stride) * stride_weight + 5.0 * listen,
		-lift - 2.4 * rest * breath - 21.0 * open_light + 12.0 * settle - 8.0 * listen - 6.0 * push)
	# Seat the top chain just inside the tapered sleeve, even at full offer.
	var seam := cloak.position.x + 16.0 + (wrist.position.y - cloak.position.y) * (0.14 - cloak.rotation)
	wrist.position.x = minf(wrist.position.x, seam - 3.0)
	_draw_slash()
	# The ward opens like a wing and thins as the cloak tires.
	var ward_want := 1.0 if guarding else 0.0
	ward.modulate.a = move_toward(ward.modulate.a, ward_want, delta * (9.0 if guarding else 6.0))
	ward.visible = ward.modulate.a > 0.01
	if ward.visible:
		var open := ward.modulate.a
		var pulse := 0.96 + sin(idle_t * 13.0) * 0.04
		ward.scale = Vector2(ward_scale.x * (0.55 + 0.45 * open), ward_scale.y * pulse)
		var tired := clampf(guard_pool * 1.6, 0.35, 1.0)
		ward.modulate = Color(1.35 * tired, 1.15 * tired, 1.3, ward.modulate.a)
		ward.rotation = sin(idle_t * 5.0) * 0.03
	beam.visible = open_light > 0.035
	var surge := 4.0 * open_light * (1.0 - open_light) if beaming else 0.0
	var flick := 1.0 + sin(idle_t * 13.7) * 0.036 + sin(idle_t * 7.1) * 0.041
	if beam.visible and beam.texture:
		beam.position = wrist.transform * flame.position
		# Aim immediately, even when the shoulders are still turning.
		var reach := (260.0 + 220.0 * open_light) / beam.texture.get_width()
		beam.scale = Vector2(reach * facing / pose.transform.x.x, (0.26 + 0.4 * open_light) * flick)
		beam.modulate.a = open_light * 0.53
	var oil := Game.soot
	flame.scale = Vector2.ONE * (58.0 + 56.0 * open_light + 38.0 * surge) * flick / flame.texture.get_width()
	flame.modulate = Color(1.4, 0.83, 0.36, (0.12 + oil * 0.18 + surge * 0.26) * flick)
	lantern.modulate = Color(1.25, 1.12 - (1.0 - oil) * 0.3, 1.0 - (1.0 - oil) * 0.45)
	light.global_position = lantern_point()
	light.energy = (0.34 + oil * 0.62) * (1.0 + 0.4 * open_light + 0.24 * surge + gesture * 0.42) * lerpf(1.0, flick, 0.42)
	light.texture_scale = Game.lantern_radius * 2.3 / 512.0
	halo.global_position = light.global_position.lerp(global_position + Vector2(0, -96), 0.55)
	halo.modulate = Color(1.0, 0.7, 0.42, (0.2 + oil * 0.26) * (0.9 + breath * 0.06 + open_light * 0.34 + surge * 0.18))
	var temper := Game.temper()
	if temper < -0.04:
		var ink := clampf(-temper, 0.0, 1.0) * 0.7
		lantern.modulate = lantern.modulate.lerp(Color(0.62, 0.22, 0.36), ink)
		halo.modulate = Color(0.62, 0.18, 0.34, halo.modulate.a)
		light.color = Color(1.0, 0.72, 0.45).lerp(Color(0.72, 0.28, 0.48), ink)
	elif temper > 0.04:
		var dawn := clampf(temper, 0.0, 1.0) * 0.55
		lantern.modulate = lantern.modulate.lerp(Color(1.4, 1.18, 0.78), dawn)
		halo.modulate = Color(1.08, 0.9, 0.62, halo.modulate.a)
		light.color = Color(1.0, 0.78, 0.5).lerp(Color(1.15, 0.96, 0.72), dawn)
	else:
		light.color = Color(1.0, 0.74, 0.46)
	flock.spent = burst_used and Game.moth_burst
	RenderingServer.global_shader_parameter_set("player_pos", global_position + Vector2(0, -24))

func _foot(boot: Sprite2D, phase: float, pace: float, rise: float, side: float) -> void:
	# One foot rolls through the toe while the other holds the ground.
	var passing := maxf(0.0, -sin(phase))
	var weight := stride_weight * (1.0 - flight)
	var x := cos(phase) * (12.0 + 11.0 * pace) * weight
	var y := passing * (6.0 + 7.0 * pace) * weight
	boot.position = boots_home + Vector2(x - 6.0 + side * 5.0 - flight * (6.0 + side * rise * 9.0),
		-y - flight * (5.0 - 2.0 * side - 3.0 * rise))
	boot.rotation = -sin(phase * 2.0) * passing * weight * 0.32 + flight * (0.17 - 0.15 * rise)

func _swing_lantern(delta: float, trail: float) -> void:
	if strike_t > 0.0 and strike_step >= 0:
		var u := 1.0 - strike_t / strike_len
		var e := 1.0 - pow(1.0 - u, 3.0)
		lantern_ang = lerpf(SWING_FROM[strike_step], SWING_TO[strike_step], e)
		lantern_vel = 0.0
	else:
		var rest := clampf(trail * 0.42, -0.5, 0.5) + clampf(velocity.y * 0.0004, -0.3, 0.3)
		if beaming:
			rest = -0.5
		lantern_vel += ((rest - lantern_ang) * 70.0 - lantern_vel * 6.5) * delta
		lantern_ang += lantern_vel * delta
	hand.rotation = lantern_ang

func _sweep(u: float) -> float:
	# Draw back before contact, finish the arc inside the existing hit window.
	return smoothstep(0.13, 0.7, u)

func _draw_slash() -> void:
	if strike_t <= 0.0 or strike_step < 0:
		slash.visible = false
		return
	var u := 1.0 - strike_t / strike_len
	var e := _sweep(u)
	slash.visible = u > 0.1
	# The arc is one painting of the lantern's swing. It is turned through the blow:
	# down for the first, up for the second, and wide and slow for the third.
	var size := 0.26
	var turn := lerpf(-0.75, 0.35, e)
	slash.flip_h = true
	slash.flip_v = false
	slash.position = Vector2(46, -100)
	match strike_step:
		1:
			slash.flip_v = true
			turn = lerpf(0.75, -0.35, e)
			slash.position = Vector2(50, -92)
		2:
			size = 0.37
			turn = lerpf(-1.1, 0.75, e)
			slash.position = Vector2(60, -96)
	if not is_on_floor() and velocity.y > 0.0 and strike_step == 0:
		turn += 0.8
		slash.position = Vector2(30, -56)
	slash.rotation = turn
	slash.scale = Vector2(size, size) * (0.82 + 0.26 * e)
	var fade := sin(PI * clampf((u - 0.1) / 0.9, 0.0, 1.0))
	slash.modulate = Color(1.7, 1.4, 1.0, pow(fade, 0.55))

func _publish_light() -> void:
	Game.lantern_position = _light_socket()
	# The air and water see the actual swinging flame, including its temper
	# and the hand's gesture. Puzzle reach is still governed by Game alone.
	var p := lantern_point()
	var c := light.color.srgb_to_linear()
	RenderingServer.global_shader_parameter_set("wick", Vector4(p.x, p.y, Game.lantern_radius, light.energy))
	RenderingServer.global_shader_parameter_set("wick_rgb", Vector3(c.r, c.g, c.b))
	Game.note_soot()
