class_name SomnaRoom
extends Node2D

const TILE_W := 1280.0
const TILE_H := 720.0
const CAP_INSET := 430.0
const Atmosphere := preload("res://scripts/rooms/atmosphere.gd")
const Flex := preload("res://scripts/props/flex.gd")

var room_id := ""
var room_size := Vector2(3200, 1280)
var ground_y := 1000.0
var spawns := {"default": Vector2(400, 1000)}
var tour: Array[Vector2] = []
## How wide the camera frames this room (below 1 is wider), and how far above the keeper it looks.
var view_zoom := 1.0
var view_lift := 0.0
## The highest the frame may look. A room with a painted ceiling sets it to the top of the painting.
var view_top := -600.0
var rng := RandomNumberGenerator.new()
var tree_count := 0
## The leaps a room asks for, in order, so the self-check can make each one with a single jump.
## Each entry is a place to stand: {"at", "half", "body", "offset", "hop"}.
var route: Array[Dictionary] = []

func _ready() -> void:
	add_to_group("room")
	rng.seed = 7
	compose()
	var air := Atmosphere.new()
	add_child(air)
	air.dress(room_id, ground_y)
	_kill_plane()
	_side_walls()

func compose() -> void:
	pass

# ---------------------------------------------------------------- paintings

func painted(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		push_error("Missing painting: " + path)
		return null
	var diffuse := load(path) as Texture2D
	var normal_path := path.get_basename() + "_n.png"
	if ResourceLoader.exists(normal_path):
		var canvas := CanvasTexture.new()
		canvas.diffuse_texture = diffuse
		canvas.normal_texture = load(normal_path)
		return canvas
	return diffuse

func _base(tex: Texture2D) -> Texture2D:
	if tex is CanvasTexture:
		return (tex as CanvasTexture).diffuse_texture
	return tex

func _kind(kind: String) -> Dictionary:
	match kind:
		"cliff":
			return {"tile": Art.GROUND_CLIFF, "edge": Art.EDGE_CLIFF, "walk": 254.0, "lip": 0.4609, "tufts": false}
		"stone":
			return {"tile": Art.GROUND_STONE, "edge": "", "walk": 184.0, "lip": 0.0, "tufts": false}
		"ink":
			return {"tile": Art.GROUND_INK, "edge": Art.EDGE_INK, "walk": 280.0, "lip": 0.485, "tufts": false}
		"aviary":
			return {"tile": Art.GROUND_AVIARY, "edge": Art.EDGE_AVIARY, "walk": 278.0, "lip": 0.4656, "tufts": false}
		"ribs":
			return {"tile": Art.GROUND_RIBS, "edge": Art.EDGE_RIBS, "walk": 275.0, "lip": 0.4789, "tufts": false}
		"salt":
			return {"tile": Art.GROUND_SALT, "edge": Art.EDGE_SALT, "walk": 265.0, "lip": 0.4742, "tufts": false}
		"nursery":
			return {"tile": Art.GROUND_NURSERY, "edge": Art.EDGE_NURSERY, "walk": 262.0, "lip": 0.4984, "tufts": false}
		"canopy":
			return {"tile": Art.GROUND_CANOPY, "edge": Art.EDGE_CANOPY, "walk": 289.0, "lip": 0.4672, "tufts": false}
	return {"tile": Art.GROUND_ORCHARD, "edge": Art.EDGE_ORCHARD, "walk": 258.0, "lip": 0.557, "tufts": true}

# ---------------------------------------------------------------- depth

func grade(color: Color) -> void:
	var mod := CanvasModulate.new()
	mod.color = color
	add_child(mod)

func sky(path: String, tint: Color = Color.WHITE) -> void:
	if not ResourceLoader.exists(path):
		return
	var layer := CanvasLayer.new()
	layer.layer = -20
	var rect := TextureRect.new()
	rect.texture = load(path)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate = tint
	layer.add_child(rect)
	add_child(layer)

func backdrop(path: String, scroll: float, horizon: float, z: int, height: float = 1300.0, tint: Color = Color.WHITE) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var sc := height / float(tex.get_height())
	var piece_w := floorf(tex.get_width() * sc)
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(scroll, 1.0)
	layer.repeat_size = Vector2(piece_w * 2.0, 0.0)
	layer.repeat_times = 3
	layer.z_index = z
	var distance_ink := ShaderMaterial.new()
	distance_ink.shader = preload("res://shaders/distance.gdshader")
	var drowned := room_id in ["weir", "nave", "loft", "choir"]
	var inside := room_id in ["ribs", "nursery", "ink", "salt", "canopy", "conservatory"]
	distance_ink.set_shader_parameter("dusk", Color("193546" if drowned else "301e46"))
	distance_ink.set_shader_parameter("veil", 0.32 if inside else 0.22)
	distance_ink.set_shader_parameter("pulse", 0.035 if inside else 0.12)
	distance_ink.set_shader_parameter("reflected", drowned and room_id != "nave")
	distance_ink.set_shader_parameter("top_edge", 0.0 if inside else 1.0)
	for i in 2:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.flip_h = i == 1
		sprite.scale = Vector2(piece_w / float(tex.get_width()), sc)
		sprite.position = Vector2(i * piece_w, ground_y + 26.0 - horizon * height)
		sprite.material = distance_ink
		sprite.modulate = tint
		layer.add_child(sprite)
	add_child(layer)

func haze(scroll: float, y: float, alpha: float, drift: float, z: int, tall: float = 520.0, tint: Color = Color(0.78, 0.74, 0.95)) -> void:
	if not ResourceLoader.exists(Art.MIST):
		return
	var tex: Texture2D = load(Art.MIST)
	var wide := 2600.0
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(scroll, 1.0)
	layer.repeat_size = Vector2(wide * 2.0, 0.0)
	layer.repeat_times = 3
	layer.autoscroll = Vector2(drift, 0.0)
	layer.z_index = z
	var air := ShaderMaterial.new()
	air.shader = Atmosphere.AIR
	for i in 2:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.flip_h = i == 1
		sprite.scale = Vector2(wide / tex.get_width(), tall / tex.get_height())
		sprite.position = Vector2(i * wide, y - tall * 0.5)
		sprite.material = air
		sprite.modulate = Color(tint.r, tint.g, tint.b, alpha)
		layer.add_child(sprite)
	add_child(layer)

func pit_mist(x0: float, x1: float) -> void:
	if not ResourceLoader.exists(Art.MIST_POOL):
		return
	var tex: Texture2D = load(Art.MIST_POOL)
	for i in 3:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		var wide := (x1 - x0) + 520.0 - i * 120.0
		var tall := 520.0 - i * 90.0
		sprite.scale = Vector2(wide / tex.get_width(), tall / tex.get_height())
		sprite.position = Vector2((x0 + x1) * 0.5 + (i - 1) * 70.0, ground_y + 330.0 + i * 26.0)
		sprite.flip_h = i == 1
		sprite.z_index = 16 if i == 2 else 6
		sprite.material = Art.unshaded()
		sprite.modulate = Color(0.46, 0.4, 0.66, 0.95) if i < 2 else Color(0.62, 0.56, 0.84, 0.55)
		add_child(sprite)
		var tw := create_tween().set_loops()
		tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var swing := 70.0 * (1.0 if i != 1 else -1.0)
		tw.tween_property(sprite, "position:x", sprite.position.x + swing, 7.0 + i * 2.5)
		tw.tween_property(sprite, "position:x", sprite.position.x - swing, 7.0 + i * 2.5)

func tree(x: float, height: float = 720.0, flip: bool = false, glow: float = 0.55, y: float = -1.0, kind: int = -1) -> ShaderMaterial:
	if kind < 0:
		kind = tree_count % 3
	tree_count += 1
	var path: String = [Art.TREE, Art.TREE_B, Art.TREE_C][kind % 3]
	if not ResourceLoader.exists(path):
		path = Art.TREE
	if not ResourceLoader.exists(path):
		return null
	if y < 0.0:
		y = ground_y
	var tex: Texture2D = load(path)
	if kind % 3 == 2:
		height *= 0.82
	var sc := height / tex.get_height()
	var sprite := Flex.sheet(tex, 16, 14)
	sprite.scale = Vector2(-sc if flip else sc, sc)
	sprite.position = Vector2(x, y + 30.0 - height * 0.5)
	sprite.z_index = -3
	sprite.modulate = Color(1.2, 1.12, 1.34)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tree.gdshader")
	mat.set_shader_parameter("glow", glow)
	sprite.material = mat
	add_child(sprite)
	return mat

# Only the fruit in the chosen bough answers; the trunk and mist stay still.
func answer_cinder(bough: ShaderMaterial) -> void:
	if bough and Game.flags.get("cinder_following", false):
		bough.set_shader_parameter("glow", 0.55 + (LightSeed.heartbeat() - 0.8) * 2.5)

func foreground(canopy: float = -1.0) -> void:
	if canopy < 0.0:
		canopy = ground_y - 810.0
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(1.28, 1.0)
	layer.repeat_size = Vector2(3400.0, 0.0)
	layer.repeat_times = 3
	layer.z_index = 40
	var floor_line := room_size.y + 30.0
	_fg(layer, Art.FG_GRASS_A, Vector2(260, floor_line), 250.0, true)
	_fg(layer, Art.FG_GRASS_B, Vector2(1960, floor_line), 220.0, true)
	_fg(layer, Art.FG_LEAVES_A, Vector2(1080, canopy), 330.0, false)
	_fg(layer, Art.FG_LEAVES_B, Vector2(2760, canopy), 300.0, false)
	add_child(layer)

func _fg(layer: Node, path: String, at: Vector2, height: float, from_bottom: bool) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var sc := height / tex.get_height()
	var sprite := Flex.sheet(tex, 14, 8)
	sprite.scale = Vector2(sc, sc)
	sprite.position = Vector2(at.x, at.y - height * 0.5 if from_bottom else at.y + height * 0.5)
	var iron := path == Art.FG_CHAIN_A or path == Art.FG_CHAIN_B
	var shade := Color("100d21", 0.94) if iron else Color("180e26", 0.93)
	sprite.material = Atmosphere.cutout(shade, 0.024, false, at.x, not from_bottom, 0.006 if iron else 0.024)
	sprite.material.set_shader_parameter("foliage", true)
	layer.add_child(sprite)

func fireflies(tint: Color = Color(1.7, 1.35, 0.7, 0.9), density: float = 1.0, middle: float = -1.0, reach: float = 430.0) -> void:
	if not ResourceLoader.exists(Art.MOTE):
		return
	if middle < 0.0:
		middle = ground_y - 360.0
	var flies := CPUParticles2D.new()
	flies.texture = load(Art.MOTE)
	var motes := ShaderMaterial.new()
	motes.shader = Atmosphere.FLECK
	motes.set_shader_parameter("current", 1.4 if room_id in ["bridge", "canopy", "glade"] else 0.65)
	flies.material = motes
	var budget := 100.0 if Handset.on else 200.0
	flies.amount = int(clampf(room_size.x / 52.0 * density * maxf(1.0, reach / 430.0), 24.0, budget))
	flies.lifetime = 7.0
	flies.preprocess = 7.0
	flies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flies.emission_rect_extents = Vector2(room_size.x * 0.5, reach)
	flies.position = Vector2(room_size.x * 0.5, middle)
	flies.direction = Vector2(1, 0)
	flies.spread = 180.0
	flies.gravity = Vector2(0, -3)
	flies.initial_velocity_min = 5.0
	flies.initial_velocity_max = 22.0
	match room_id:
		"bridge", "canopy":
			flies.spread = 32.0
			flies.initial_velocity_max = 58.0
		"ink", "salt", "nursery", "ribs", "conservatory":
			flies.gravity = Vector2(0, 1.5)
			flies.initial_velocity_max = 12.0
		"weir", "nave", "loft", "choir":
			flies.direction = Vector2.UP
			flies.spread = 55.0
	flies.scale_amount_min = 0.1
	flies.scale_amount_max = 0.3
	var fade := Gradient.new()
	fade.set_color(0, Color(tint.r, tint.g, tint.b, 0.0))
	fade.set_color(1, Color(tint.r, tint.g, tint.b, 0.0))
	fade.add_point(0.3, tint)
	fade.add_point(0.7, tint)
	flies.color_ramp = fade
	flies.z_index = 13
	add_child(flies)

# ---------------------------------------------------------------- terrain

func ground(x0: float, x1: float, kind: String = "orchard", y: float = -1.0, z: int = 4, depth: float = 640.0) -> void:
	if y < 0.0:
		y = ground_y
	var info := _kind(kind)
	var has_edge: bool = str(info["edge"]) != ""
	var cap_l := x0 > 100.0 and has_edge
	var cap_r := x1 < room_size.x - 150.0 and has_edge
	var ax := x0 if cap_l else x0 - 900.0
	var bx := x1 if cap_r else x1 + 900.0
	_solid(ax, bx, y, depth)
	var tile := painted(str(info["tile"]))
	if tile == null:
		return
	var walk: float = info["walk"]
	var top := y - walk
	var holder := Node2D.new()
	holder.z_index = z
	add_child(holder)
	var narrow := cap_l and cap_r and (x1 - x0) < CAP_INSET * 2.0 + 42.0
	var mid := (x0 + x1) * 0.5
	if not narrow:
		var ta := ax + (CAP_INSET if cap_l else 0.0)
		var tb := bx - (CAP_INSET if cap_r else 0.0)
		var i := int(floor(ta / TILE_W))
		while i * TILE_W < tb:
			_slice(holder, tile, i * TILE_W, posmod(i, 2) == 1, ta, tb, top)
			i += 1
	if has_edge:
		var edge := painted(str(info["edge"]))
		var lip: float = float(info["lip"]) * TILE_W
		var binding: ShaderMaterial
		# On the island the two painted covers overlap each other, not brick.
		if kind == "ink" and cap_l != cap_r:
			binding = ShaderMaterial.new()
			binding.shader = preload("res://shaders/ink_binding.gdshader")
		if cap_l:
			var left := x0 - 8.0 - TILE_W + lip
			_slice(holder, edge, left, true, left, mid if narrow else left + TILE_W, top, binding)
		if cap_r:
			var right := x1 + 8.0 - lip
			_slice(holder, edge, right, false, mid if narrow else right, right + TILE_W, top, binding)
	if bool(info["tufts"]):
		_tufts(x0 + 40.0 if cap_l else maxf(x0, 0.0), x1 - 40.0 if cap_r else minf(x1, room_size.x), y)

func _slice(holder: Node2D, tex: Texture2D, tex_left: float, flip: bool, a: float, b: float, top: float, binding: ShaderMaterial = null) -> void:
	a = maxf(a, tex_left)
	b = minf(b, tex_left + TILE_W)
	if b - a < 1.0:
		return
	var u0 := a - tex_left
	var u1 := b - tex_left
	if flip:
		var keep := u0
		u0 = TILE_W - u1
		u1 = TILE_W - keep
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(u0, 0.0, u1 - u0, TILE_H)
	sprite.flip_h = flip
	sprite.material = binding
	sprite.position = Vector2(a, top)
	holder.add_child(sprite)

func _tufts(x0: float, x1: float, y: float) -> void:
	var shader: Shader = load("res://shaders/grass.gdshader")
	var x := x0 + rng.randf_range(20.0, 160.0)
	while x < x1 - 60.0:
		var path := Art.TUFT % rng.randi_range(0, 5)
		if ResourceLoader.exists(path):
			var sprite := Flex.sheet(load(path), 10, 4)
			var sc := rng.randf_range(0.62, 0.95)
			sprite.scale = Vector2(sc * (-1.0 if rng.randf() < 0.5 else 1.0), sc)
			sprite.position = Vector2(x, y + 20.0 - 38.0 * sc)
			sprite.z_index = 12
			var mat := ShaderMaterial.new()
			mat.shader = shader
			mat.set_shader_parameter("strength", rng.randf_range(0.012, 0.03))
			sprite.material = mat
			add_child(sprite)
		x += rng.randf_range(170.0, 430.0)

func _solid(x0: float, x1: float, y: float, depth: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(8.0, x1 - x0), depth)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2((x0 + x1) * 0.5, y + depth * 0.5)
	body.add_child(col)
	add_child(body)

func ledge(art: String, center_x: float, surface_y: float, width: float, oneway: bool = true, top_frac: float = 0.16) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	_ledge_parts(body, art, width, oneway, top_frac)
	body.position = Vector2(center_x, surface_y)
	add_child(body)
	return body

func drift_ledge(art: String, center_x: float, surface_y: float, width: float, travel: Vector2, period: float, top_frac: float = 0.16) -> DriftLedge:
	var body := DriftLedge.new()
	body.collision_layer = 1
	body.collision_mask = 0
	_ledge_parts(body, art, width, true, top_frac)
	body.origin = Vector2(center_x, surface_y)
	body.travel = travel
	body.period = period
	body.position = body.origin
	add_child(body)
	return body

func _ledge_parts(body: Node2D, art: String, width: float, oneway: bool, top_frac: float) -> void:
	var tex := painted(art)
	if tex != null:
		var base := _base(tex)
		var sc := width / base.get_width()
		var h := base.get_height() * sc
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.scale = Vector2(sc, sc)
		sprite.position = Vector2(0, h * 0.5 - h * top_frac)
		sprite.z_index = 5
		body.add_child(sprite)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width * 0.84, 22)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 11)
	col.one_way_collision = oneway
	body.add_child(col)

