class_name MemorySurface
extends Node2D

var driven := false
var forced := 0.0
var linger := 0.0
var solid := false
var mat: ShaderMaterial
var body: StaticBody2D
var half := 100.0

func build(oil_path: String, sketch_path: String, x0: float, x1: float, y: float) -> void:
	position = Vector2((x0 + x1) * 0.5, y)
	if not ResourceLoader.exists(oil_path):
		return
	var oil: Texture2D = load(oil_path)
	var sprite := Sprite2D.new()
	sprite.texture = oil
	var width := maxf(8.0, x1 - x0)
	half = width * 0.45
	var sc := width / oil.get_width()
	var top := _opaque_top(oil)
	var h := oil.get_height() * sc
	sprite.scale = Vector2(sc, sc)
	sprite.position = Vector2(0, h * 0.5 - top * h)
	sprite.z_index = 5
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/memory.gdshader")
	var sketch: Texture2D = oil
	if ResourceLoader.exists(sketch_path):
		sketch = load(sketch_path)
	mat.set_shader_parameter("sketch_tex", sketch)
	mat.set_shader_parameter("lit_amount", 0.0)
	sprite.material = mat
	add_child(sprite)
	body = StaticBody2D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width * 0.9, 26)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 13)
	body.add_child(col)
	add_child(body)

func _opaque_top(tex: Texture2D) -> float:
	var img := tex.get_image()
	if img == null:
		return 0.35
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(1, int(w / 32.0))
	for y in range(h):
		var x := 0
		while x < w:
			var px := img.get_pixel(x, y)
			if px.a > 0.45 and px.r + px.g + px.b > 0.18:
				return float(y) / float(h)
			x += step
	return 0.35

func _physics_process(delta: float) -> void:
	if mat == null or body == null:
		return
	var target := forced
	if not driven:
		var lamp := Game.lantern_position
		var nearest := Vector2(clampf(lamp.x, global_position.x - half, global_position.x + half), global_position.y)
		var d := nearest.distance_to(lamp)
		target = clampf(1.0 - d / maxf(1.0, Game.lantern_radius), 0.0, 1.0)
	if target > 0.58:
		linger = 0.42
		if not solid and is_inside_tree():
			# The span remembers it is a bridge.
			AudioBed.play_at("span", global_position)
		solid = true
	else:
		linger = maxf(0.0, linger - delta)
		solid = linger > 0.0
	var shown := target if solid else target
	if solid and target < 0.58:
		shown = maxf(target, 0.55)
	mat.set_shader_parameter("lit_amount", shown)
	body.collision_layer = 1 if solid else 0
