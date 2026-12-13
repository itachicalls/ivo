class_name DrownedBell
extends Node2D

# One of the Aviary's hour-bells, come loose when the weir opened and never
# quite sunk. It drifts over the water trailing its ribbons like a jellyfish.
# It cannot be broken and means no harm. Struck from above it rings, and the
# ring throws the keeper back up into the air.

const TALL := 250.0

var origin := Vector2.ZERO
var travel := Vector2.ZERO
var period := 6.0
var t := 0.0
var dip := 0.0
var dip_vel := 0.0
var swing := 0.0
var ring_t := 0.0
var sprite: Sprite2D
var mat: ShaderMaterial
var light: PointLight2D

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("bell")
	origin = position
	t = position.x * 0.007
	z_index = 7
	sprite = Sprite2D.new()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/sway.gdshader")
	mat.set_shader_parameter("from", 0.4)
	mat.set_shader_parameter("strength", 0.045)
	if ResourceLoader.exists(Art.BELL_JELLY):
		sprite.texture = load(Art.BELL_JELLY)
		var s := TALL / sprite.texture.get_height()
		sprite.scale = Vector2(s, s)
		sprite.centered = false
		# The node sits in the middle of the bell's dome; the ribbons trail below it.
		sprite.offset = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() * 0.24)
	sprite.material = mat
	add_child(sprite)
	light = PointLight2D.new()
	light.color = Color("7fe9d6")
	light.energy = 0.5
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 0.9
	add_child(light)

func hit_center() -> Vector2:
	return global_position

func pogo() -> bool:
	return true

func receive_hit(from: Vector2, _power: int = 1) -> void:
	dip_vel += 420.0
	swing = 1.0 if from.x < global_position.x else -1.0
	ring_t = 1.0
	AudioBed.play_at("bell_ring", global_position)
	Fx.ring(get_parent(), global_position, 330.0, Color(0.8, 1.6, 1.5, 0.9), 0.6)
	Art.sparks(get_parent(), global_position, 8, Color(0.9, 1.7, 1.5), 180.0, 0.6)

func _process(delta: float) -> void:
	t += delta
	var u := sin(t * TAU / period)
	dip_vel += (-dip * 60.0 - dip_vel * 5.0) * delta
	dip += dip_vel * delta
	position = origin + travel * (0.5 + 0.5 * u) + Vector2(0, sin(t * 1.7) * 9.0 + dip)
	swing = lerpf(swing, 0.0, 1.0 - exp(-2.5 * delta))
	ring_t = maxf(0.0, ring_t - delta * 1.6)
	# Let the skirt trail the current; a strike dents the dome before the
	# ribbons follow. Phase-lock that dent to the hit, not the room clock.
	var current := clampf(travel.x * cos(t * TAU / period) / (period * 80), -1, 1)
	var chime := (1.0 - ring_t) * 14.0
	var pulse := 0.09 * cos(chime) * ring_t + 0.015 * sin(t * 2.3)
	if sprite.texture:
		sprite.scale = Vector2(1 + pulse, 1 - pulse) * (TALL / sprite.texture.get_height())
	sprite.rotation = sin(t * 0.9) * 0.05 + swing * 0.14 * sin(chime) + current * 0.045
	mat.set_shader_parameter("swing", swing + current * 0.6)
	mat.set_shader_parameter("ember", Vector3(0.2, 0.5, 0.45) * ring_t)
	light.energy = 0.45 + ring_t * 0.9 + sin(t * 2.3) * 0.06
