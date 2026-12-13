class_name MaskGull
extends Node2D

# A gull of the drowned Aviary, wearing a face it took from someone. It
# circles, cries once, and falls on whatever is carrying a light. It is on
# the ground for a moment after: that is when the lantern can reach it.
# Light held on it long enough gives the face back its quiet.

const TALL := 230.0
const DIVE := 900.0

var home := Vector2.ZERO
var state := "circle"
var timer := 0.0
var cool := 1.6
var hp := 2
var calm_charge := 0.0
var calmed := false
var held := 0.0
var flash := 0.0
var t := 0.0
var vel := Vector2.ZERO
var aim := Vector2.ZERO
var floor_y := 0.0
var sprite: PaintRig.Plate
var mat: ShaderMaterial
var glow: PointLight2D

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("calmable")
	add_to_group("foe")
	add_to_group("wild")
	home = position
	t = position.x * 0.011
	z_index = 9
	sprite = PaintRig.Plate.new(Art.GULL, TALL, PaintRig.Plate.Cut.WINGS, Vector2(0.5, 0.5))
	mat = sprite.mat
	add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("8fe6d8")
	glow.energy = 0.3
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.7
	add_child(glow)

func hit_center() -> Vector2:
	return global_position + Vector2(0, 6)

func soothe() -> void:
	if calmed:
		return
	calmed = true
	state = "calm"

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.2
	calm_charge = minf(1.0, calm_charge + delta / 1.3)
	if calm_charge >= 1.0:
		soothe()
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position, -2.0, 0.9)
		Fx.ring(get_parent(), global_position, 260.0, Color(1.5, 1.3, 0.8, 0.9), 0.6)
		Fx.moths(get_parent(), global_position, 4)
		SaveGame.write_save()

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		# It fell on the cloak. It is on the ground now, and dazed.
		state = "landed"
		timer = 1.5
		vel = Vector2(signf(global_position.x - from.x) * 160.0, -120.0)
		flash = 0.4
		return
	hp -= power
	flash = 1.0
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("gull_die", global_position)
		AudioBed.play_at("shatter", global_position, -6.0)
		Fx.shards(get_parent(), global_position, 12, Color(0.9, 1.4, 1.4))
		Fx.burst(get_parent(), global_position, 250.0, Color(1.0, 1.6, 1.5))
		Fx.moths(get_parent(), global_position, 3, Color(0.9, 1.3, 1.3))
		SaveGame.write_save()
		sprite.shed(self, Vector2(vel.x * 0.035, 55), -sprite.rotation * 1.6, Vector2(1.12, 0.25), 0.41)
		queue_free()
		return
	AudioBed.play_at("gull_cry", global_position, 0.0, 1.25)
	state = "reel"
	timer = 0.45
	vel = Vector2(signf(global_position.x - from.x) * 260.0, -300.0)

