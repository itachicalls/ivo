class_name InkStroke
extends Node2D

## A sentence the lantern wrote, solid only while the ink is wet.
var life := 2.6
var wide := 300.0
var sprite: Sprite2D

func _ready() -> void:
	z_index = 4
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(wide, 16)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 8)
	col.one_way_collision = true
	body.add_child(col)
	add_child(body)
	if ResourceLoader.exists(Art.INK_STROKE):
		sprite = Sprite2D.new()
		sprite.texture = load(Art.INK_STROKE)
		var s := wide / sprite.texture.get_width()
		sprite.scale = Vector2(s, s * 0.55)
		sprite.position = Vector2(0, 18)
		sprite.material = Art.unshaded()
		add_child(sprite)

func _process(delta: float) -> void:
	if life > 100.0:
		return
	life -= delta
	if sprite and life < 0.6:
		sprite.modulate.a = clampf(life / 0.6, 0.0, 1.0)
	if life <= 0.0:
		queue_free()
