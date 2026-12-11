class_name Fx
extends RefCounted
## Painted light: the burst where a blow lands, the ring a quieted thing gives off, glass
## coming apart, moths going up. Every piece is a painting; the engine only moves it.

static func _light(parent: Node, path: String, at: Vector2, size: float, tint: Color, z: int = 15) -> Sprite2D:
	if parent == null or not parent.is_inside_tree() or not ResourceLoader.exists(path):
		return null
	var s := Sprite2D.new()
	s.texture = load(path)
	s.material = Art.unshaded(true)
	s.modulate = tint
	s.z_index = z
	s.top_level = true
	var k := size / float(s.texture.get_width())
	s.scale = Vector2(k, k)
	parent.add_child(s)
	s.global_position = at
	return s

## The star of light where a blow lands.
static func burst(parent: Node, at: Vector2, size: float = 170.0, tint: Color = Color(1.6, 1.3, 0.9)) -> void:
	# The painted star fills 0.85 of its canvas; size is the star's own width.
	var s := _light(parent, Art.FX_BURST, at, size * 0.6, tint)
	if s == null:
		return
	s.rotation = randf() * TAU
	var k := size * 1.18 / float(s.texture.get_width())
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2(k, k) * 1.15, 0.16).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.2).set_delay(0.05)
	tw.chain().tween_callback(s.queue_free)

## A ring of light that opens and thins: a bounce, a quieting, something caught.
static func ring(parent: Node, at: Vector2, size: float = 240.0, tint: Color = Color(1.5, 1.25, 0.8), seconds: float = 0.5) -> void:
	# The painted ring fills 0.6 of its canvas; size is the ring's own width when fully open.
	var s := _light(parent, Art.FX_RING, at, size * 0.36, tint, 14)
	if s == null:
		return
	s.rotation = randf() * TAU
	var k := size * 1.66 / float(s.texture.get_width())
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2(k, k), seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, seconds * 0.8).set_delay(seconds * 0.2)
	tw.chain().tween_callback(s.queue_free)

## Glass coming apart: pieces of the painted shard, tumbling and falling.
static func shards(parent: Node, at: Vector2, count: int = 10, tint: Color = Color(1.35, 0.95, 1.2), speed: float = 340.0) -> void:
	if parent == null or not parent.is_inside_tree() or not ResourceLoader.exists(Art.SHARD):
		return
	var p := CPUParticles2D.new()
	p.texture = load(Art.SHARD)
	p.one_shot = true
	p.explosiveness = 0.96
	p.amount = count
	p.lifetime = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 150.0
	p.gravity = Vector2(0, 980)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.angular_velocity_min = -520.0
	p.angular_velocity_max = 520.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.075
	var fade := Gradient.new()
	fade.set_color(0, tint)
	fade.set_color(1, Color(tint.r, tint.g, tint.b, 0.0))
	fade.add_point(0.65, tint)
	p.color_ramp = fade
	p.z_index = 14
	p.top_level = true
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	parent.get_tree().create_timer(1.5).timeout.connect(p.queue_free)

## Moths going up out of something that has been quieted or ended.
static func moths(parent: Node, at: Vector2, count: int = 6, tint: Color = Color(1.35, 1.2, 1.0)) -> void:
	if parent == null or not parent.is_inside_tree() or not ResourceLoader.exists(Art.MOTH_SMALL):
		return
	var tex: Texture2D = load(Art.MOTH_SMALL)
	for i in count:
		var m := Sprite2D.new()
		m.texture = tex
		m.material = Art.unshaded()
		m.z_index = 14
		m.top_level = true
		m.modulate = Color(tint.r, tint.g, tint.b, 0.0)
		parent.add_child(m)
		m.global_position = at + Vector2(randf_range(-22, 22), randf_range(-16, 16))
		var size := randf_range(0.16, 0.26)
		var side := -1.0 if randf() < 0.5 else 1.0
		m.scale = Vector2(size * side, size)
		var rise := Vector2(randf_range(-120, 120), randf_range(-260, -140))
		var life := randf_range(1.1, 1.8)
		var tw := m.create_tween()
		tw.set_parallel(true)
		tw.tween_property(m, "global_position", m.global_position + rise, life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "modulate:a", 1.0, 0.15)
		tw.tween_property(m, "modulate:a", 0.0, life * 0.45).set_delay(life * 0.55)
		# Wings: the painting is squeezed and let go, many times, on its way up.
		var beats := int(life * 11.0)
		var flap := m.create_tween().set_loops(beats)
		flap.tween_property(m, "scale:y", size * 0.25, 0.045)
		flap.tween_property(m, "scale:y", size, 0.045)
		tw.chain().tween_callback(m.queue_free)

## A painting dropped where something stood: it tips over and goes dim (a creature folding).
static func fall(sprite: CanvasItem, way: float, seconds: float = 0.7) -> void:
	if sprite == null:
		return
	var tw := sprite.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(sprite, "rotation", 1.25 * way, seconds)
	tw.tween_property(sprite, "modulate", Color(0.62, 0.7, 0.86), seconds)
