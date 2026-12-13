extends Node2D
## Non-interactive theatre flats. Only observe existing flags; never set them.
## Coordinates are marks on a 1920-wide walk, not viewport percentages.

const CUT := preload("res://shaders/wings_of_stage.gdshader")
const SHAFT := preload("res://shaders/skylight.gdshader")
const AIR := preload("res://shaders/ground_air.gdshader")
const FLECK := preload("res://shaders/airborne.gdshader")
const Flex := preload("res://scripts/props/flex.gd")

var g: float
var depth: Parallax2D
var near: Parallax2D
var mist: Texture2D
var responses: Dictionary = {}

func dress(id: String, floor_y: float) -> void:
	g = floor_y
	mist = load(Art.MIST)
	if id != "nursery":
		depth = _plane(0.74, -8)
	if id in ["ink", "salt", "nursery"]:
		near = _plane(1.16, 24)
	match id:
		"conservatory":
			# The gallery hangs from the same dark chain as the house lamps.
			suspension(self, Vector2(335, g - 396), 65.0)
			suspension(self, Vector2(1385, g - 396), 65.0)
			_ray(Vector2(1020, 260), Vector2(660, g + 60), 520, "ffae85", 0.116)
			_pool(Vector2(945, g - 150), Vector2(325, 235), "ffa35e", 0.24)
			_after("orchard_open", _pool(Vector2(1660, g - 413), Vector2(500, 420), "ffd18a", 0.18))
			_flat(depth, Art.TREE_B, Vector2(3130, g + 94), 727, "281735", 0.59, 0.10, true)
			_ray(Vector2(3600, 0), Vector2(3180, g), 700, "dfafef", 0.089)
		"descent":
			# Keep the arch visible between the first two banks.
			_orchard(520, 780, true)
			_orchard(2900, 830, false)
			_orchard(4630, 940, true)
			_ray(Vector2(1590, 72), Vector2(1080, g), 640, "ffbd89", 0.115)
			_ray(Vector2(4380, -80), Vector2(3830, g - 85), 820, "dec1fa", 0.085)
			_sprig(4150, 180)
		"glade":
			_orchard(730, 980, false)
			_orchard(2130, 800, true)
			_orchard(4370, 1030, false)
			_orchard(5640, 830, true)
			_ray(Vector2(3420, 90), Vector2(3200, g + 60), 850, "b9edda", 0.105)
			_sprig(2810, 466)
			_sprig(3670, 420)
			_sprig(1680, 190)
			_sprig(5150, 170)
		"tombs":
			# Narrow out the grove, leaving an interval of clear air around the bell.
			_orchard(810, 1080, false)
			_orchard(1900, 1040, true)
			_orchard(4680, 1150, true)
			_ray(Vector2(2940, -100), Vector2(3370, g), 630, "b9b9ec", 0.087)
			_after("mantis_defeated", _pool(Vector2(4350, g - 100), Vector2(480, 460), "ffc88b", 0.23))
			_ray(Vector2(6010, -65), Vector2(5410, g - 280), 430, "ffba9c", 0.092)
		"bridge":
			# Leave the sky and the silverpoint spans clear. The wind runs
			# below them, between the distant masonry and the painted banks.
			_orchard(100, 915, false)
			_orchard(4970, 925, true)
			_sprig(1330, 265)
			_sprig(3540, 265)
			_ray(Vector2(2660, 410), Vector2(1790, g + 245), 1260, "f8a381", 0.078)
			for x in [690, 1880, 2960]:
				_after("cinder_following", _pool(Vector2(x, g - 42), Vector2(495, 320), "ffae68", 0.29))
		"pear":
			_orchard(420, 920, true)
			_orchard(3200, 910, false)
			_sprig(900, 325)
			_sprig(2700, 325)
			_ray(Vector2(1880, -95), Vector2(1760, g), 980, "fdb896", 0.093, 0.18)
			_after("cinder_following", _pool(Vector2(1800, g - 40), Vector2(1150, 380), "ffac69", 0.22))
		"weir":
			# A cold interval between each pair of warmer chapels.
			_colonnade([710, 2420, 4520])
			_ray(Vector2(610, 30), Vector2(1030, g), 580, "ffc088", 0.092)
			_ray(Vector2(2170, -20), Vector2(1690, g + 95), 675, "85dfdb", 0.107)
			_ray(Vector2(3840, -10), Vector2(3320, g + 95), 860, "77dbd2", 0.095)
			_votive(5200, g)
		"nave":
			# Follow the old waterline up to the organ gallery.
			_colonnade([180, 2150])
			_ray(Vector2(1720, 330), Vector2(940, g + 100), 890, "78decb", 0.099)
			_ray(Vector2(280, -280), Vector2(920, 1250), 470, "ffbf78", 0.081)
			_votive(430, 860)
		"loft":
			_colonnade([310, 2780, 4760])
			_votive(760, g)
			_votive(4420, g)
			_ray(Vector2(1510, -50), Vector2(2130, g + 90), 890, "a8dfda", 0.112)
			_ray(Vector2(2990, 15), Vector2(3550, g), 420, "74cfc5", 0.086)
		"choir":
			_colonnade([140, 3490])
			_ray(Vector2(2170, -85), Vector2(1840, g + 35), 890, "85d7d4", 0.078)
			# The aperture only warms if the glass still has a song.
			_after("aviary_true", _pool(Vector2(2000, g - 465), Vector2(670, 690), "ffce82", 0.18))
		"ink":
			_flat(depth, Art.BOOK_STACK, Vector2(120, g + 55), 405, "1e1637", 0.96, 0.13, true, false)
			_flat(depth, Art.BOOK_STACK, Vector2(4400, g + 60), 298, "1e1637", 0.93, 0.17, false, false)
			_ray(Vector2(1720, 117), Vector2(984, g + 100), 710, "8faff6", 0.136)
			_after("sentence", _pool(Vector2(2360, g + 120), Vector2(1900, 670), "e88449", 0.12))
			_foot(Art.BOOK_STACK, 410, 440, "160e26")
			_foot(Art.BOOK_STACK, 3750, 390, "160e26")
		"ribs":
			# Keep the registrar's beam the only moving line in this hall.
			for mark: Vector2 in [Vector2(5, 397), Vector2(1630, 308), Vector2(1810, 422),
					Vector2(3370, 356), Vector2(4350, 474), Vector2(6060, 302)]:
				_flat(depth, Art.RIBS_CABINET, Vector2(mark.x, g + 50), mark.y,
						"28182c", 0.95, 0.04, mark.x < 1700, false)
			_ray(Vector2(370, 170), Vector2(1010, g), 650, "e48479", 0.122)
			_ray(Vector2(3670, 90), Vector2(2980, g), 660, "e5898b", 0.112)
			_after("registrar", _pool(Vector2(5900, g - 325), Vector2(790, 820), "e89a89", 0.13))
		"salt":
			# Echo the dressing rail, then let the last rehearsal stand alone.
			_flat(depth, Art.COSTUME_RACK, Vector2(405, g + 55), 420, "221329", 0.8, 0.14)
			_flat(depth, Art.COSTUME_RACK, Vector2(1860, g + 95), 505, "2e1828", 0.71, 0.12, true)
			_wing(180, 680, 413)
			_wing(5060, 740, 431)
			_ray(Vector2(840, -75), Vector2(1340, g + 80), 560, "ffa765", 0.11)
			_ray(Vector2(3400, -40), Vector2(3970, g + 140), 780, "ffbf79", 0.165, 0.14)
			_pool(Vector2(3300, g - 253), Vector2(425, 490), "ffa847", 0.39)
			_after("parry", _pool(Vector2(3960, g), Vector2(1090, 220), "ffbd83", 0.27))
		"nursery":
			# Long shadows from the existing window and a glimpse of the
			# mobile overhead. No other children or new marks on the walls.
			_ray(Vector2(2060, 0), Vector2(700, g + 110), 1020, "ffe2a9", 0.145, 0.56)
			_ray(Vector2(4640, 90), Vector2(3610, g + 95), 1210, "fedcb4", 0.18, 0.58)
			_after("lend", _pool(Vector2(2480, g + 105), Vector2(1820, 570), "ffdfa2", 0.30))
			_mobile(470, 383, 0.68)
			_mobile(780, 307, 0.45)
			_mobile(4870, 355, 0.54)
		"canopy":
			# The climb passes the roots at different distances. No
			# horizontal silhouettes that could be mistaken for a foothold.
			for p: Vector2 in [Vector2(180, 3190), Vector2(3000, 2780), Vector2(365, 2010), Vector2(2820, 1280)]:
				var root := _flat(depth, Art.ROOT, p, 192, "655471", 0.28, 0.17, p.x > 1500)
				root.rotation = 1.12 if p.x < 1500 else -1.12
			_ray(Vector2(1470, 680), Vector2(280, g), 1550, "fff1b6", 0.075)
			_ray(Vector2(2410, -90), Vector2(1790, 2140), 1040, "fff9d1", 0.07)
	if not responses.is_empty():
		Game.flags_changed.connect(_respond)

