class_name BellMantis
extends CharacterBody2D

# The orchard's keeper of hours. It does not quiet. It lunges, and it rings
# the ground so that roots run out from under it. Lantern-light in its eyes
# while it winds up will stagger it.

const TALL := 230.0
const HP := 7

var hp := HP
var state := "idle"
var timer := 1.0
var toward := -1.0
var dazzle := 0.0
var flash := 0.0
var folded := false
var chain := 0
var sprite: PaintRig.Plate
var wing := Vector2.ZERO
var claw := Vector2.ZERO
var last_wind := ""
var mat: ShaderMaterial
var blade: Area2D
var pose := 0.0
var rise := 0.0
var t := 0.0
var unfold := 0.0

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("foe")
	collision_layer = 4
	collision_mask = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(96, 110)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -55)
	add_child(col)
	sprite = PaintRig.Plate.new(Art.MANTIS, TALL, PaintRig.Plate.Cut.MANTIS)
	mat = sprite.mat
	sprite.z_index = 8
	sprite.position = Vector2(0, 6)
	add_child(sprite)
	var light := PointLight2D.new()
	light.color = Color("b9a2ff")
	light.energy = 0.45
	light.position = Vector2(0, -120)
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 1.0
	add_child(light)
	blade = Area2D.new()
	blade.collision_layer = 0
	blade.collision_mask = 2
	var bshape := RectangleShape2D.new()
	bshape.size = Vector2(150, 120)
	var bcol := CollisionShape2D.new()
	bcol.shape = bshape
	bcol.position = Vector2(0, -70)
	blade.add_child(bcol)
	add_child(blade)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -80)

func enraged() -> bool:
	return hp * 2 <= HP

func receive_beam(delta: float) -> void:
	if folded or not state.begins_with("wind"):
		return
	dazzle += delta
	if dazzle > 0.3:
		dazzle = 0.0
		state = "stagger"
		timer = 1.2
		AudioBed.play_at("bell", global_position)
		AudioBed.play_at("mantis_voice", global_position, -3.0, 1.25)
		Art.sparks(get_parent(), hit_center() + Vector2(toward * 40.0, -60.0), 12, Color(1.4, 1.2, 1.9), 220.0, 0.6)
		Fx.ring(get_parent(), hit_center() + Vector2(toward * 30.0, -70.0), 200.0, Color(1.4, 1.2, 1.9, 0.9), 0.4)

func receive_hit(from: Vector2, power: int = 1) -> void:
	if folded:
		return
	if power <= 0:
		# Its blade rang off the cloak. It is open for a moment.
		if state == "lunge":
			state = "stagger"
			timer = 0.7
			velocity.x = -toward * 160.0
			AudioBed.play_at("clang", global_position)
		return
	hp -= power * (2 if state == "stagger" else 1)
	flash = 1.0
	AudioBed.play_at("clang", global_position, -4.0)
	Game.add_trauma(0.12)
	if state != "lunge":
		velocity.x = signf(global_position.x - from.x) * 120.0
	if hp <= 0:
		_fold(true)

func _fold(by_blow: bool = false) -> void:
	if folded:
		return
	folded = true
	# The wing closes first, the bell hangs a beat behind the falling mask.
	var folded_wing := Vector4(-20, 58, 8, 13)
	var folded_legs := Vector4(-5, 6, -26, -17)
	if by_blow:
		var tuck := create_tween().set_parallel()
		tuck.tween_property(mat, "shader_parameter/upper", folded_wing, 0.36)
		tuck.tween_property(mat, "shader_parameter/lower", folded_legs, 0.54)
	else:
		mat.set_shader_parameter("upper", folded_wing)
		mat.set_shader_parameter("lower", folded_legs)
	mat.set_shader_parameter("ember", Vector3.ZERO)
	Game.set_flag("mantis_defeated")
	collision_layer = 0
	velocity = Vector2.ZERO
	if not by_blow:
		# It was folded before this visit: it only lies where it fell.
		sprite.scale.x = toward
		sprite.position.y = -54.0
		sprite.rotation = 1.25 * -toward
		sprite.modulate = Color(0.62, 0.7, 0.86)
		return
	AudioBed.play_at("mantis_die", global_position)
	AudioBed.hush(2.5)
	Game.add_trauma(0.5)
	Game.hitstop(0.16)
	Art.sparks(get_parent(), hit_center(), 26, Color(1.5, 1.2, 2.0), 340.0, 0.9)
	Fx.burst(get_parent(), hit_center(), 320.0, Color(1.5, 1.2, 2.0))
	Fx.ring(get_parent(), hit_center(), 420.0, Color(1.4, 1.2, 1.9, 0.9), 0.7)
	Fx.shards(get_parent(), hit_center(), 10, Color(1.3, 1.1, 1.7), 300.0)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(sprite, "rotation", 1.25 * -toward, 0.7)
	tw.parallel().tween_property(sprite, "position:y", -54.0, 0.7)
	tw.parallel().tween_property(sprite, "modulate", Color(0.62, 0.7, 0.86), 0.7)

