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
var sprite: Sprite2D

func _ready() -> void:
	add_to_group("foe")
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
	sprite.material = Art.unshaded()
	add_child(sprite)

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
	if not is_on_floor():
		velocity.y = minf(velocity.y + Feel.GRAVITY * delta, 1400.0)
	else:
		velocity.y = 0.0
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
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
	sprite.flip_h = dir > 0.0
	move_and_slide()