func _after(flag: String, spot: Sprite2D) -> void:
	if Game.flags.get(flag, false):
		return
	if not responses.has(flag):
		responses[flag] = []
	responses[flag].append([spot, spot.modulate.a])
	spot.modulate.a = 0.0

func _respond() -> void:
	for flag in responses.keys():
		if Game.flags.get(flag, false):
			for mark: Array in responses[flag]:
				var tw := create_tween().set_trans(Tween.TRANS_SINE)
				tw.tween_property(mark[0], "modulate:a", mark[1], 1.45)
			responses.erase(flag)

func _votive(x: float, floor_y: float) -> void:
	if not Game.flags.get("aviary_name_lost", false):
		var power := 0.34 if Game.flags.get("aviary_true", false) else 0.22
		_pool(Vector2(x, floor_y - 270), Vector2(395, 450), "ffac65", power)

func _foot(path: String, x: float, height: float, shade: String) -> void:
	_flat(near, path, Vector2(x, g + height + 110), height, shade, 0.97, 0.02, false, false)

func _wing(x: float, height: float, bottom: float) -> void:
	var wing := _flat(near, Art.COSTUME_RACK, Vector2(x, bottom), height, "1e0c21", 0.94, 0.085, false, false)
	# Just the two centre coats between the uprights, above the lower rail.
	var cloth := wing.texture.get_size()
	wing.region_enabled = true
	wing.region_rect = Rect2(cloth.x * 0.307, 0, cloth.x * 0.37, cloth.y * 0.748)
	wing.position.y = bottom - 0.374 * height
	wing.material.set_shader_parameter("sides", Vector2(0.307, 0.677))
	wing.material.set_shader_parameter("flutter", 0.008)
	wing.material.set_shader_parameter("hanging", true)