func prop(path: String, at: Vector2, height: float, z: int = 4) -> Sprite2D:
	var sprite := Sprite2D.new()
	var tex := painted(path)
	if tex == null:
		return sprite
	sprite.texture = tex
	var sc := height / _base(tex).get_height()
	sprite.scale = Vector2(sc, sc)
	sprite.position = at
	sprite.z_index = z
	add_child(sprite)
	return sprite

func lamp(at: Vector2, color: Color, energy: float, radius: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.position = at
	light.color = color
	light.energy = energy
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = radius * 2.0 / 512.0
	add_child(light)
	return light

# ---------------------------------------------------------------- living things

func wickling(x: float, y: float = -1.0, roam: float = 220.0) -> Wickling:
	var wick := Wickling.new()
	wick.position = Vector2(x, ground_y if y < 0.0 else y)
	wick.span = roam
	add_child(wick)
	return wick

func chime(x: float, y: float, stem: float = 260.0) -> ChimeFruit:
	var fruit := ChimeFruit.new()
	fruit.position = Vector2(x, y - stem)
	fruit.stem = stem
	add_child(fruit)
	return fruit

func bramble(x: float, y: float = -1.0, count: int = 3) -> Bramble:
	var thorn := Bramble.new()
	thorn.position = Vector2(x, ground_y if y < 0.0 else y)
	thorn.count = count
	add_child(thorn)
	return thorn

func glints(points: Array) -> void:
	var index := 0
	for point: Vector2 in points:
		var key := "g_%s_%d_%d" % [room_id, int(point.x), int(point.y)]
		index += 1
		if Game.flags.get(key, false):
			continue
		var glint := Glint.new()
		glint.key = key
		glint.position = point
		add_child(glint)

func checkpoint(x: float, dark: bool = false, y: float = -1.0) -> CheckpointFruit:
	var fruit := CheckpointFruit.new()
	fruit.dark = dark
	fruit.position = Vector2(x, ground_y if y < 0.0 else y)
	add_child(fruit)
	return fruit

func exit_to(rect: Rect2, room: String, entrance: String) -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = rect.position + rect.size * 0.5
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			Game.ask_travel(room, entrance)
	)
	add_child(area)

