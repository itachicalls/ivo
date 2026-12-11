class_name PaintRig
extends Node2D

# One finished painting, cut once along a vertical line so the tail can
# move apart from the body. Feet sit on this node's origin.

var body: Sprite2D
var tail_pivot: Node2D
var tail: Sprite2D
var body_mat: ShaderMaterial
var tail_mat: ShaderMaterial
var phase := 0.0
var height := 120.0
var base_scale := Vector2.ONE
var lift := 0.0
var pivot_home := Vector2.ZERO

func build(tex: Texture2D, pixel_height: float, tail_cut: float, tail_root: float = 0.45) -> void:
	height = pixel_height
	var s := pixel_height / tex.get_height()
	var width := tex.get_width() * s
	base_scale = Vector2(s, s)
	body = Sprite2D.new()
	body.texture = tex
	body.scale = base_scale
	body_mat = _half(tail_cut, false)
	body.material = body_mat
	body.position = Vector2(0, -pixel_height * 0.5)
	tail_pivot = Node2D.new()
	tail_pivot.position = Vector2((tail_cut - 0.5) * width, -pixel_height * (1.0 - tail_root))
	pivot_home = tail_pivot.position
	add_child(tail_pivot)
	add_child(body)
	tail = Sprite2D.new()
	tail.texture = tex
	tail.scale = base_scale
	tail.position = body.position - tail_pivot.position
	tail_mat = _half(tail_cut, true)
	tail.material = tail_mat
	tail_pivot.add_child(tail)

func _half(cut: float, is_tail: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/split.gdshader")
	mat.set_shader_parameter("cut", cut)
	mat.set_shader_parameter("keep_tail", 1.0 if is_tail else 0.0)
	return mat

func set_flash(amount: float) -> void:
	body_mat.set_shader_parameter("flash", amount)
	tail_mat.set_shader_parameter("flash", amount)

func set_ember(color: Color) -> void:
	var v := Vector3(color.r, color.g, color.b)
	body_mat.set_shader_parameter("ember", v)
	tail_mat.set_shader_parameter("ember", v)

func animate(delta: float, speed: float, mood: float) -> void:
	phase += delta * (2.2 + speed * 0.045 + mood * 5.0)
	var step := sin(phase)
	lift = absf(step) * (1.5 + mood * 3.0 + minf(speed, 200.0) * 0.022)
	body.position.y = -height * 0.5 - lift
	body.rotation = step * (0.025 + mood * 0.04 + minf(speed, 200.0) * 0.0003)
	var sy := 1.0 + step * 0.04 * (0.4 + mood)
	body.scale = Vector2(base_scale.x, base_scale.y * sy)
	tail_pivot.position.y = pivot_home.y - lift
	tail_pivot.rotation = sin(phase * (0.65 + mood)) * (0.16 + mood * 0.4) - mood * 0.25
