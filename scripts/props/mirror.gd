class_name GlassMirror
extends Node2D

const TALL := 190.0

var charge := 0.0
var locked := false
var t := 0.0
var light: PointLight2D
var sprite: Sprite2D
var halo: Sprite2D
var base := 1.0

func _ready() -> void:
	add_to_group("beamed")
	add_to_group("mirror")
	z_index = 5
	t = position.x * 0.01
	if ResourceLoader.exists(Art.MOTE):
		halo = Sprite2D.new()
		halo.texture = load(Art.MOTE)
		halo.material = Art.unshaded(true)
		halo.scale = Vector2(5.0, 5.0)
		halo.modulate = Color(0.6, 1.3, 1.4, 0.0)
		add_child(halo)
	if ResourceLoader.exists(Art.MIRROR):
		sprite = Sprite2D.new()
		sprite.name = "Art"
		sprite.texture = load(Art.MIRROR)
		base = TALL / sprite.texture.get_height()
		sprite.scale = Vector2(base, base)
		add_child(sprite)
	light = PointLight2D.new()
	light.color = Color("c8fff6")
	light.energy = 0.15
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 1.2
	add_child(light)

func hit_center() -> Vector2:
	return global_position

func receive_beam(delta: float) -> void:
	if locked:
		return
	charge = minf(1.0, charge + delta / 1.15)
	if charge >= 1.0:
		locked = true
		AudioBed.play("mirror")
		Art.sparks(get_parent(), global_position, 16, Color(0.9, 1.6, 1.7), 260.0, 0.7)

func _process(delta: float) -> void:
	t += delta
	if not locked:
		charge = maxf(0.0, charge - delta * 0.25)
	if light:
		light.energy = 0.2 + charge * 1.0
	if sprite:
		sprite.modulate = Color(0.75 + charge * 0.5, 0.85 + charge * 0.4, 1.0 + charge * 0.3)
		sprite.rotation = sin(t * 0.9) * 0.03 + (0.0 if locked else charge * sin(t * 34.0) * 0.02)
		sprite.position.y = sin(t * 1.2) * 5.0
	if halo:
		halo.modulate.a = charge * 0.45