func memory_span(oil: String, sketch: String, x0: float, x1: float, y: float, driven: bool) -> MemorySurface:
	var mem := MemorySurface.new()
	mem.driven = driven
	mem.forced = 0.0
	add_child(mem)
	mem.build(oil, sketch, x0, x1, y)
	return mem

func _kill_plane() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(room_size.x + 800, 90)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(room_size.x * 0.5, room_size.y + 200)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			Game.revise()
	)
	add_child(area)

func _side_walls() -> void:
	_wall(-30, -800, room_size.y + 400)
	_wall(room_size.x + 10, -800, room_size.y + 400)

func _wall(x: float, y0: float, y1: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(48, y1 - y0)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(x, (y0 + y1) * 0.5)
	body.add_child(col)
	add_child(body)

# ---------------------------------------------------------------- the drowned aviary

## Water lying in a gap. It is a painting of the deep with a moving surface; a keeper who
## falls into it is taken, and the page revises.
func water(x0: float, x1: float, surface: float = -1.0) -> void:
	if surface < 0.0:
		surface = water_line()
	if not ResourceLoader.exists(Art.WATER):
		return
	var tex: Texture2D = load(Art.WATER)
	var deep := room_size.y + 160.0 - surface
	var wide := x1 - x0
	var shader: Shader = load("res://shaders/water.gdshader")
	for front in 2:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.position = Vector2(x0, surface)
		sprite.scale = Vector2(wide / tex.get_width(), deep / tex.get_height())
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("tiles", maxf(1.0, round(wide / (deep * 1.6))))
		mat.set_shader_parameter("glow", 1.0 if front == 0 else 1.25)
		sprite.material = mat
		# One layer behind everything that stands in it, and a thin one in front, so what sinks is seen through water.
		sprite.z_index = 3 if front == 0 else 16
		if front == 1:
			sprite.modulate = Color(1, 1, 1, 0.36)
		add_child(sprite)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(20.0, wide - 30.0), 300.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2((x0 + x1) * 0.5, surface + 96.0 + 150.0)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if not body.is_in_group("player") or Game.revising:
			return
		# The tour stands the keeper everywhere, and a fall must not turn the page.
		var keeper := body as Ivo
		if keeper and keeper.iframe > 10.0:
			return
		var at := Vector2((body as Node2D).global_position.x, surface)
		AudioBed.play_at("splash", at)
		Art.sparks(self, at, 16, Color(0.8, 1.5, 1.4, 0.8), 300.0, 0.7)
		Fx.ring(self, at + Vector2(0, 6), 260.0, Color(0.7, 1.4, 1.3, 0.7), 0.6)
		Game.call_deferred("revise")
	)
	add_child(area)
	lamp(Vector2((x0 + x1) * 0.5, surface + 40.0), Color("58e0c8"), 0.3, minf(900.0, wide * 0.7))

