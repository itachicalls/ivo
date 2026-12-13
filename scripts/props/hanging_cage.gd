class_name HangingCage
extends Node2D

# A brass cage on a long chain, swaying over the drowned floor, and its
# reflection lying on the water under it. The reflection is only a picture
# until lantern-light is held on it. Then the water remembers the cage was
# a solid thing, and for a few breaths it will bear a keeper's weight.

const HOLD := 4.6
const WARN := 1.3
const CHARGE_TIME := 0.45

## The node sits where the chain is fixed. These are set before it enters the room.
var drop := 520.0
var surface := 0.0
var sway := 0.1
var period := 4.6
var tall := 330.0

var angle := 0.0
var t := 0.0
var charge := 0.0
var held := 0.0
var wide := 160.0
var rope: Node2D
var links: Array[Sprite2D] = []
var flex := preload("res://scripts/props/flex.gd").new()
var cage: Sprite2D
var mirror: Sprite2D
var mirror_mat: ShaderMaterial
var body: StaticBody2D
var candle: PointLight2D
var glow: PointLight2D

func _ready() -> void:
	add_to_group("beamed")
	add_to_group("reflection")
	z_index = 5
	t = position.x * 0.013
	rope = Node2D.new()
	add_child(rope)
	if ResourceLoader.exists(Art.CHAIN):
		var link_tex: Texture2D = load(Art.CHAIN)
		var count := maxi(1, int(ceil(drop / 96.0)))
		var each := drop / float(count)
		for i in count:
			var link := Sprite2D.new()
			link.texture = link_tex
			link.scale.x = each / link_tex.get_height()
			link.modulate = Color(0.72, 0.72, 0.8)
			links.append(link)
			rope.add_child(link)
	cage = Sprite2D.new()
	mirror = Sprite2D.new()
	if ResourceLoader.exists(Art.CAGE):
		var tex: Texture2D = load(Art.CAGE)
		var s := tall / tex.get_height()
		wide = tex.get_width() * s
		cage.texture = tex
		cage.centered = false
		cage.offset = Vector2(-tex.get_width() * 0.5, 0)
		cage.scale = Vector2(s, s)
		# The reflection is the same painting turned over, its foot on the water line.
		mirror.texture = tex
		mirror.centered = false
		mirror.flip_v = true
		mirror.offset = Vector2(-tex.get_width() * 0.5, 0)
		mirror.scale = Vector2(s, s * 0.86)
		mirror_mat = ShaderMaterial.new()
		mirror_mat.shader = load("res://shaders/reflect.gdshader")
		mirror.material = mirror_mat
	cage.position = Vector2(0, drop)
	rope.add_child(cage)
	mirror.z_index = 1
	add_child(mirror)
	candle = PointLight2D.new()
	candle.color = Color("ffc27a")
	candle.energy = 0.55
	if ResourceLoader.exists(Art.COOKIE):
		candle.texture = load(Art.COOKIE)
		candle.texture_scale = 0.9
	rope.add_child(candle)
	glow = PointLight2D.new()
	glow.color = Color("ffd98a")
	glow.energy = 0.0
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 1.1
	add_child(glow)
	body = StaticBody2D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_meta("surface", "wet")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(wide * 0.9, 20)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 10)
	col.one_way_collision = true
	body.add_child(col)
	add_child(body)
	_place(0.0)

## Where the reflection lies, in the world: the middle of its top edge.
func foot() -> Vector2:
	return Vector2(global_position.x + sin(angle) * (drop + tall * 0.7), surface)

func hit_center() -> Vector2:
	return foot() + Vector2(0, -36)

func is_held() -> bool:
	return held > 0.0

func receive_beam(delta: float) -> void:
	if held > 0.0:
		# Light held on it again keeps it a little longer.
		if held < HOLD - 0.8:
			held = minf(HOLD, held + delta * 3.0)
		return
	charge = minf(1.0, charge + delta / CHARGE_TIME)
	if charge >= 1.0:
		charge = 0.0
		held = HOLD
		body.collision_layer = 1
		AudioBed.play_at("freeze", foot())
		Fx.ring(get_parent(), foot() + Vector2(0, 8), wide * 1.9, Color(1.6, 1.3, 0.7, 0.9), 0.5)
		Art.sparks(get_parent(), foot(), 10, Color(1.7, 1.4, 0.8), 150.0, 0.6)
		if not Game.flags.get("hint_reflect_done", false):
			Game.set_flag("hint_reflect_done")

func _process(delta: float) -> void:
	# A held reflection must not expire during the song's cutaway.
	if held > 0.0 and Game.staged:
		return
	t += delta
	if held > 0.0:
		held -= delta
		if held <= 0.0:
			held = 0.0
			body.collision_layer = 0
			AudioBed.play_at("thaw", foot())
			Art.sparks(get_parent(), foot(), 8, Color(0.7, 1.4, 1.3, 0.8), 120.0, 0.5)
	else:
		charge = maxf(0.0, charge - delta * 0.8)
		angle = sin(t * TAU / period) * sway
	_place(delta)

func _place(delta: float) -> void:
	# Keep the reflection and its platform locked to foot(). Only the brass
	# and its candle settle when the beam arrests the chain.
	var rate := (-angle - rope.rotation) / maxf(delta, 0.001)
	flex.step(delta, -angle, rate, 0.48)
	rope.rotation = -angle
	flex.pose_chain(links, drop)
	cage.rotation = clampf(flex.tilt, -0.045, 0.045)
	candle.position = cage.position + Vector2(0, tall * 0.66).rotated(cage.rotation)
	var at := foot()
	var local := at - global_position
	mirror.position = local
	body.position = local + Vector2(0, -4)
	glow.position = local + Vector2(0, 20)
	var on := 1.0 if held > 0.0 else 0.0
	if mirror_mat:
		mirror_mat.set_shader_parameter("held", on)
		mirror_mat.set_shader_parameter("charge", charge)
		mirror_mat.set_shader_parameter("flicker", 1.0 if held > 0.0 and held < WARN else 0.0)
	glow.energy = lerpf(glow.energy, 0.75 * on + charge * 0.4, 0.2)
	cage.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.5, 1.3, 0.9), on * 0.6 + charge * 0.3)
