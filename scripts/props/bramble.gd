class_name Bramble
extends Node2D

# Woven roots that have forgotten they were ever anything but a fence.
# They bite. Held lantern-light makes them remember and draw back.

var count := 3
var shy := 0.0
var open := 0.0
var spires: Array[Sprite2D] = []
var heights: Array[float] = []
var area: Area2D

func _ready() -> void:
	add_to_group("beamed")
	add_to_group("thorn")
	z_index = 7
	var width := 0.0
	if ResourceLoader.exists(Art.GATE):
		var tex: Texture2D = load(Art.GATE)
		for i in count:
			var sprite := Sprite2D.new()
			sprite.texture = tex
			var tall := 96.0 + 34.0 * absf(sin(float(i) * 2.3 + position.x))
			var sc := tall / tex.get_height()
			sprite.centered = false
			sprite.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
			sprite.scale = Vector2(sc * 1.15, sc)
			sprite.position = Vector2((float(i) - float(count - 1) * 0.5) * 46.0, 10.0)
			sprite.rotation = (float(i) - float(count - 1) * 0.5) * 0.13
			sprite.modulate = Color(1.0, 0.8, 0.86)
			add_child(sprite)
			spires.append(sprite)
			heights.append(sc)
		width = float(count) * 46.0
	area = Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(40.0, width - 16.0), 76.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -38)
	area.add_child(col)
	add_child(area)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -50)

func receive_beam(delta: float) -> void:
	shy = minf(1.0, shy + delta * 2.2)
	if shy >= 1.0:
		open = 4.0

func _physics_process(delta: float) -> void:
	shy = maxf(0.0, shy - delta * 0.5)
	open = maxf(0.0, open - delta)
	var drawn := open > 0.0
	var t := Time.get_ticks_msec() * 0.001
	for i in spires.size():
		var sprite := spires[i]
		var want := heights[i] * (0.2 if drawn else 1.0 - shy * 0.25)
		sprite.scale.y = lerpf(sprite.scale.y, want, 1.0 - exp(-9.0 * delta))
		sprite.skew = sin(t * 1.4 + float(i)) * 0.03 + shy * sin(t * 30.0) * 0.02
	if drawn:
		return
	for body in area.get_overlapping_bodies():
		if body is Ivo:
			(body as Ivo).hurt_from(global_position)