func water_line() -> float:
	return ground_y + 58.0

## A cage on a chain, swaying over water, with its reflection under it.
func cage(x: float, hang_from: float, sway: float = 0.1, period: float = 4.6, surface: float = -1.0, clear: float = 250.0) -> HangingCage:
	if surface < 0.0:
		surface = water_line()
	var one := HangingCage.new()
	one.position = Vector2(x, hang_from)
	one.surface = surface
	one.sway = sway
	one.period = period
	Atmosphere.suspension(self, one.position)
	# The cage's foot hangs `clear` above the water, so a keeper can stand under it.
	one.drop = maxf(60.0, surface - clear - one.tall - hang_from)
	add_child(one)
	return one

func pillar(x: float, tall: float = 980.0, flip: bool = false, z: int = -4, tint: Color = Color(0.62, 0.72, 0.8), y: float = -1.0) -> Sprite2D:
	var sprite := prop(Art.PILLAR, Vector2(x, (ground_y if y < 0.0 else y) + 40.0 - tall * 0.5), tall, z)
	sprite.flip_h = flip
	sprite.modulate = tint
	return sprite

## Chains hanging in front of the camera at the top, reeds at the bottom.
func aviary_foreground(canopy: float = -1.0) -> void:
	if canopy == -1.0:
		canopy = ground_y - 830.0
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(1.28, 1.0)
	layer.repeat_size = Vector2(3400.0, 0.0)
	layer.repeat_times = 3
	layer.z_index = 40
	var floor_line := room_size.y + 30.0
	_fg(layer, Art.FG_REED_A, Vector2(300, floor_line), 300.0, true)
	_fg(layer, Art.FG_REED_B, Vector2(2060, floor_line), 270.0, true)
	_fg(layer, Art.FG_CHAIN_A, Vector2(1160, canopy), 300.0, false)
	_fg(layer, Art.FG_CHAIN_B, Vector2(2820, canopy), 280.0, false)
	add_child(layer)