func _ground_under(at: Vector2) -> float:
	var query := PhysicsRayQueryParameters2D.create(at, at + Vector2(0, 1400), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return at.y + 400.0
	return (hit["position"] as Vector2).y

func _physics_process(delta: float) -> void:
	t += delta
	timer = maxf(0.0, timer - delta)
	cool = maxf(0.0, cool - delta)
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 5.0)
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	var busy := Game.talking or Game.revising
	var flap := sin(t * 7.0)
	var ember := Vector3.ZERO
	var tilt := 0.0
	match state:
		"circle":
			var ring := home + Vector2(cos(t * 0.9) * 230.0, sin(t * 1.8) * 46.0)
			vel = vel.lerp((ring - position) * 2.4, 1.0 - exp(-3.0 * delta))
			tilt = clampf(vel.x * 0.0012, -0.3, 0.3)
			if held > 0.0:
				vel *= 0.9
				ember = Vector3(0.3, 0.24, 0.1) * calm_charge
			else:
				calm_charge = maxf(0.0, calm_charge - delta * 0.25)
			if keeper and not busy and cool <= 0.0 and held <= 0.0:
				var to := keeper.global_position - global_position
				if absf(to.x) < 620.0 and to.y > 60.0 and to.y < 900.0:
					state = "mark"
					timer = 0.62
					AudioBed.play_at("gull_cry", global_position)
		"mark":
			# It hangs in the air and looks. The mask lights. Then it falls.
			vel = vel.lerp(Vector2(0, -40.0), 1.0 - exp(-6.0 * delta))
			flap = sin(t * 16.0) * 0.5 + 0.4
			ember = Vector3(0.2, 0.5, 0.45) * (0.5 + 0.5 * sin(t * 42.0))
			if keeper:
				tilt = clampf((keeper.global_position.x - global_position.x) * 0.001, -0.5, 0.5)
				aim = keeper.global_position + Vector2(0, -60)
			if held > 0.0 or busy:
				state = "circle"
				cool = 1.2
			elif timer <= 0.0:
				state = "dive"
				floor_y = _ground_under(Vector2(aim.x, minf(global_position.y, aim.y - 40.0)))
				var to_aim := aim - global_position
				vel = to_aim.normalized() * DIVE
				timer = clampf(to_aim.length() / DIVE + 0.25, 0.3, 1.4)
				AudioBed.play_at("gull_dive", global_position)
		"dive":
			flap = 1.0
			tilt = clampf(vel.x * 0.0007, -0.6, 0.6)
			ember = Vector3(0.12, 0.3, 0.28)
			if keeper and keeper.has_method("hurt_from"):
				var chest := keeper.global_position + Vector2(0, -90)
				if chest.distance_to(global_position) < 60.0:
					keeper.call("hurt_from", global_position)
					if state == "dive":
						state = "rise"
						cool = 1.8
			if state == "dive" and (global_position.y >= floor_y - 46.0 or timer <= 0.0):
				state = "landed"
				timer = 1.0
				vel = Vector2.ZERO
				if global_position.y >= floor_y - 60.0:
					global_position.y = floor_y - 46.0
					Art.sparks(get_parent(), global_position + Vector2(0, 40), 8, Color(0.8, 1.2, 1.2, 0.6), 160.0, 0.4)
					AudioBed.play_at("wing", global_position, 2.0)
		"landed":
			# Down, wings loose. This is when it can be reached.
			flap = -0.55 + sin(t * 5.0) * 0.08
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta))
			if global_position.y < floor_y - 46.0:
				vel.y += 900.0 * delta
			if held > 0.0:
				timer = maxf(timer, 0.3)
				ember = Vector3(0.3, 0.24, 0.1) * calm_charge
			if timer <= 0.0:
				state = "rise"
				cool = 1.7
				AudioBed.play_at("wing", global_position)
		"rise":
			flap = sin(t * 13.0)
			var back := home - position
			vel = vel.lerp(back.normalized() * 400.0, 1.0 - exp(-4.0 * delta))
			tilt = clampf(vel.x * 0.001, -0.3, 0.3)
			if back.length() < 60.0:
				state = "circle"
		"reel":
			flap = sin(t * 24.0)
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
			tilt = sin(t * 30.0) * 0.2
			if timer <= 0.0:
				state = "rise"
				cool = 1.4
		"calm":
			# It keeps its circle, and leaves it when another fear is still hunting.
			if not Kindled.lapse(self, delta, "circle"):
				state = "circle"
			elif not Kindled.fly(self, delta):
				var ring := home + Vector2(cos(t * 0.6) * 200.0, -60.0 + sin(t * 1.2) * 30.0)
				vel = vel.lerp((ring - position) * 1.6, 1.0 - exp(-2.0 * delta))
			tilt = clampf(vel.x * 0.001, -0.25, 0.25)
			flap = sin(t * 5.0)
			ember = Vector3(0.28, 0.2, 0.04)
			glow.color = Color("ffd98a")
	position += vel * delta
	sprite.rotation = lerp_angle(sprite.rotation, tilt, 1.0 - exp(-10.0 * delta))
	var bank := tilt * 0.56 + flash * 0.28
	var angle := 0.62 * flap
	var tail := Vector2(-bank * 38, -vel.y * 0.014)
	var high := 1.0
	match state:
		"mark":
			# Brake spread wide, then draw the primaries up for the stoop.
			var load_up := smoothstep(0.0, 0.45, 0.62 - timer)
			angle = angle * (1.0 - load_up) - 0.25 * load_up
			high -= 0.14 * load_up
		"dive":
			angle = 0.99
			high += 0.1
		"landed":
			var brace := smoothstep(0.75, 1.0, timer)
			high = 0.78 - brace * 0.14
			angle = -0.50 + 0.055 * sin(t * 5) - brace * 0.18
			tail.y = -5
		"rise":
			angle *= 1.25
		"circle":
			angle *= 0.72 + 0.28 * sin(t * 1.8)
	sprite.beat(delta, angle + 0.36 * PaintRig.Plate.nip(self), bank, 19, tail, 29)
	sprite.scale.y = lerpf(sprite.scale.y, high, 1.0 - exp(-24 * delta))
	sprite.position.y = 46.0 - sprite.scale.y * 56.0 if state == "landed" else 0.0
	mat.set_shader_parameter("flash", flash)
	mat.set_shader_parameter("ember", ember)
	glow.energy = lerpf(glow.energy, 0.7 if state == "mark" or state == "dive" else 0.3, 0.12)
