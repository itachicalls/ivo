class_name WeirHeron
extends CharacterBody2D

# The weir's heron stands in the shallows and waits. Its neck is a drawn
# bow: it coils, and the beak goes farther than it looks like it should.
# Lantern-light holds it where it stands. The cloak turns the beak aside.

const TALL := 262.0
const REACH := 215.0

var home := 0.0
var span := 240.0
var dir := -1.0
var state := "wait"
var timer := 0.0
var cool := 0.6
var hp := 3
var calm_charge := 0.0
var calmed := false
var held := 0.0
var flash := 0.0
var t := 0.0
var lean := 0.0
var push := 0.0
var struck := false
var sprite: PaintRig.Plate
var mat: ShaderMaterial
var glow: PointLight2D

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("calmable")
	add_to_group("foe")
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 6
	home = position.x
	t = position.x * 0.009
	var shape := RectangleShape2D.new()
	shape.size = Vector2(56, 150)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -75)
	add_child(col)
	sprite = PaintRig.Plate.new(Art.HERON, TALL, PaintRig.Plate.Cut.HERON, Vector2(0.42, 1))
	mat = sprite.mat
	sprite.z_index = 8
	sprite.position = Vector2(0, 8)
	add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("8fe6d8")
	glow.energy = 0.3
	glow.position = Vector2(0, -170)
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.8
	add_child(glow)

func hit_center() -> Vector2:
	return global_position + Vector2(dir * 10.0, -120)

func soothe() -> void:
	if calmed:
		return
	calmed = true
	state = "calm"

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.2
	calm_charge = minf(1.0, calm_charge + delta / 2.2)
	if calm_charge >= 1.0:
		soothe()
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position, 0.0, 0.8)
		Fx.ring(get_parent(), hit_center(), 300.0, Color(1.5, 1.3, 0.8, 0.9), 0.7)
		Fx.moths(get_parent(), hit_center(), 5)
		SaveGame.write_save()

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		# The beak went into the cloak and did not come back out cleanly.
		state = "reel"
		timer = 1.2
		velocity.x = -dir * 150.0
		AudioBed.play_at("clang", global_position, -3.0, 1.2)
		return
	hp -= power * (2 if state == "reel" else 1)
	flash = 1.0
	velocity.x = signf(global_position.x - from.x) * 140.0
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("heron_voice", global_position, 2.0, 0.7)
		AudioBed.play_at("shatter", global_position, -3.0)
		Fx.shards(get_parent(), hit_center(), 14, Color(0.9, 1.4, 1.3))
		Fx.burst(get_parent(), hit_center(), 280.0, Color(1.0, 1.6, 1.5))
		Fx.moths(get_parent(), hit_center(), 4, Color(0.9, 1.3, 1.3))
		SaveGame.write_save()
		sprite.shed(self, Vector2(0, 5), dir * 0.76, Vector2(0.85, 0.54), 0.48)
		queue_free()
	else:
		AudioBed.play_at("heron_voice", global_position, 0.0, 1.3)

