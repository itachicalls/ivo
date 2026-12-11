class_name MothFlock
extends Node2D

# The moths that live in the cloak. They keep to the lantern, trail when Ivo
# runs, scatter when he is struck, and carry him on the second leap.

const SIZE := 0.21

var keeper: Ivo
var spent := false
var tex: Texture2D
var sprites: Array[Sprite2D] = []
var pos: Array[Vector2] = []
var vel: Array[Vector2] = []
var seeds: Array[float] = []
var flap: Array[float] = []
var heading: Array[float] = []
var t := 0.0

func _ready() -> void:
	top_level = true
	z_index = 11
	if ResourceLoader.exists(Art.MOTH_SMALL):
		tex = load(Art.MOTH_SMALL)

func _want() -> int:
	if Handset.on:
		return 3 if Game.moth_burst else 2
	return 5 if Game.moth_burst else 2

func _resize(count: int) -> void:
	while sprites.size() < count:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		add_child(sprite)
		sprites.append(sprite)
		var at := keeper.lantern_point() if keeper else Vector2.ZERO
		pos.append(at + Vector2(randf_range(-30, 30), randf_range(-30, 30)))
		vel.append(Vector2.ZERO)
		seeds.append(randf())
		flap.append(randf() * TAU)
		heading.append(1.0)
	while sprites.size() > count:
		var last: Sprite2D = sprites.pop_back()
		last.queue_free()
		pos.pop_back()
		vel.pop_back()
		seeds.pop_back()
		flap.pop_back()
		heading.pop_back()

func gather(at: Vector2) -> void:
	for i in pos.size():
		pos[i] = at + Vector2(randf_range(-40, 40), randf_range(-40, 40))
		vel[i] = Vector2.ZERO

func scatter(power: float) -> void:
	for i in vel.size():
		vel[i] += Vector2.from_angle(randf() * TAU) * randf_range(260.0, 520.0) * power

func burst(from: Vector2) -> void:
	for i in vel.size():
		pos[i] = from + Vector2(randf_range(-26, 26), randf_range(-8, 10))
		vel[i] = Vector2(randf_range(-320, 320), randf_range(260, 520))

func _process(delta: float) -> void:
	if keeper == null or tex == null:
		return
	if sprites.size() != _want():
		_resize(_want())
	t += delta
	var anchor := keeper.lantern_point()
	var drag := Vector2(-keeper.velocity.x * 0.07, -keeper.velocity.y * 0.03)
	for i in sprites.size():
		var s := seeds[i]
		var wide := 30.0 + s * 34.0
		var tall := 20.0 + s * 22.0
		var orbit := Vector2(
			cos(t * (0.9 + s * 0.8) + s * 21.0) * wide,
			sin(t * (1.5 + s * 0.9) + s * 13.0) * tall - 26.0 - s * 20.0)
		if spent:
			orbit = orbit * 1.9 + Vector2(-keeper.facing * 46.0, -34.0)
		var goal := anchor + orbit + drag * (0.6 + s)
		var v := vel[i]
		v += (goal - pos[i]) * (30.0 + s * 14.0) * delta
		v *= exp(-3.4 * delta)
		v = v.limit_length(1100.0)
		pos[i] += v * delta
		vel[i] = v
		flap[i] += delta * (24.0 + v.length() * 0.05 + s * 6.0)
		if absf(v.x) > 14.0:
			heading[i] = signf(v.x)
		var open := 0.22 + 0.78 * absf(sin(flap[i]))
		var sprite := sprites[i]
		var size := SIZE * (0.8 + s * 0.45)
		sprite.position = pos[i]
		sprite.scale = Vector2(size * heading[i], size * open)
		sprite.rotation = clampf(v.y * 0.0016, -0.6, 0.6) * heading[i]
		var warm := Color(1.25, 1.12, 0.98, 1.0)
		var cold := Color(0.62, 0.72, 1.0, 0.72)
		sprite.modulate = sprite.modulate.lerp(cold if spent else warm, 1.0 - exp(-6.0 * delta))