func beetle(x: float, y: float = -1.0, roam: float = 260.0) -> SnuffBeetle:
	var one := SnuffBeetle.new()
	one.position = Vector2(x, ground_y if y < 0.0 else y)
	one.span = roam
	add_child(one)
	return one

func husk(x: float, y: float) -> HuskMoth:
	var one := HuskMoth.new()
	one.position = Vector2(x, y)
	add_child(one)
	return one

func gull(x: float, y: float) -> MaskGull:
	var one := MaskGull.new()
	one.position = Vector2(x, y)
	add_child(one)
	return one

func heron(x: float, y: float = -1.0, roam: float = 240.0) -> WeirHeron:
	var one := WeirHeron.new()
	one.position = Vector2(x, ground_y if y < 0.0 else y)
	one.span = roam
	add_child(one)
	return one

func bell(x: float, y: float, travel: Vector2 = Vector2.ZERO, period: float = 6.0) -> DrownedBell:
	var one := DrownedBell.new()
	one.position = Vector2(x, y)
	one.travel = travel
	one.period = period
	add_child(one)
	return one

func ring(x: float, y: float, rope: float, arc: float = 0.8) -> PerchRing:
	var one := PerchRing.new()
	one.position = Vector2(x, y)
	if room_id != "canopy":
		Atmosphere.suspension(self, one.position)
	one.length = rope
	one.reach = arc
	add_child(one)
	return one

