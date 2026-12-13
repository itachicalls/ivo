class_name SnuffBeetle
extends CharacterBody2D

# A fear in armour. It puts lights out by running at them. The lantern rings
# off its shell: it is only soft behind, and underneath. Catch its charge on
# the cloak, let it run itself into a wall, or come down on its back, and it
# turns over. On its back it can be broken, or quieted.

const TALL := 104.0
const CHARGE := 520.0

var home := 0.0
var span := 260.0
var dir := 1.0
var state := "graze"
var timer := 0.0
var hp := 3
var calm_charge := 0.0
var calmed := false
var flash := 0.0
var held := 0.0
var cool := 0.8
var turned := 0.0
var t := 0.0
var sprite: PaintRig.Plate
var mat: ShaderMaterial
var glow: PointLight2D
var bite: Area2D

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("calmable")
	add_to_group("foe")
	add_to_group("wild")
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 6
	home = position.x
	dir = 1.0 if int(position.x) % 2 == 0 else -1.0
	t = position.x * 0.01
	var shape := RectangleShape2D.new()
	shape.size = Vector2(104, 60)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -30)
	add_child(col)
	sprite = PaintRig.Plate.new(Art.BEETLE, TALL, PaintRig.Plate.Cut.BEETLE, Vector2(0.5, 0.5))
	mat = sprite.mat
	sprite.z_index = 8
	sprite.position = Vector2(0, -TALL * 0.5 + 6.0)
	add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("d86bff")
	glow.energy = 0.3
	glow.position = Vector2(0, -52)
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.6
	add_child(glow)
	bite = Area2D.new()
	bite.collision_layer = 0
	bite.collision_mask = 2
	var hit := RectangleShape2D.new()
	hit.size = Vector2(120, 70)
	var hcol := CollisionShape2D.new()
	hcol.shape = hit
	hcol.position = Vector2(0, -36)
	bite.add_child(hcol)
	add_child(bite)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -46)

func on_back() -> bool:
	return state == "turned"

func soothe() -> void:
	calmed = true
	state = "calm"

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.2
	if not on_back():
		return
	calm_charge = minf(1.0, calm_charge + delta * 1.3)
	if calm_charge >= 1.0:
		soothe()
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position)
		Fx.ring(get_parent(), hit_center(), 260.0, Color(1.5, 1.3, 0.8, 0.9), 0.6)
		Fx.moths(get_parent(), hit_center(), 4)
		SaveGame.write_save()

func receive_hit(from: Vector2, power: int = 1) -> void:
	if calmed:
		if power > 0:
			_wound(from, power)
		return
	if power <= 0:
		# Its charge met the cloak.
		if state == "charge" or state == "notice":
			_turn_over()
		return
	# A blow from the keeper himself, in the air over its back, turns it over.
	# (A thrown shard only ever meets the shell or the soft end.)
	var keeper := get_tree().get_first_node_in_group("player") as CharacterBody2D
	var by_hand := keeper != null and from.distance_to(keeper.global_position) < 2.0
	var above := by_hand and not keeper.is_on_floor() and keeper.global_position.y < global_position.y - 40.0
	if on_back():
		_wound(from, power)
	elif above:
		_turn_over()
	elif (from.x - global_position.x) * dir > 0.0:
		# The shell. The lantern rings off it and nothing gives.
		flash = 0.5
		AudioBed.play_at("clang", global_position)
		Art.sparks(get_parent(), hit_center() + Vector2(dir * 50.0, 0), 6, Color(1.2, 1.1, 1.6), 200.0, 0.3)
		velocity.x = -dir * 40.0
	else:
		_wound(from, power)

func _wound(from: Vector2, power: int) -> void:
	hp -= power
	flash = 1.0
	velocity = Vector2(signf(global_position.x - from.x) * 180.0, -160.0)
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("shatter", global_position)
		Fx.shards(get_parent(), hit_center(), 14, Color(1.3, 0.8, 1.5))
		Fx.burst(get_parent(), hit_center(), 260.0, Color(1.6, 0.9, 1.8))
		SaveGame.write_save()
		sprite.shed(self, Vector2(-dir * 17, -20), dir * 1.55, Vector2(0.66, 0.66), 0.39)
		queue_free()
	else:
		AudioBed.play_at("beetle_voice", global_position, 2.0, 1.3)

func _turn_over() -> void:
	if on_back():
		return
	state = "turned"
	timer = 2.8
	calm_charge = 0.0
	velocity = Vector2(-dir * 120.0, -330.0)
	AudioBed.play_at("beetle_flip", global_position)
	Game.add_trauma(0.15)
	Fx.burst(get_parent(), hit_center(), 180.0, Color(1.4, 1.1, 1.7))