func _physics_process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta * 5.0)
	mat.set_shader_parameter("flash", flash)
	if folded:
		return
	if Game.flags.get("mantis_defeated", false):
		_fold()
		return
	if Game.staged:
		if Game.director and Game.director.mode == "reveal":
			unfold = minf(2.0, unfold + delta)
			var k := smoothstep(0.82, 1.68, unfold)
			sprite.scale.x = -absf(sprite.scale.y)
			sprite.rotation = lerpf(0.28, -0.06, k)
			sprite.position.y = 6.0 - 12.0 * sin(k * PI)
			sprite.bend(Vector2(-18, 52) * (1.0 - k), Vector2(-8, 5) * sin(k * PI),
				Vector2(0, -6) * k, Vector2(13, -14) * sin(k * PI))
			mat.set_shader_parameter("ember", Vector3(0.15, 0.1, 0.24) * sin(k * PI))
		return
	timer -= delta
	if not is_on_floor():
		velocity.y += Feel.GRAVITY * delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to := player.global_position - global_position
	var quick := 0.72 if enraged() else 1.0
	var want_pose := 0.0
	var want_rise := 0.0
	var ember := Vector3.ZERO
	match state:
		"idle":
			if to.x != 0.0:
				toward = signf(to.x)
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if absf(to.x) > 330.0 and absf(to.x) < 900.0:
				velocity.x = toward * 90.0
			want_pose = sin(t * 2.2) * 0.04
			want_rise = sin(t * 2.2) * 5.0
			if timer <= 0.0 and absf(to.x) < 760.0 and absf(to.y) < 400.0 and not Game.talking:
				dazzle = 0.0
				AudioBed.play_at("mantis_voice", global_position)
				if absf(to.x) > 300.0 and randf() < 0.45:
					state = "wind_spit"
					timer = 0.48 * quick
				elif absf(to.x) < 250.0 and randf() < 0.6:
					state = "wind_slam"
					timer = 0.62 * quick
				else:
					state = "wind_lunge"
					timer = 0.56 * quick
		"wind_lunge":
			velocity.x = move_toward(velocity.x, -toward * 40.0, 600.0 * delta)
			want_pose = -0.42 * toward
			want_rise = -18.0
			ember = Vector3(0.28, 0.12, 0.4) * (0.5 + 0.5 * sin(t * 44.0))
			if timer <= 0.0:
				state = "lunge"
				timer = 0.3
				velocity.x = toward * 780.0
				AudioBed.play_at("mantis_swing", global_position)
		"lunge":
			want_pose = 0.38 * toward
			want_rise = -10.0
			for body in blade.get_overlapping_bodies():
				if body is Ivo:
					(body as Ivo).hurt_from(global_position)
			if timer <= 0.0 or is_on_wall():
				velocity.x = 0.0
				if enraged() and chain < 1:
					chain += 1
					toward = signf(to.x) if to.x != 0.0 else toward
					state = "wind_lunge"
					timer = 0.34
				else:
					chain = 0
					state = "recover"
					timer = 0.85 * quick
		"wind_spit":
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			want_pose = -0.3 * toward
			want_rise = 16.0
			ember = Vector3(0.35, 0.16, 0.45) * (0.5 + 0.5 * sin(t * 40.0))
			if timer <= 0.0:
				GlassShot.cast(get_parent(), global_position + Vector2(toward * 30.0, -90.0), player.global_position + Vector2(0, -80), false)
				AudioBed.play_at("wick_spit", global_position, 0.0, 0.8)
				state = "recover"
				timer = 0.7 * quick
		"wind_slam":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			want_rise = 52.0
			want_pose = -0.14 * toward
			ember = Vector3(0.4, 0.2, 0.1) * (0.5 + 0.5 * sin(t * 38.0))
			if timer <= 0.0:
				state = "slam"
				timer = 0.16
		"slam":
			want_rise = -26.0
			want_pose = 0.2 * toward
			if timer <= 0.0:
				_ring()
				state = "recover"
				timer = 0.95 * quick
		"recover":
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			want_pose = 0.16 * toward
			want_rise = -14.0
			if timer <= 0.0:
				state = "idle"
				timer = 0.55 * quick
		"stagger":
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			want_pose = sin(t * 9.0) * 0.12
			want_rise = -30.0
			ember = Vector3(0.2, 0.2, 0.3)
			if timer <= 0.0:
				state = "idle"
				timer = 0.5
	pose = lerpf(pose, want_pose, 1.0 - exp(-11.0 * delta))
	rise = lerpf(rise, want_rise, 1.0 - exp(-10.0 * delta))
	sprite.rotation = pose
	# Compress around the feet on a low guard. Moving the whole plate down
	# would bury the foot tips, especially when the body leans back.
	sprite.position.y = 4.0 - maxf(0.0, rise) - absf(sin(pose)) * 39.0
	sprite.scale.y = 1.0 + minf(0.0, rise) / TALL
	sprite.scale.x = sprite.facing(toward, delta)
	_articulate(delta)
	mat.set_shader_parameter("ember", ember)
	move_and_slide()

