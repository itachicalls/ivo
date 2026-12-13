extends RefCounted
## Visual motion in the rotating frame of a suspension. The two ends of
## the line are prescribed by gameplay, never integrated here.

var bow := 0.0 # fraction of the span, positive to local right
var tilt := 0.0 # radians relative to the line
var _bend_speed := 0.0
var _tilt_speed := 0.0

func step(delta: float, rotation: float, rate: float, slack := 1.0) -> void:
	# Gravity pulls across a sloping line; drag opposes the moving grip.
	# The pendant continues turning after the more taut stem has settled.
	rate = clampf(rate, -4.5, 4.5)
	var sag := clampf(sin(rotation) * 0.048 + rate * 0.023, -0.075, 0.075)
	var pendulum := -rotation * 0.58 - rate * 0.085
	# Bounded semi-implicit steps, including when a phone drops frames.
	var remaining := minf(delta, 0.2)
	while remaining > 0.0:
		var dt := minf(remaining, 1.0 / 90.0)
		_bend_speed += ((sag * slack - bow) * 185.0 - _bend_speed * 10.0) * dt
		bow += _bend_speed * dt
		_tilt_speed += ((pendulum * slack - tilt) * 68.0 - _tilt_speed * 6.8) * dt
		tilt += _tilt_speed * dt
		remaining -= dt

func curve() -> Vector2:
	# A smaller, asymmetric bend travels down the line as the bow reverses.
	return Vector2(bow, clampf(_bend_speed * 0.05, -0.033, 0.033))

func pose_chain(links: Array[Sprite2D], span: float) -> void:
	var bend := curve()
	var start := Vector2.ZERO
	for i in links.size():
		var u := float(i + 1) / links.size()
		var x := 4.0 * u * (1.0 - u) * (bend.x + bend.y * (2.0 * u - 1.0))
		var end := Vector2(x, u) * span
		var piece := links[i]
		piece.position = (start + end) * 0.5
		piece.rotation = (end - start).angle() - PI * 0.5
		piece.scale.y = start.distance_to(end) / piece.texture.get_height() * 1.012
		start = end

## Give vertex shaders interior samples without splitting the painting into
## overlapping sprites. The mesh stays static, including on a moving vine.
static func sheet(tex: Texture2D, columns: int, rows: int) -> MeshInstance2D:
	var grid := QuadMesh.new()
	grid.size = tex.get_size()
	grid.subdivide_width = columns - 1
	grid.subdivide_depth = rows - 1
	var art := MeshInstance2D.new()
	art.mesh = grid
	art.texture = tex
	return art

static func stem(tex: Texture2D, size: Vector2, crop: Vector2) -> MeshInstance2D:
	var art := sheet(tex, 4, 24)
	(art.mesh as QuadMesh).size = size
	art.position.y = size.y * 0.5
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/wind.gdshader")
	ink.set_shader_parameter("span", size)
	ink.set_shader_parameter("crop", crop)
	art.material = ink
	return art
