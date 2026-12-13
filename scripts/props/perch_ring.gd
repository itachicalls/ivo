class_name PerchRing
extends SwingVine

# A ring of gold on a chain, where the Aviary's birds were taught to come back.
# Only a lantern that has learned the Pendulum can catch one, and a ring does
# not set its rider down: it throws him.

var chain := Node2D.new()
var segments: Array[Sprite2D] = []
var dull := 0.0
var perch := Rect2()
var stood := Vector2.ZERO

func _ready() -> void:
	fling = 0.82
	pull = 2.2
	pump = 3.2
	kick = 1.4
	catch_sound = "ring_catch"
	let_sound = "ring_let"
	hang = 134.0
	super._ready()
	add_to_group("ring")

# The lantern hooks the middle of the hoop, a little below the end of the chain.
func grip_point() -> Vector2:
	return global_position + Vector2(sin(angle), cos(angle)) * (length + 56.0)

func _build() -> void:
	add_child(chain)
	var tex: Texture2D = load(Art.CHAIN) if ResourceLoader.exists(Art.CHAIN) else null
	var count := maxi(3, int(round(length / 92.0)))
	for _i in (count if tex else 0):
		var link := Sprite2D.new()
		link.texture = tex
		link.scale.x = length / float(count) / tex.get_height()
		link.material = Art.unshaded()
		segments.append(link)
		chain.add_child(link)
	# The hoop hangs from the end of the chain; the keeper's lantern hooks its lower rim.
	fruit = Sprite2D.new()
	if ResourceLoader.exists(Art.RING_GOLD):
		fruit.texture = load(Art.RING_GOLD)
		var fs := 150.0 / fruit.texture.get_height()
		fruit.scale = Vector2(fs, fs)
		fruit.centered = false
		fruit.offset = Vector2(-fruit.texture.get_width() * 0.5, -fruit.texture.get_height() * 0.08)
		fruit.material = Art.unshaded()
	add_child(fruit)

func _pose_line(delta: float, _tip: Vector2) -> void:
	flex.step(delta, -angle, -ang_vel, 0.09 if rider else 0.26)
	chain.rotation = -angle
	flex.pose_chain(segments, length)
	# Keep the hoop over the authored catch point as the chain takes weight.
	fruit.rotation = -angle + clampf(flex.tilt, -0.1, 0.1)

func _light_color() -> Color:
	return Color("ffd27a")

func learned() -> bool:
	return bool(Game.flags.get("pendulum", false))

func can_grab(_body: Node2D) -> bool:
	if rider != null or not learned():
		return false
	return not perch.has_area() or perch.has_point(stood)

# A ring with a perch only comes to a keeper who leapt from it, so it never plucks one out of a
# leap he meant for somewhere else.
func _physics_process(delta: float) -> void:
	if perch.has_area():
		var body := get_tree().get_first_node_in_group("player") as CharacterBody2D
		if body and body.is_on_floor():
			stood = body.global_position
	super._physics_process(delta)

func _glow(near: float, beat: float, delta: float) -> void:
	var lit := 1.0 if learned() else 0.0
	dull = lerpf(dull, lit, 1.0 - exp(-2.0 * delta))
	var shine := 0.42 + 0.58 * dull
	var pulse := 1.0 + near * beat * 0.5 * dull
	fruit.modulate = Color(shine * pulse * 1.15, shine * pulse * 1.05, shine * (0.9 + 0.2 * (1.0 - dull)))
	for link in segments:
		link.modulate = Color(0.6 + 0.3 * dull, 0.6 + 0.25 * dull, 0.66)
	tip_light.energy = lerpf(tip_light.energy, (0.3 + near * 0.7) * dull, 1.0 - exp(-6.0 * delta))
