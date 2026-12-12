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
var fit := 1.0
var sprite: Sprite2D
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
	sprite = Sprite2D.new()
	if ResourceLoader.exists(Art.MANNEQUIN):
		sprite.texture = load(Art.MANNEQUIN)
		fit = TALL / sprite.texture.get_height()
		sprite.scale = Vector2(fit, fit)
		sprite.centered = false
		sprite.offset = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height())
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/hem.gdshader")
	mat.set_shader_parameter("hem", 0.55)
	sprite.material = mat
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
		sprite.scale = Vector2(fit * look, fit)
		sprite.position.y = sin(t * 0.7) * 2.5
	if mat:
		mat.set_shader_parameter("sway", t * 0.85)
		mat.set_shader_parameter("stride", sin(t * 1.3) * 0.28)
		mat.set_shader_parameter("flash", flash)
		mat.set_shader_parameter("ember", Vector3(0.22, 0.12, 0.05) if calmed else Vector3.ZERO)
	move_and_slide()