func _mobile(x: float, y: float, size: float) -> void:
	# Sample the left-hand paper moth from the crib. A living moth would
	# read as an interaction cue. Its hairline thread is transparent in the PNG.
	var paper := _flat(near, Art.CRIB, Vector2(x, y), 1, "3d2841", 0.88, 0.13, false, false)
	var unit := paper.texture.get_size() / Vector2(670, 888)
	var thread := Line2D.new()
	thread.position = Vector2(paper.position.x, y)
	thread.points = PackedVector2Array([Vector2(0, -660), Vector2(0, 37 * size)])
	thread.width = 2.3
	thread.default_color = Color("392537", 0.54)
	thread.antialiased = true
	near.add_child(thread)
	paper.region_enabled = true
	paper.region_rect = Rect2(Vector2(178, 191) * unit, Vector2(96, 94) * unit)
	paper.scale = Vector2.ONE * size / unit
	paper.position.y = y + 45.0 * size
	var s := paper.scale.x
	var turn := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	turn.tween_property(paper, "scale:x", s * 0.11, 3.2 * size)
	turn.tween_property(paper, "scale:x", s, 4.9 * size)

static func suspension(parent: Node, pivot: Vector2, each := 92.0) -> void:
	var chain := Sprite2D.new()
	chain.texture = load(Art.CHAIN)
	chain.position = pivot
	chain.z_index = -3
	chain.centered = false
	chain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var tex := chain.texture.get_size()
	var count := ceilf((pivot.y + 740.0) / each)
	chain.scale = Vector2.ONE * each / tex.y
	chain.region_enabled = true
	chain.region_rect = Rect2(0, 0, tex.x, tex.y * count)
	chain.offset = Vector2(-tex.x * 0.5, -tex.y * count)
	chain.modulate = Color(0.65, 0.66, 0.78)
	parent.add_child(chain)

