extends Node2D

## The Conservatory before the first line. Draw on the title canvas only:
## no player, world camera, gameplay light or story flags are needed here.
var hall: Sprite2D
var vapor: Sprite2D
var leaves: Sprite2D
var keeper: Sprite2D
var lamp: Sprite2D
var bloom: Sprite2D
var fire: Sprite2D
var moth: Sprite2D
var rim: Sprite2D
var dust: GPUParticles2D
var cloth := ShaderMaterial.new()
var dusk := ShaderMaterial.new()
var size := Vector2.ZERO
var elapsed := 0.0
var response := 0.0

func _paint(path: String, color := Color.WHITE, add := false) -> Sprite2D:
	var plate := Sprite2D.new()
	plate.texture = load(path)
	plate.modulate = color
	if add:
		plate.material = Art.unshaded(true)
	add_child(plate)
	return plate

func _ready() -> void:
	hall = _paint(Art.CONSERVATORY)
	dusk.shader = preload("res://shaders/title_dusk.gdshader")
	hall.material = dusk
	vapor = _paint(Art.MIST, Color(0.88, 0.64, 0.79, 0.21), true)
	rim = _paint(Art.COOKIE, Color(1.0, 0.68, 0.62, 0.57), true)
	keeper = _paint(Art.IVO_CLOAK, Color("dfcfed"))
	cloth.shader = preload("res://shaders/cloak.gdshader")
	cloth.set_shader_parameter("flutter", 0.44)
	keeper.material = cloth
	keeper.centered = false
	keeper.offset = Vector2(-381, -87)
	lamp = _paint(Art.LANTERN)
	lamp.centered = false
	lamp.offset.x = -lamp.texture.get_width() * 0.5
	bloom = _paint(Art.COOKIE, Color.WHITE, true)
	fire = _paint(Art.COOKIE, Color.WHITE, true)
	moth = _paint(Art.MOTH_SMALL, Color(1.3, 1.0, 0.93))
	dust = GPUParticles2D.new()
	dust.texture = load(Art.MOTE)
	dust.amount = 24 if Handset.on else 44
	dust.lifetime = 9.0
	dust.preprocess = 8.0
	dust.material = Art.unshaded(true)
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(455, 425, 0)
	drift.direction = Vector3(-0.25, -1.0, 0.0)
	drift.spread = 37.0
	drift.initial_velocity_min = 12.0
	drift.initial_velocity_max = 34.0
	drift.gravity = Vector3.ZERO
	drift.scale_min = 0.085
	drift.scale_max = 0.27
	drift.color = Color("ffe6ad")
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.72, 1.0])
	fade.gradient.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color(1, 1, 1, 0.46), Color.TRANSPARENT])
	drift.color_ramp = fade
	dust.process_material = drift
	dust.visibility_rect = Rect2(-840, -920, 1680, 1560)
	add_child(dust)
	leaves = _paint(Art.FG_LEAVES_A, Color(0.22, 0.14, 0.27, 0.96))
	leaves.flip_h = true
	_resize()
	get_viewport().size_changed.connect(_resize)

func _resize() -> void:
	size = get_viewport_rect().size
	dusk.set_shader_parameter("view_size", size)
	var tall := size.y
	dust.scale = Vector2.ONE * tall / 1080.0
	dust.position = size * Vector2(0.739, 0.61)
	leaves.scale = Vector2.ONE * tall * 0.0011
	vapor.scale = Vector2(size.x * 1.45, tall * 0.48) / vapor.texture.get_size()
	_process(0.0)

func _process(delta: float) -> void:
	elapsed += delta
	response = move_toward(response, 0.0, delta * 1.8)
	var t := elapsed
	var breath := sin(t * 1.63 + 0.24 * sin(t * 0.71))
	var tall := size.y
	var push := 0.5 - 0.5 * cos(0.22 * t)
	var drift := Vector2(sin(t * 0.29), cos(t * 0.34))
	var cover := maxf(size.x / hall.texture.get_width(), tall / hall.texture.get_height())
	hall.scale = Vector2.ONE * cover * (1.14 + push * 0.016)
	hall.position = size * 0.5 + drift * tall * 0.005
	vapor.position = size * Vector2(0.54 + drift.x * 0.09, 0.79 + drift.y * 0.025)
	leaves.position = Vector2(size.x - tall * 0.145, -tall * 0.05) - drift * tall * 0.022
	leaves.rotation = sin(t * 0.54) * 0.024
	# All attachment points below are in the source painting's pixels.
	var portrait := size.y > size.x
	var scale_art := minf(tall * 0.00119, size.x * 0.00087) * (1.0 + push * 0.027)
	keeper.position = size * Vector2(0.755, 0.105) - drift * tall * 0.008
	if portrait:
		keeper.position = size * Vector2(0.77, 0.025)
	keeper.position.y -= breath * 3.4 * scale_art
	keeper.scale = Vector2(-1, 1.0 + breath * 0.004) * scale_art
	cloth.set_shader_parameter("bow", 0.5 + 0.23 * sin(0.78 * t) + 0.12 * response)
	cloth.set_shader_parameter("sway", 0.12 * drift.x)
	rim.position = keeper.position + Vector2(-58, 166) * scale_art
	rim.scale = Vector2.ONE * 1.54 * scale_art
	lamp.position = keeper.position + Vector2(-100, 433 - 4.0 * breath) * scale_art
	lamp.rotation = 0.29 + 0.053 * sin(1.7 * t - 0.8) + response * 0.038
	lamp.scale = Vector2.ONE * (278.0 * scale_art / lamp.texture.get_height())
	var wick := lamp.position + Vector2(0, 203 * scale_art).rotated(lamp.rotation)
	var pulse := 0.94 + 0.04 * sin(t * 4.7) + 0.028 * sin(t * 10.9) + 0.19 * response
	bloom.position = wick
	bloom.scale = Vector2.ONE * scale_art * 1.68
	bloom.modulate = Color(1.0, 0.62, 0.31, 0.49 * pulse)
	fire.position = wick
	fire.scale = Vector2.ONE * 0.32 * scale_art * pulse
	fire.modulate = Color(1.33, 0.9, 0.45, 0.72 * pulse)
	moth.position = wick + Vector2(-126 + 25 * sin(t * 0.93), -130 + 21 * sin(t * 1.52) + 6 * sin(t * 4.3)) * scale_art
	moth.rotation = -0.28 + 0.17 * sin(t * 1.4)
	moth.scale = Vector2(0.54, 0.42 + 0.16 * sin(16 * t + sin(3.1 * t))) * scale_art
