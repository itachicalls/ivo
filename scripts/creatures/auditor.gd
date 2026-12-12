class_name Auditor
extends CharacterBody2D

## A polite giant. It files anything that was not written down.
## Quiet Step — the cloak up, the feet slow — is not a line it can read.

const TALL := 340.0

var home := 0.0
var span := 220.0
var dir := -1.0
var state := "walk"
var noticed := false
var hp := 4
var calmed := false
var calm_charge := 0.0
var held := 0.0
var flash := 0.0
var t := 0.0
var sprite: Sprite2D
var mat: ShaderMaterial

func _ready() -> void:
	add_to_group("foe")
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("calmable")
	add_to_group("wild")
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 8
	home = position.x
	var shape := RectangleShape2D.new()
	shape.size = Vector2(80, 200)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -110)
	add_child(col)
	sprite = Sprite2D.new()
	if ResourceLoader.exists(Art.AUDITOR):
		sprite.texture = load(Art.AUDITOR)
		var s := TALL / sprite.texture.get_height()
		sprite.scale = Vector2(s, s)
		sprite.centered = false
		sprite.offset = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height())
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/hem.gdshader")
	mat.set_shader_parameter("hem", 0.58)
	sprite.material = mat
	add_child(sprite)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -180)

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.25
	calm_charge = minf(1.0, calm_charge + delta * 0.85)
	if calm_charge >= 1.0:
		calmed = true
		state = "walk"
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position)
		Fx.ring(get_parent(), hit_center(), 220.0, Color(1.15, 0.7, 0.55, 0.75), 0.5)

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		return
	hp -= power
	flash = 1.0
	velocity.x = signf(global_position.x - from.x) * 140.0
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("shatter", global_position)
		Fx.shards(get_parent(), hit_center(), 12, Color(0.55, 0.35, 0.5))
		queue_free()

func sees(keeper: Node2D) -> bool:
	if keeper == null:
		return false
	if absf(keeper.global_position.x - global_position.x) > 340.0:
		return false
	if absf(keeper.global_position.y - global_position.y) > 220.0:
		return false
	if keeper.has_method("is_quiet") and bool(keeper.call("is_quiet")):
		return false
	return true

func _physics_process(delta: float) -> void:
	t += delta
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 4.0)
	if not calmed and held <= 0.0:
		calm_charge = maxf(0.0, calm_charge - delta * 0.2)
	if not is_on_floor():
		velocity.y = minf(velocity.y + Feel.GRAVITY * delta, 1400.0)
	else:
		velocity.y = 0.0
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	if calmed and not Kindled.lapse(self, delta, "walk"):
		pass
	if calmed:
		Kindled.drive(self, delta, 70.0)
		noticed = false
		state = "walk"
	else:
		noticed = sees(keeper)
		if noticed:
			state = "file"
			dir = signf(keeper.global_position.x - global_position.x)
			if dir == 0.0:
				dir = 1.0
			velocity.x = dir * 90.0
			if absf(keeper.global_position.x - global_position.x) < 90.0 and keeper.has_method("hurt_from"):
				keeper.call("hurt_from", global_position)
		else:
			state = "walk"
			if absf(global_position.x - home) > span:
				dir = signf(home - global_position.x)
			velocity.x = dir * 40.0
	var pace := clampf(absf(velocity.x) / 90.0, 0.0, 1.0)
	sprite.flip_h = false
	sprite.position.y = sin(t * (2.2 + pace * 4.0)) * (2.0 + pace * 3.0)
	sprite.rotation = lerpf(sprite.rotation, 0.06 * dir if noticed or calmed else 0.0, 0.12)
	if mat:
		mat.set_shader_parameter("sway", t * (1.1 + pace * 2.4))
		mat.set_shader_parameter("stride", sin(t * (5.0 + pace * 4.0)) * pace)
		mat.set_shader_parameter("flash", flash)
		mat.set_shader_parameter("ember", Vector3(0.22, 0.1, 0.05) if calmed else (Vector3(0.22, 0.05, 0.08) if noticed else Vector3.ZERO))
	move_and_slide()
