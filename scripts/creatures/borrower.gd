class_name Borrower
extends CharacterBody2D

## A prototype with something missing. It wants what the keeper has, and what it can
## reach is the glow: it runs up, takes the oil out of the lantern, and runs off with it.
## Light held on it, while there is any, quiets it. The painting faces right.

const TALL := 118.0

var home := 0.0
var span := 220.0
var dir := 1.0
var hp := 2
var state := "roam"
var calmed := false
var calm_charge := 0.0
var held := 0.0
var flash := 0.0
var cool := 0.0
var carry := 0.0
var t := 0.0
var sprite: PaintRig.Plate
var reach := 0.0
var mat: ShaderMaterial
var ember: PointLight2D

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("calmable")
	add_to_group("foe")
	add_to_group("wild")
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 8
	z_index = 6
	home = position.x
	t = position.x * 0.017
	var shape := RectangleShape2D.new()
	shape.size = Vector2(44, 84)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -44)
	add_child(col)
	sprite = PaintRig.Plate.new(Art.BORROWER, TALL, PaintRig.Plate.Cut.COAT, Vector2(0.48, 0.87))
	mat = sprite.mat
	mat.set_shader_parameter("hand", Vector4(0.5, 0.58, 0.15, 0.19))
	sprite.modulate = Color(0.92, 0.9, 1.0)
	add_child(sprite)
	ember = PointLight2D.new()
	ember.color = Color("ffc27a")
	ember.energy = 0.0
	ember.position = Vector2(0, -70)
	if ResourceLoader.exists(Art.COOKIE):
		ember.texture = load(Art.COOKIE)
		ember.texture_scale = 0.5
	add_child(ember)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -TALL * 0.5)

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.25
	calm_charge = minf(1.0, calm_charge + delta * 1.3)
	if calm_charge >= 1.0:
		calmed = true
		state = "roam"
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position)
		Fx.ring(get_parent(), hit_center(), 170.0, Color(1.3, 1.1, 0.7, 0.8), 0.45)

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		state = "flee"
		cool = 1.2
		dir = signf(global_position.x - from.x)
		return
	hp -= power
	flash = 1.0
	velocity = Vector2(signf(global_position.x - from.x) * 220.0, -160.0)
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("shatter", global_position, -3.0, 1.3)
		Fx.shards(get_parent(), hit_center(), 8, Color(0.95, 0.9, 0.75))
		sprite.shed(self, Vector2(0, -17), -dir * 0.17, Vector2(0.35, 1.05), 0.34)
		queue_free()
	else:
		AudioBed.play_at("wick_hurt", global_position, -2.0, 1.4)

func _floor_ahead(way: float) -> bool:
	var from := global_position + Vector2(way * 40.0, -10.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 80.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _take(keeper: Node2D) -> void:
	if Game.soot <= 0.06:
		return
	carry = 3.2
	Game.soot = 0.0
	Game.note_soot()
	AudioBed.play_at("wick_voice", global_position, 4.0, 1.5)
	AudioBed.play_at("beam_on", global_position, 0.0, 0.7)
	Fx.moths(get_parent(), keeper.global_position + Vector2(0, -90), 4, Color(1.4, 1.2, 0.8))
	Fx.ring(get_parent(), hit_center(), 190.0, Color(1.4, 1.15, 0.7, 0.8), 0.4)

func _physics_process(delta: float) -> void:
	t += delta
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 4.0)
	cool = maxf(0.0, cool - delta)
	carry = maxf(0.0, carry - delta)
	if not calmed and held <= 0.0:
		calm_charge = maxf(0.0, calm_charge - delta * 0.25)
	if not is_on_floor():
		velocity.y = minf(velocity.y + Feel.GRAVITY * delta, 1400.0)
	else:
		velocity.y = 0.0
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	if calmed and not Kindled.lapse(self, delta, "roam"):
		pass
	if calmed:
		Kindled.drive(self, delta, 110.0)
		if not _floor_ahead(signf(velocity.x)):
			velocity.x = 0.0
	elif keeper == null or Game.talking or Game.revising:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	else:
		var to := keeper.global_position - global_position
		match state:
			"roam":
				if absf(global_position.x - home) > span:
					dir = signf(home - global_position.x)
				velocity.x = dir * 46.0
				if cool <= 0.0 and absf(to.x) < 330.0 and absf(to.y) < 150.0 and Game.soot > 0.2:
					state = "reach"
			"reach":
				dir = signf(to.x) if to.x != 0.0 else dir
				velocity.x = dir * 250.0
				if absf(to.x) < 52.0 and absf(to.y) < 120.0:
					_take(keeper)
					state = "flee"
					cool = 2.6
					dir = -dir
				elif absf(to.x) > 520.0 or Game.soot <= 0.2:
					state = "roam"
			"flee":
				velocity.x = dir * 270.0
				if cool <= 1.2:
					state = "roam"
		if is_on_floor() and not _floor_ahead(signf(velocity.x)):
			velocity.x = 0.0
			dir = -dir
			if state == "reach":
				state = "roam"
				cool = 1.0
	var pace := clampf(absf(velocity.x) / 250.0, 0.0, 1.0)
	if absf(velocity.x) > 8.0:
		dir = signf(velocity.x)
	var skip := sprite.step(delta, absf(velocity.x), 30.0)
	var clutch := smoothstep(2.7, 3.2, carry)
	reach = lerpf(reach, 1.0 if state == "reach" else 0.0, 1.0 - exp(-16 * delta))
	var hand := Vector2(6 * reach + 3 * skip.x, -8 * reach - 5 * clutch)
	hand.x += PaintRig.Plate.nip(self) * 5
	var chin := Vector2(3 * reach - 4 * clutch - 5 * flash, 1.4 * sin(t * 2.9) + 3 * calm_charge)
	sprite.bend(chin, hand, Vector2(2 * skip.x, -2 * absf(skip.y)), Vector2(-2 * skip.x, 0))
	sprite.scale.x = sprite.facing(dir, delta, 0.17)
	sprite.position.y = -skip.y * skip.y * (2 + 6 * pace)
	sprite.rotation = lerpf(sprite.rotation, dir * (0.1 * pace + 0.14 * reach - 0.25 * flash - 0.16 * clutch), 1.0 - exp(-16 * delta))
	ember.position = sprite.transform * (Vector2(4, -42) + hand)
	if mat:
		mat.set_shader_parameter("flash", flash)
		mat.set_shader_parameter("ember", Vector3(0.3, 0.2, 0.05) if calmed or carry > 0.0 else Vector3.ZERO)
	ember.energy = lerpf(ember.energy, 0.9 if carry > 0.0 else (0.35 if calmed else 0.0), 0.12)
	move_and_slide()