func _articulate(delta: float) -> void:
	var walk := sprite.step(delta, absf(velocity.x), 51)
	var fan := Vector2(6, 4) * sin(t * (4.8 if enraged() else 2.8))
	var foot := Vector2(11 * walk.x, -maxf(0.0, walk.y) * 13)
	var mask := Vector2(-18 * flash, 4 * cos(t * 2.2))
	if state.begins_with("wind"):
		last_wind = state
		mask.y += dazzle * 36
	match state:
		"wind_lunge":
			fan += Vector2(-24, 28)
			foot = Vector2(-22, -29)
		"lunge":
			fan += Vector2(-30, 12)
			foot = Vector2(39, -24)
			mask.x += 18
		"wind_spit":
			fan += Vector2(20, -14)
			mask += Vector2(-9, -13)
		"wind_slam":
			foot = Vector2(10, -34)
			fan += Vector2(28, -5)
		"slam":
			fan += Vector2(-14, 23)
			foot = Vector2(19, 8)
		"recover":
			var ring := exp(-7 * (0.95 - timer)) * sin(timer * 31)
			fan.y += 18 * ring if last_wind == "wind_slam" else 8 * sin(timer * 11)
			if last_wind == "wind_spit":
				mask += Vector2(24, 6) * smoothstep(0.24, 0.53, timer)
		"stagger":
			fan = Vector2(-14 + 12 * sin(t * 23), 28)
			foot = Vector2(-16, -10)
	var ease := 1.0 - exp(-delta * (33 if state == "lunge" or state == "slam" else 12))
	wing = wing.lerp(fan, ease)
	claw = claw.lerp(foot, ease)
	sprite.bend(wing, Vector2(-wing.x * 0.35, sin(t * 4) * 5 + rise * 0.24), mask, claw)

func _ring() -> void:
	AudioBed.play_at("bell", global_position)
	AudioBed.play_at("pear_root", global_position, -4.0, 1.2)
	Game.add_trauma(0.4)
	Art.sparks(get_parent(), global_position + Vector2(0, -8), 16, Color(1.3, 1.0, 1.6), 260.0, 0.6)
	Fx.ring(get_parent(), global_position + Vector2(0, -14), 360.0, Color(1.3, 1.0, 1.6, 0.9), 0.45)
	for way: float in [-1.0, 1.0]:
		var wave := RootWave.new()
		wave.way = way
		wave.position = position + Vector2(way * 70.0, 0)
		if enraged():
			wave.speed = 600.0
		get_parent().add_child(wave)
