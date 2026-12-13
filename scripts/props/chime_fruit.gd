class_name ChimeFruit
extends Node2D

# A glass fruit on a long stem. Strike it and it rings, sheds lamp-oil light,
# and throws Ivo back up into the air if he struck it from above.

var stem := 260.0
var angle := 0.0
var ang_vel := 0.0
var ripe := 1.0
var t := 0.0
var pivot: Node2D
const Flex := preload("res://scripts/props/flex.gd")
var flex := Flex.new()
var vine: MeshInstance2D
var fruit: Sprite2D
var light: PointLight2D
var glass: ShaderMaterial

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("chime")
	z_index = 6
	t = position.x * 0.01
	pivot = Node2D.new()
	add_child(pivot)
	if ResourceLoader.exists(Art.VINE):
		# The painting trails off into single pixels below its last knot.
		# End that knot inside the glass without moving the hittable fruit.
		var tex: Texture2D = load(Art.VINE)
		var width := tex.get_width() * stem * 0.76 / tex.get_height()
		vine = Flex.stem(tex, Vector2(width, stem + 11.0), Vector2(0, 0.765))
		vine.modulate = Color(1.12, 1.08, 1.15)
		pivot.add_child(vine)
	fruit = Sprite2D.new()
	if ResourceLoader.exists(Art.FRUIT):
		fruit.texture = load(Art.FRUIT)
		var sc := 74.0 / fruit.texture.get_height()
		fruit.scale = Vector2(sc, sc)
		glass = ShaderMaterial.new()
		glass.shader = load("res://shaders/glass.gdshader")
		fruit.material = glass
	fruit.position = Vector2(0, stem + 22.0)
	pivot.add_child(fruit)
	light = PointLight2D.new()
	light.color = Color("ffb86a")
	light.energy = 0.55
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 0.75
	light.position = fruit.position
	pivot.add_child(light)

func hit_center() -> Vector2:
	return fruit.global_position

func pogo() -> bool:
	return true

func receive_hit(from: Vector2, _power: int = 1) -> void:
	var push := signf(global_position.x - from.x)
	if push == 0.0:
		push = 1.0
	ang_vel += -push * 4.2
	AudioBed.play("fruit")
	Art.sparks(self, fruit.global_position, 9 if ripe >= 1.0 else 3, Color(1.8, 1.25, 0.6), 220.0, 0.6)
	if ripe >= 1.0:
		ripe = 0.0
		Game.soot = minf(1.0, Game.soot + 0.4)
		Game.note_soot()

func _process(delta: float) -> void:
	t += delta
	ripe = minf(1.0, ripe + delta / 5.0)
	ang_vel += (-angle * 22.0 - ang_vel * 1.6) * delta
	angle = clampf(angle + ang_vel * delta, -1.1, 1.1)
	pivot.rotation = angle + sin(t * 1.1) * 0.035
	flex.step(delta, pivot.rotation, ang_vel)
	if vine:
		vine.material.set_shader_parameter("bend", flex.curve())
	fruit.rotation = flex.tilt
	var full := ripe >= 1.0
	var beat := (sin(t * 3.0) * 0.5 + 0.5) if full else 0.0
	if glass:
		glass.set_shader_parameter("pulse", beat * 0.8)
		glass.set_shader_parameter("soot", 0.0 if full else 0.55 * (1.0 - ripe))
	light.energy = lerpf(0.12, 0.55 + beat * 0.2, ripe)