## A cage hung low enough to listen at: a candle, no bird, and something to say.
func candle_cage(x: float, lines: PackedStringArray, lift: float = 150.0, y: float = -1.0) -> Interactable:
	var floor_y := ground_y if y < 0.0 else y
	var tall := 340.0
	if ResourceLoader.exists(Art.CHAIN):
		var link: Texture2D = load(Art.CHAIN)
		var each := 96.0
		var top := floor_y - lift - tall
		var k := each / link.get_height()
		for i in 9:
			var piece := Sprite2D.new()
			piece.texture = link
			piece.centered = false
			piece.offset = Vector2(-link.get_width() * 0.5, -link.get_height())
			piece.scale = Vector2(k, k)
			piece.position = Vector2(x, top + 16.0 - i * each)
			piece.modulate = Color(0.72, 0.72, 0.8)
			piece.z_index = 5
			add_child(piece)
	var one := Interactable.new()
	one.position = Vector2(x, floor_y)
	add_child(one)
	one.setup(Art.CAGE, tall, lines, -lift)
	# The moth comes down to the cage's door, not to the top of its chain.
	one.tall = lift + tall * 0.62
	one.freeze()
	var candle := lamp(Vector2(x, floor_y - lift - tall * 0.35), Color("ffc27a"), 0.5, 300.0)
	if Game.flags.get("aviary_sung", false):
		# The open door keeps its candle only if the name survived the song.
		if Game.flags.get("aviary_true", false):
			candle.energy = 0.78
			candle.color = Color("ffda94")
		else:
			candle.energy = 0.0
			if one.art:
				one.art.self_modulate = Color(0.68, 0.82, 0.92)
	return one

