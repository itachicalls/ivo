class_name SaltChorus
extends CharacterBody2D

## One of the figures that applauds a wound. The painting faces right.
## The lantern can quiet it, and a strike can break it.

const TALL := 240.0

var hp := 3
var dir := 1.0
var calmed := false
var calm_charge := 0.0
var held := 0.0
var flash := 0.0
var swipe := 0.0
var t := 0.0
var sprite: PaintRig.Plate
var brace := 0.0
var mat: ShaderMaterial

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
	t = position.x * 0.01
	var shape := RectangleShape2D.new()
	shape.size = Vector2(54, 150)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -78)
	add_child(col)
	sprite = PaintRig.Plate.new(Art.MANNEQUIN, TALL, PaintRig.Plate.Cut.COAT, Vector2(0.5, 0.95))
	mat = sprite.mat
	mat.set_shader_parameter("hand", Vector4(0.55, 0.55, 0.29, 0.29))
	sprite.modulate = Color(0.9, 0.82, 0.8)
	add_child(sprite)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -TALL * 0.48)

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.25
	calm_charge = minf(1.0, calm_charge + delta * 1.2)
	if calm_charge >= 1.0:
		calmed = true
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position)
		Fx.ring(get_parent(), hit_center(), 180.0, Color(1.2, 0.75, 0.5, 0.8), 0.45)

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		dir = signf(global_position.x - from.x)
		if dir == 0.0:
			dir = 1.0
		return
	hp -= power
	flash = 1.0
	velocity.x = signf(global_position.x - from.x) * 160.0
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("shatter", global_position)
		Fx.shards(get_parent(), hit_center(), 10, Color(0.85, 0.55, 0.45))
		sprite.shed(self, Vector2(-dir * 7, 2), dir * 0.58, Vector2(1.08, 0.28), 0.32)
		queue_free()
	else:
		AudioBed.play_at("wick_hurt", global_position, -1.0, 0.8)

func _physics_process(delta: float) -> void:
	t += delta
	swipe = maxf(0.0, swipe - delta)
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 4.0)
	if not calmed and held <= 0.0:
		calm_charge = maxf(0.0, calm_charge - delta * 0.25)
	if not is_on_floor():
		velocity.y = minf(velocity.y + Feel.GRAVITY * delta, 1400.0)
	else:
		velocity.y = 0.0
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	if calmed and not Kindled.lapse(self, delta, "stand"):
		pass
	if calmed:
		Kindled.drive(self, delta, 90.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
		if keeper and swipe <= 0.0 and not Game.talking and not Game.revising:
			var to := keeper.global_position - global_position
			if absf(to.x) < 78.0 and absf(to.y) < 110.0 and keeper.has_method("hurt_from"):
				swipe = 1.15
				keeper.call("hurt_from", global_position)
	var look := dir
	if keeper and (not calmed or Kindled.quarry(self) == null):
		var toward := signf(keeper.global_position.x - global_position.x)
		if toward != 0.0:
			look = toward
			if not calmed:
				dir = toward
	if sprite:
		var step := sprite.step(delta, absf(velocity.x), 38.0)
		var ready := keeper and not calmed and swipe < 0.24 and global_position.distance_to(keeper.global_position) < 165
		brace = lerpf(brace, 1.0 if ready else 0.0, 1.0 - exp(-14 * delta))
		# A stiff double knock: the wrists arrive before the nodding head.
		var clap := maxf(smoothstep(0.86, 1.15, swipe), PaintRig.Plate.nip(self))
		var nod := sin(21 * (1.15 - swipe)) * smoothstep(0.38, 1.0, swipe)
		var head := Vector2(6 * nod - 10 * flash, 4 * sin(t * 1.8) + 7 * calm_charge)
		var hands := Vector2(18 * clap - 6 * brace, -18 * brace - 6 * clap + 4 * sin(t * 1.6))
		sprite.bend(head, hands, Vector2(step.x * 6, -5 * maxf(0, step.y)), Vector2(-step.x * 6, 5 * minf(0, step.y)))
		sprite.scale.x = sprite.facing(look, delta)
		sprite.rotation = look * (0.12 * clap - 0.08 * brace - flash * 0.14 + 0.013 * sin(t * 1.3))
	if mat:
		mat.set_shader_parameter("flash", flash)
		mat.set_shader_parameter("ember", Vector3(0.22, 0.12, 0.05) if calmed else Vector3.ZERO)
	move_and_slide()