func _plane(amount: float, z: int) -> Parallax2D:
	var plane := Parallax2D.new()
	plane.scroll_scale = Vector2(amount, 1.0)
	plane.z_index = z
	add_child(plane)
	return plane

func _flat(plane: Parallax2D, path: String, at: Vector2, tall: float, shade: String,
		opacity: float, detail: float, flip := false, fade_foot := true) -> Sprite2D:
	var art := Sprite2D.new()
	art.texture = load(path)
	var scale_by := tall / art.texture.get_height()
	art.scale = Vector2(scale_by, scale_by)
	art.flip_h = flip
	art.position = Vector2(960.0 + (at.x - 960.0) * plane.scroll_scale.x, at.y - tall * 0.5)
	art.material = cutout(Color(shade, opacity), detail, fade_foot, at.x)
	plane.add_child(art)
	return art

static func cutout(ink: Color, detail: float, fade_foot: bool, x: float,
		hanging := false, flutter := 0.0) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = CUT
	paint.set_shader_parameter("shadow", ink)
	paint.set_shader_parameter("detail", detail)
	paint.set_shader_parameter("foot", 1.0 if fade_foot else 0.0)
	paint.set_shader_parameter("phase", x * 0.003)
	paint.set_shader_parameter("hanging", hanging)
	paint.set_shader_parameter("flutter", flutter)
	return paint

func _orchard(x: float, tall: float, reverse: bool) -> void:
	var tree := Flex.sheet(load(Art.TREE_B if reverse else Art.TREE), 10, 8)
	var sc := tall / tree.texture.get_height()
	tree.scale = Vector2(-sc if reverse else sc, sc)
	tree.position = Vector2(960.0 + (x - 960.0) * depth.scroll_scale.x, g + 45 - tall * 0.5)
	tree.material = cutout(Color("34203f", 0.69), 0.13, true, x, false, 0.006)
	tree.material.set_shader_parameter("foliage", true)
	depth.add_child(tree)

func _colonnade(columns: Array) -> void:
	for i in columns.size():
		_flat(depth, Art.PILLAR, Vector2(columns[i], g + 120), 1230 - i % 2 * 155,
				"162a3a", 0.71, 0.17, i % 2 == 0)

# Wind can bow the upper stem, but neither end can leave its anchor.
func _sprig(x: float, y: float) -> void:
	var tex: Texture2D = load(Art.VINE)
	var width := 0.53 * 695.0 * tex.get_width() / tex.get_height()
	var stem := Flex.stem(tex, Vector2(width, 695), Vector2(1, 0))
	stem.position = Vector2(x, y - 345)
	stem.modulate = Color(1.18, 1.14, 1.2)
	stem.z_index = -1
	add_child(stem)
	var leaves := Flex.sheet(load(Art.FG_LEAVES_A), 14, 8)
	leaves.scale = Vector2.ONE * (360.0 / leaves.texture.get_height())
	leaves.position = Vector2(x, y - 270)
	leaves.z_index = -2
	leaves.material = cutout(Color("1e1332", 0.97), 0.19, false, x, true, 0.012)
	leaves.material.set_shader_parameter("foliage", true)
	add_child(leaves)

func _ray(source: Vector2, landing: Vector2, width: float, color: String, strength: float,
		throat := 0.38) -> Sprite2D:
	var shaft := Sprite2D.new()
	shaft.texture = mist
	shaft.position = (source + landing) * 0.5
	shaft.scale = Vector2(width, landing.y - source.y) / mist.get_size()
	shaft.modulate = Color(color, strength)
	shaft.z_index = -2
	var mat := ShaderMaterial.new()
	mat.shader = SHAFT
	mat.set_shader_parameter("lean", (landing.x - source.x) / shaft.scale.x)
	mat.set_shader_parameter("phase", source.x * 0.01)
	mat.set_shader_parameter("throat", throat)
	shaft.material = mat
	add_child(shaft)
	return shaft

func _pool(at: Vector2, extent: Vector2, tone: String, power: float) -> Sprite2D:
	var spot := Sprite2D.new()
	spot.texture = load(Art.MIST_POOL)
	spot.scale = extent / spot.texture.get_size()
	spot.position = at
	spot.modulate = Color(tone, power)
	spot.z_index = -1
	spot.material = Art.unshaded(true)
	add_child(spot)
	return spot