## Something that can be listened to, with lines that may change.
func listenable(art: String, at: Vector2, tall: float, lines: Callable, sink: float = 6.0) -> Interactable:
	var one := Interactable.new()
	one.position = at
	add_child(one)
	one.setup(art, tall, PackedStringArray(), sink)
	one.source = lines
	return one

## Marks a place on the room's path: the middle of a surface and half its width. With `hop`
## the place is reached by one leap from the place before it; without, it is walked to.
## A drifting root is marked twice, once where it is met and once where it is left.
func stand(at: Vector2, half: float, hop: bool = true, body: DriftLedge = null, offset: Vector2 = Vector2.ZERO) -> void:
	route.append({"at": at + offset, "half": half, "hop": hop, "body": body, "offset": offset})

## One page of the bedtime story, set where few would walk.
func page(id: String, at: Vector2) -> PressedPage:
	var one := PressedPage.new()
	one.position = at
	add_child(one)
	one.place(id)
	lamp(at + Vector2(0, -60), Color("f0c27a"), 0.25, 220.0)
	return one

## A painting that stands on the floor: its foot at `x`, its height `tall`.
func standing(path: String, x: float, tall: float, z: int = 2, flip: bool = false, y: float = -1.0, sink: float = 8.0) -> Sprite2D:
	var floor_y := ground_y if y < 0.0 else y
	var sprite := prop(path, Vector2(x, floor_y + sink - tall * 0.5), tall, z)
	sprite.flip_h = flip
	return sprite

## A way onward that stays shut until `ready` says otherwise.
func gate_to(x: float, room: String, entrance: String, ready: Callable, tall: float = 420.0, y: float = -1.0) -> void:
	var floor_y := ground_y if y < 0.0 else y
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140, tall)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(x, floor_y - tall * 0.5)
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and bool(ready.call()):
			Game.ask_travel(room, entrance)
	)
	add_child(area)

## A line the room says to itself, in the narrator's pale voice, without stopping the keeper.
func aside(at: Vector2, text: String, seconds: float = 3.6) -> void:
	if Game.speech == null or Game.talking:
		return
	Game.speech.play(at, PackedStringArray(["#" + text]), Callable(), seconds)

func whisper(flag: String, at: Vector2, text: String) -> void:
	if Game.flags.get(flag, false) or Game.speech == null or Game.talking:
		return
	# A whisper is given two seconds of air before the next may speak over it.
	var voice := Game.speech as Speech
	if voice and voice.active and voice.hint_left > 1.6:
		return
	Game.set_flag(flag)
	Game.speech.play(at, PackedStringArray([text]), Callable(), 3.6)

func player_near(x0: float, x1: float) -> bool:
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if body == null:
		return false
	return body.global_position.x > x0 and body.global_position.x < x1