func _floor_ahead(way: float) -> bool:
	var from := global_position + Vector2(way * 50.0, -12.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 70), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _physics_process(delta: float) -> void:
	t += delta
	timer = maxf(0.0, timer - delta)
	cool = maxf(0.0, cool - delta)
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 5.0)
	if not is_on_floor():
		velocity.y += Feel.GRAVITY * delta
	var ember := Vector3.ZERO
	var want_lean := sin(t * 1.4) * 0.02
	var want_push := 0.0
	if calmed and not Kindled.lapse(self, delta, "wait"):
		pass
	if calmed:
		Kindled.drive(self, delta, 70.0)
		want_lean = 0.2
		ember = Vector3(0.2, 0.14, 0.02)
		glow.color = Color("ffd98a")
	else:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		var to := Vector2(9999, 0)
		if player:
			to = player.global_position - global_position
		var sees := absf(to.x) < 600.0 and absf(to.y) < 170.0 and not Game.talking and not Game.revising
		var lit := held > 0.0
		if lit:
			ember = Vector3(0.3, 0.24, 0.1) * calm_charge
		else:
			calm_charge = maxf(0.0, calm_charge - delta * 0.18)
		match state:
			"wait":
				velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
				if sees:
					dir = signf(to.x) if to.x != 0.0 else dir
					if lit:
						pass
					elif absf(to.x) > REACH and _floor_ahead(dir) and absf(position.x + dir * 20.0 - home) < span:
						velocity.x = dir * 78.0
						want_lean = 0.06 + sin(t * 7.0) * 0.03
					elif absf(to.x) <= REACH + 30.0 and cool <= 0.0:
						state = "coil"
						timer = 0.52
						AudioBed.play_at("heron_voice", global_position)
			"coil":
				# The neck draws back. This is the warning.
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
				want_lean = -0.34
				want_push = -26.0
				ember = Vector3(0.2, 0.5, 0.45) * (0.5 + 0.5 * sin(t * 44.0))
				if lit:
					state = "wait"
					cool = 0.6
				elif timer <= 0.0:
					state = "thrust"
					timer = 0.2
					struck = false
					AudioBed.play_at("heron_thrust", global_position)
			"thrust":
				want_lean = 0.62
				want_push = 84.0
				if player and not struck and player.has_method("hurt_from"):
					var ahead := to.x * dir
					if ahead > -10.0 and ahead < REACH and absf(to.y) < 130.0:
						struck = true
						player.call("hurt_from", global_position)
				if timer <= 0.0 and state == "thrust":
					state = "spent"
					timer = 0.95
			"spent":
				# Bent over its own miss. This is the opening.
				want_lean = 0.4
				want_push = 40.0
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
				if timer <= 0.0:
					state = "wait"
					cool = 0.7
			"reel":
				want_lean = -0.2 + sin(t * 22.0) * 0.1
				want_push = -30.0
				velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
				ember = Vector3(0.2, 0.2, 0.3)
				if timer <= 0.0:
					state = "wait"
					cool = 0.5
	# Start unfurling on the transition, not one step after the beak can hit.
	if state == "thrust":
		want_push = 84.0
		want_lean = 0.62
	elif state == "coil":
		var draw := smoothstep(0.0, 0.4, 0.52 - timer)
		want_push *= draw
		want_lean *= draw
	elif state == "spent":
		want_push *= smoothstep(0.0, 0.38, timer)
		want_lean *= smoothstep(0.0, 0.38, timer)
	var quick := 44.0 if state == "thrust" else 11.0
	lean = lerpf(lean, want_lean, 1.0 - exp(-quick * delta))
	push = lerpf(push, want_push, 1.0 - exp(-quick * delta))
	var walk := sprite.step(delta, absf(velocity.x), 42)
	var jab := PaintRig.Plate.nip(self)
	var neck := Vector2(push * 0.75 + 16 * jab - 20 * flash, absf(push) * 0.38 + calm_charge * 9)
	neck.y += sin(t * 2.6) * 3 - absf(walk.y) * 4
	var throat := Vector2(-7 * sin(t * 2.6) - push * 0.12, 2 * walk.x)
	var step_x := 8 * walk.x
	sprite.bend(neck, throat, Vector2(step_x, -maxf(0, walk.y) * 16), Vector2(-step_x, minf(0, walk.y) * 16))
	sprite.rotation = (lean * 0.67 - flash * 0.12) * dir
	sprite.position = Vector2(push * 0.16 * dir, 5.0)
	sprite.scale.x = sprite.facing(dir, delta, 0.17)
	glow.position = sprite.transform * (Vector2(10, -194) + neck)
	mat.set_shader_parameter("flash", flash)
	mat.set_shader_parameter("ember", ember)
	glow.energy = lerpf(glow.energy, 0.65 if state == "coil" else 0.3, 0.15)
	move_and_slide()
