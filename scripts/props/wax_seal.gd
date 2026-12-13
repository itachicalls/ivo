class_name WaxSeal
extends Node2D

## A seal on a ribbon, holding the record shut. A blow cracks it. Light, held, lets it run.
## The node sits at the middle of the wax; the ribbon climbs from there.

signal opened(by_light: bool)

const TALL := 300.0
## How far down the painting the middle of the wax sits.
const WAX := 0.7
const Flex := preload("res://scripts/props/flex.gd")

var hp := 2
var melt := 0.0
var held := 0.0
var gone := false
var swing := 0.0
var swing_vel := 0.0
var t := 0.0
var pivot: Node2D
var sprite: MeshInstance2D
var flex := Flex.new()
var glow: PointLight2D

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("foe")
	z_index = 5
	t = position.x * 0.013
	pivot = Node2D.new()
	pivot.position = Vector2(0, -TALL * WAX)
	add_child(pivot)
	if ResourceLoader.exists(Art.WAX_SEAL):
		var tex: Texture2D = load(Art.WAX_SEAL)
		sprite = Flex.stem(tex, tex.get_size() * (TALL / tex.get_height()), Vector2(0, 1))
		sprite.material.set_shader_parameter("ribbon_end", 0.44)
	else:
		sprite = MeshInstance2D.new()
	pivot.add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("ff8a8a")
	glow.energy = 0.45
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.5
	add_child(glow)

func hit_center() -> Vector2:
	return global_position

func receive_hit(from: Vector2, power: int = 1) -> void:
	if gone or power <= 0:
		return
	hp -= power
	swing_vel += signf(global_position.x - from.x) * 5.0
	AudioBed.play_at("clang", global_position, -4.0, 1.3)
	if hp <= 0:
		_open(false)

func receive_beam(delta: float) -> void:
	if gone:
		return
	held = 0.25
	melt = minf(1.0, melt + delta * 0.8)
	if melt >= 1.0:
		_open(true)

func _open(by_light: bool) -> void:
	if gone:
		return
	gone = true
	remove_from_group("hittable")
	remove_from_group("beamed")
	remove_from_group("foe")
	if by_light:
		AudioBed.play_at("calm", global_position)
		Fx.ring(get_parent(), global_position, 220.0, Color(1.4, 0.8, 0.6, 0.8), 0.6)
		Art.sparks(get_parent(), global_position, 14, Color(1.5, 0.5, 0.45), 120.0, 0.9)
	else:
		AudioBed.play_at("shatter", global_position)
		Fx.shards(get_parent(), global_position, 10, Color(1.2, 0.45, 0.5))
	opened.emit(by_light)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.7)
	tw.tween_property(pivot, "position:y", pivot.position.y + (80.0 if by_light else 30.0), 0.7)
	tw.tween_property(glow, "energy", 0.0, 0.5)
	tw.chain().tween_callback(queue_free)

func _process(delta: float) -> void:
	t += delta
	held = maxf(0.0, held - delta)
	if not gone and held <= 0.0:
		melt = maxf(0.0, melt - delta * 0.3)
	swing_vel += (-swing * 26.0 - swing_vel * 2.2) * delta
	swing += swing_vel * delta
	pivot.rotation = sin(t * 1.1) * 0.035 + swing * 0.12
	if sprite.material:
		flex.step(delta, pivot.rotation, swing_vel * 0.12, 1.7)
		sprite.material.set_shader_parameter("bend", flex.curve())
	if gone:
		return
	# The wax softens and brightens under the light before it runs.
	sprite.modulate = Color(1.0 + melt * 0.9, 1.0 + melt * 0.35, 1.0 + melt * 0.2)
	sprite.scale.y = 1.0 + melt * 0.06
	sprite.position.y = TALL * 0.5 * sprite.scale.y
	glow.energy = 0.4 + melt * 0.9 + sin(t * 2.6) * 0.06