func _floor_ahead(way: float) -> bool:
	var from := global_position + Vector2(way * 70.0, -12.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 70), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _physics_process(delta: float) -> void:
	t += delta
	timer = maxf(0.0, timer - delta)
	held = maxf(0.0, held - delta)
	cool = maxf(0.0, cool - delta)
	flash = maxf(0.0, flash - delta * 5.0)
	if not is_on_floor():
		velocity.y += Feel.GRAVITY * delta
	var ember := Vector3.ZERO
	var lean := 0.0
	var rock := 0.0
	var want_turn := 0.0
	if calmed and not Kindled.lapse(self, delta, "notice"):
		pass
	if calmed:
		Kindled.drive(self, delta, 80.0)
		ember = Vector3(0.16, 0.1, 0.02)
		glow.color = Color("ffcf8a")
		glow.energy = lerpf(glow.energy, 0.55, 0.05)
		rock = sin(t * 1.6) * 0.012
	else:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		var to := Vector2(9999, 0)
		if player:
			to = player.global_position - global_position
		var sees := absf(to.x) < 540.0 and absf(to.y) < 150.0 and not Game.talking and not Game.revising
		match state:
			"graze":
				if absf(position.x - home) > span:
					dir = -signf(position.x - home)
				if is_on_wall() or not _floor_ahead(dir):
					dir = -dir
				velocity.x = dir * 38.0
				rock = sin(t * 7.0) * 0.03
				if sees and cool <= 0.0 and is_on_floor():
					state = "notice"
					timer = 0.6
					dir = signf(to.x) if to.x != 0.0 else dir
					AudioBed.play_at("beetle_voice", global_position)
			"notice":
				# It lowers its horn and paws. This is the moment to raise the cloak.
				velocity.x = move_toward(velocity.x, -dir * 30.0, 500.0 * delta)
				lean = -0.16
				rock = sin(t * 46.0) * 0.02
				ember = Vector3(0.4, 0.12, 0.5) * (0.5 + 0.5 * sin(t * 40.0))
				if timer <= 0.0:
					state = "charge"
					timer = 1.15
					AudioBed.play_at("beetle_charge", global_position)
			"charge":
				velocity.x = dir * CHARGE
				lean = 0.14
				rock = sin(t * 30.0) * 0.03
				ember = Vector3(0.3, 0.1, 0.4)
				if int(t * 30.0) % 3 == 0:
					Art.sparks(get_parent(), global_position + Vector2(-dir * 40.0, -6), 1, Color(0.8, 0.7, 1.0, 0.5), 60.0, 0.3)
				for body in bite.get_overlapping_bodies():
					if body is Ivo and state == "charge":
						(body as Ivo).hurt_from(global_position)
				if state == "charge":
					if is_on_wall():
						_turn_over()
						Game.add_trauma(0.2)
					elif not _floor_ahead(dir) or timer <= 0.0:
						state = "skid"
						timer = 0.55
			"skid":
				velocity.x = move_toward(velocity.x, 0.0, 1300.0 * delta)
				lean = -0.08
				if timer <= 0.0:
					state = "graze"
					cool = 1.1
			"turned":
				velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
				want_turn = 1.0
				rock = sin(t * 15.0) * 0.07
				if held > 0.0:
					ember = Vector3(0.3, 0.24, 0.1) * calm_charge
				if timer <= 0.0 and is_on_floor():
					state = "graze"
					cool = 0.9
					velocity.y = -260.0
		glow.energy = lerpf(glow.energy, 0.3 + (0.3 if state == "notice" or state == "charge" else 0.0), 0.1)
	turned = lerpf(turned, want_turn, 1.0 - exp(-12.0 * delta))
	if sprite:
		var paw := sprite.step(delta, absf(velocity.x), 36.0 if state == "charge" else 16.0)
		var horn := Vector2(0, sin(t * 3.2) * 3.0)
		var brake := smoothstep(0.15, 0.55, timer) if state == "skid" else 0.0
		if state == "notice":
			horn = Vector2(-3, 15) * smoothstep(0.0, 0.48, 0.6 - timer)
			paw = Vector2(sin(t * 24), cos(t * 24))
		elif state == "charge":
			horn = Vector2(7, -4)
		elif state == "turned":
			paw = Vector2(sin(t * 29), cos(t * 29)) * (1.0 - calm_charge)
		var jolt := flash * flash
		var kick := 6.0 + turned * 4.0
		sprite.bend(horn + Vector2(6 * PaintRig.Plate.nip(self) - 12 * jolt, -8 * brake),
			Vector2(-3 * paw.x, 6 * jolt - 3 * brake),
			Vector2(paw.x, -maxf(0.0, paw.y)) * kick, Vector2(-paw.x, minf(0.0, paw.y)) * kick)
		sprite.scale.x = sprite.facing(dir, delta)
		sprite.rotation = (lean - jolt * 0.13) * dir + rock + turned * PI * dir
		# Let the corners of the shell clear the turf on both rolls.
		sprite.position.y = -TALL * 0.5 + 6.0 - absf(paw.y) * 2.0 + turned * 8.0 - sin(turned * PI) * 22.0
	mat.set_shader_parameter("flash", flash)
	mat.set_shader_parameter("ember", ember)
	move_and_slide()
