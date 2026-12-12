class_name HuskMoth
extends Node2D

# A dry moth asleep under a bough, wings shut. Lantern-light wakes it and it
# comes for the light, because light is the only thing it remembers wanting.
# One blow breaks it. Light held on it a moment lets it remember the rest.

const TALL := 150.0

var home := Vector2.ZERO
var state := "sleep"
var timer := 0.0
var hp := 1
var calm_charge := 0.0
var calmed := false
var held := 0.0
var flash := 0.0
var t := 0.0
var open := 0.0
var vel := Vector2.ZERO
var dart_to := Vector2.ZERO
var sprite: Sprite2D
var mat: ShaderMaterial
var glow: PointLight2D

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("calmable")
	add_to_group("foe")
	add_to_group("wild")
	home = position
	t = position.x * 0.013
	z_index = 9
	sprite = Sprite2D.new()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/wings.gdshader")
	if ResourceLoader.exists(Art.HUSK):
		sprite.texture = load(Art.HUSK)
		var s := TALL / sprite.texture.get_height()
		sprite.scale = Vector2(s, s)
		mat.set_shader_parameter("aspect", float(sprite.texture.get_width()) / float(sprite.texture.get_height()))
	mat.set_shader_parameter("body", 0.13)
	mat.set_shader_parameter("reach", 0.95)
	sprite.material = mat
	add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("c59bff")
	glow.energy = 0.0
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.5
	add_child(glow)

## Asleep it is nothing to be afraid of, so the heart does not hear it.
var asleep: bool:
	get:
		return state == "sleep"

func hit_center() -> Vector2:
	return global_position

func soothe() -> void:
	if calmed:
		return
	calmed = true
	state = "calm"

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.2
	if state == "sleep":
		_wake()
		return
	calm_charge = minf(1.0, calm_charge + delta / 0.9)
	if calm_charge >= 1.0:
		soothe()
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position, -3.0, 1.2)
		Fx.ring(get_parent(), global_position, 180.0, Color(1.5, 1.3, 0.8, 0.9), 0.5)
		SaveGame.write_save()

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		state = "recoil"
		timer = 0.9
		vel = Vector2(signf(global_position.x - from.x) * 260.0, -220.0)
		return
	hp -= power
	flash = 1.0
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("flutter", global_position, 6.0)
		AudioBed.play_at("shatter", global_position, -8.0, 1.5)
		Fx.shards(get_parent(), global_position, 7, Color(1.2, 0.9, 1.6), 260.0)
		Fx.burst(get_parent(), global_position, 170.0, Color(1.4, 1.0, 1.8))
		SaveGame.write_save()
		queue_free()

func _wake() -> void:
	state = "wake"
	timer = 0.5
	AudioBed.play_at("moth_voice", global_position)
	AudioBed.play_at("flutter", global_position)

func _process(delta: float) -> void:
	t += delta
	timer = maxf(0.0, timer - delta)
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 5.0)
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	var busy := Game.talking or Game.revising
	var flap := -1.0
	var ember := Vector3.ZERO
	var want_open := 1.0
	var target := Game.lantern_position
	match state:
		"sleep":
			want_open = 0.0
			rotation = PI + sin(t * 1.3) * 0.05
			if keeper and not busy and keeper.global_position.distance_to(global_position) < 380.0:
				_wake()
		"wake":
			rotation = lerp_angle(rotation, 0.0, 1.0 - exp(-9.0 * delta))
			flap = sin(t * 30.0)
			position.y += 40.0 * delta
			if timer <= 0.0:
				state = "seek"
		"seek":
			rotation = lerp_angle(rotation, vel.x * 0.0012, 1.0 - exp(-6.0 * delta))
			flap = sin(t * 26.0)
			if held > 0.0:
				# Lit, it forgets what it was coming for, and only trembles.
				vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta))
				position.x += sin(t * 60.0) * 0.6
				ember = Vector3(0.3, 0.24, 0.1) * calm_charge
			elif not busy:
				calm_charge = maxf(0.0, calm_charge - delta * 0.3)
				var to := target - global_position
				var wobble := Vector2(-to.y, to.x).normalized() * sin(t * 5.0) * 110.0
				var want := (to.normalized() * 175.0) + wobble
				vel = vel.lerp(want, 1.0 - exp(-3.0 * delta))
				if to.length() < 170.0:
					state = "aim"
					timer = 0.4
			else:
				vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
		"aim":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
			flap = sin(t * 48.0) * 0.6
			ember = Vector3(0.45, 0.2, 0.55) * (0.5 + 0.5 * sin(t * 44.0))
			if held > 0.0:
				state = "seek"
			elif timer <= 0.0:
				state = "dart"
				timer = 0.42
				dart_to = (target - global_position).normalized()
				AudioBed.play_at("flutter", global_position, 3.0, 1.3)
		"dart":
			vel = dart_to * 470.0
			flap = 0.9
			rotation = lerp_angle(rotation, dart_to.x * 0.5, 1.0 - exp(-12.0 * delta))
			ember = Vector3(0.3, 0.12, 0.4)
			if keeper and keeper.has_method("hurt_from"):
				var chest := keeper.global_position + Vector2(0, -90)
				if chest.distance_to(global_position) < 50.0:
					keeper.call("hurt_from", global_position)
					state = "recoil"
					timer = 1.0
					vel = Vector2(-dart_to.x * 200.0, -240.0)
			if timer <= 0.0 and state == "dart":
				state = "recoil"
				timer = 0.9
				vel = Vector2(dart_to.x * 80.0, -230.0)
		"recoil":
			flap = sin(t * 30.0)
			vel = vel.lerp(Vector2(0, -60.0), 1.0 - exp(-2.5 * delta))
			rotation = lerp_angle(rotation, 0.0, 1.0 - exp(-6.0 * delta))
			if timer <= 0.0:
				state = "seek"
		"calm":
			# Gold now. It keeps a small light, and leaves it to meet a fear that is still hunting.
			flap = sin(t * 9.0) * 0.7
			if not Kindled.lapse(self, delta, "seek"):
				state = "seek"
			elif not Kindled.fly(self, delta):
				var back := home + Vector2(sin(t * 0.8) * 40.0, 50.0 + sin(t * 1.3) * 16.0) - position
				vel = vel.lerp(back * 1.6, 1.0 - exp(-2.0 * delta))
			rotation = lerp_angle(rotation, vel.x * 0.001, 1.0 - exp(-4.0 * delta))
			ember = Vector3(0.3, 0.2, 0.02)
	if state != "sleep" and state != "wake":
		position += vel * delta
	open = lerpf(open, want_open, 1.0 - exp(-7.0 * delta))
	# Shut, the wings are drawn down along the body; open, they beat.
	mat.set_shader_parameter("flap", lerpf(-1.25, flap, open))
	mat.set_shader_parameter("flash", flash)
	mat.set_shader_parameter("ember", ember)
	sprite.modulate = Color(0.6, 0.56, 0.72).lerp(Color(1.15, 1.1, 1.2) if not calmed else Color(1.5, 1.3, 0.9), open)
	glow.energy = lerpf(glow.energy, 0.0 if state == "sleep" else (0.6 if calmed else 0.35), 1.0 - exp(-3.0 * delta))
	if calmed:
		glow.color = Color("ffd98a")
