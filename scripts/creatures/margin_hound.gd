class_name MarginHound
extends CharacterBody2D

## A dog of crossed-out sentences. It edits whatever keeps moving.
## Light held on it lets the sentence stay.

const TALL := 150.0

var home := 0.0
var span := 180.0
var dir := 1.0
var state := "pad"
var timer := 1.2
var hp := 2
var calmed := false
var calm_charge := 0.0
var held := 0.0
var flash := 0.0
var sprite: Sprite2D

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
	shape.size = Vector2(120, 70)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -36)
	add_child(col)
	sprite = Sprite2D.new()
	if ResourceLoader.exists(Art.HOUND):
		sprite.texture = load(Art.HOUND)
		var s := TALL / sprite.texture.get_height()
		sprite.scale = Vector2(s, s)
		sprite.centered = false
		sprite.offset = Vector2(-sprite.texture.get_width() * 0.55, -sprite.texture.get_height())
	sprite.material = Art.unshaded()
	add_child(sprite)
	var bite := Area2D.new()
	bite.collision_layer = 0
	bite.collision_mask = 2
	var hit := RectangleShape2D.new()
	hit.size = Vector2(90, 50)
	var hcol := CollisionShape2D.new()
	hcol.shape = hit
	hcol.position = Vector2(dir * 70, -40)
	bite.add_child(hcol)
	bite.body_entered.connect(func(body: Node) -> void:
		if state == "run" and body.has_method("hurt_from"):
			body.call("hurt_from", global_position)
	)
	add_child(bite)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -70)

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.25
	calm_charge = minf(1.0, calm_charge + delta * 0.7)
	if calm_charge >= 1.0:
		calmed = true
		state = "calm"
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position)
		Fx.ring(get_parent(), hit_center(), 220.0, Color(1.2, 0.7, 0.4, 0.8), 0.5)

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		return
	hp -= power
	flash = 0.8
	velocity.x = signf(global_position.x - from.x) * 200.0
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("shatter", global_position)
		Fx.shards(get_parent(), hit_center(), 10, Color(0.6, 0.4, 0.9))
		queue_free()
	else:
		AudioBed.play_at("beetle_voice", global_position, 2.0, 0.8)

func _physics_process(delta: float) -> void:
	if flash > 0.0:
		flash -= delta
	held = maxf(0.0, held - delta)
	if not calmed and held <= 0.0:
		calm_charge = maxf(0.0, calm_charge - delta * 0.3)
	if not is_on_floor():
		velocity.y = minf(velocity.y + Feel.GRAVITY * delta, 1400.0)
	else:
		velocity.y = 0.0
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	if calmed and not Kindled.lapse(self, delta, "pad"):
		pass
	if calmed:
		Kindled.drive(self, delta, 200.0)
	elif keeper and held <= 0.0 and absf(keeper.global_position.x - global_position.x) < 520.0 and absf(keeper.global_position.y - global_position.y) < 180.0:
		dir = signf(keeper.global_position.x - global_position.x)
		if dir == 0.0:
			dir = 1.0
		state = "run"
		velocity.x = dir * 260.0
	else:
		state = "pad"
		if absf(global_position.x - home) > span:
			dir = signf(home - global_position.x)
		velocity.x = dir * 70.0
	sprite.flip_h = dir < 0.0
	sprite.modulate = Color(2.0, 1.4, 1.0) if flash > 0.0 else Color.WHITE
	move_and_slide()
