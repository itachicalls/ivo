extends MeshInstance2D

## A single continuous painting. Reuse the grid for every copy of a species;
## only the four control points change in play. All lengths are stage pixels.
enum Cut { WICK, INK, HOUND, BEETLE, HERON, MANTIS, WINGS, COAT, CHOIR, PEAR }

static var _grids := {}
var mat := ShaderMaterial.new()
var stride := 0.0
var turn := 0.0
var _last_side := 0.0
var _stroke := 0.0
var _tips := 0.0

func _init(path: String, height: float, cut: Cut, pivot := Vector2(0.5, 1.0)) -> void:
	mat.shader = preload("res://shaders/enemy_plate.gdshader")
	mat.set_shader_parameter("cut", cut)
	bend(Vector2.ZERO, Vector2.ZERO)
	material = mat
	if not ResourceLoader.exists(path):
		return
	texture = load(path)
	var size := Vector2(texture.get_size()) * (height / texture.get_height())
	var key := [path, height, pivot]
	if not _grids.has(key):
		_grids[key] = _grid(size, pivot)
	mesh = _grids[key]
	stride = height * 0.03

static func _grid(size: Vector2, pivot: Vector2) -> ArrayMesh:
	const COLS := 24
	const ROWS := 20
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	indices.resize(COLS * ROWS * 6)
	for y in ROWS + 1:
		for x in COLS + 1:
			var at := Vector2(x / float(COLS), y / float(ROWS))
			points.append((at - pivot) * size)
			uv.append(at)
			if x > 0 and y > 0:
				var i := points.size() - 1
				var k := ((y - 1) * COLS + x - 1) * 6
				indices[k] = i - COLS - 2
				indices[k + 1] = i - COLS - 1
				indices[k + 2] = i
				indices[k + 3] = i
				indices[k + 4] = i - 1
				indices[k + 5] = i - COLS - 2
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = indices
	var grid := ArrayMesh.new()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return grid

func bend(a: Vector2, b: Vector2, c := Vector2.ZERO, d := Vector2.ZERO) -> void:
	mat.set_shader_parameter("upper", Vector4(a.x, a.y, b.x, b.y))
	mat.set_shader_parameter("lower", Vector4(c.x, c.y, d.x, d.y))

func beat(delta: float, target: float, bank: float, root: float, tail: Vector2, response: float) -> void:
	_stroke = lerpf(_stroke, target, 1.0 - exp(-response * delta))
	_tips = lerpf(_tips, _stroke, 1.0 - exp(-response * 0.65 * delta))
	bend(Vector2(_stroke, bank), Vector2(root, (_tips - _stroke) * 0.52), tail)

## Compress through the change of side, never reverse the attack cue.
func facing(side: float, delta: float, pinch := 0.23) -> float:
	if side == 0.0:
		side = _last_side if _last_side else 1.0
	if _last_side != 0.0 and _last_side != side:
		turn = 1.0
	else:
		turn = maxf(0.0, turn - delta * 5.5)
	_last_side = side
	return side * (1.0 - pinch * turn * turn)

## Integrate distance, not time * changing speed. Returns alternating planted
## and airborne paw offsets; the return stroke lifts clear of the ground.
func step(delta: float, speed: float, length: float) -> Vector2:
	stride = fmod(stride + delta * speed * PI / length, TAU)
	return Vector2(sin(stride), cos(stride)) * smoothstep(0.0, 36.0, speed)

static func nip(host: Node) -> float:
	if not host.get("calmed"):
		return 0.0
	return smoothstep(0.72, 0.95, float(host.get_meta("kindled_swing", 0.0)))

## Only the painting survives the shatter, never the host or its hit areas.
## Keep its world pose even when it was nested in a mirrored rig.
func shed(host: Node2D, drift: Vector2, spin: float, collapse: Vector2, duration: float) -> void:
	if not mesh or host.is_queued_for_deletion():
		return
	var after := MeshInstance2D.new()
	after.mesh = mesh
	after.texture = texture
	var ink := mat.duplicate() as ShaderMaterial
	ink.set_shader_parameter("flash", 0.0)
	after.material = ink
	after.modulate = modulate
	after.z_index = host.z_index + z_index
	if get_parent() != host:
		after.z_index += get_parent().z_index
	host.get_parent().add_child(after)
	after.global_transform = global_transform
	var tw := after.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	tw.tween_property(after, "position", after.position + drift, duration).set_ease(Tween.EASE_OUT)
	tw.tween_property(after, "rotation", after.rotation + spin, duration)
	tw.tween_property(after, "scale", after.scale * collapse, duration)
	tw.tween_property(after, "modulate:a", 0.0, duration).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_callback(after.queue_free)
