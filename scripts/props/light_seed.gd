class_name LightSeed
extends Node2D

var targets: Array[MemorySurface] = []
var charge := 0.0
var lit := 0.0
# Burns without being asked. Set on the walk back, when the light that was
# left behind is walking beside the keeper.
var kept := false
var t := 0.0
var light: PointLight2D
var sprite: Sprite2D
var halo: Sprite2D
var base := 1.0

func _ready() -> void:
	add_to_group("beamed")
	add_to_group("seed")
	z_index = 6
	if ResourceLoader.exists(Art.MOTE):
		halo = Sprite2D.new()
		halo.texture = load(Art.MOTE)
		halo.material = Art.unshaded(true)
		halo.position = Vector2(0, -44)
		halo.scale = Vector2(3.0, 3.0)
		halo.modulate = Color(1.6, 1.1, 0.5, 0.0)
		add_child(halo)
	if ResourceLoader.exists(Art.SHARD):
		sprite = Sprite2D.new()
		sprite.texture = load(Art.SHARD)
		base = 62.0 / sprite.texture.get_height()
		sprite.scale = Vector2(base, base)
		sprite.position = Vector2(0, -44)
		sprite.material = Art.unshaded()
		add_child(sprite)
	light = PointLight2D.new()
	light.color = Color("ffd29a")
	light.energy = 0.0
	light.position = Vector2(0, -44)
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 0.6
	add_child(light)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -44)

func receive_beam(delta: float) -> void:
	charge = minf(1.0, charge + delta * 0.95)

static func heartbeat() -> float:
	return 0.8 + 0.2 * pow(maxf(0.0, sin(Time.get_ticks_msec() * 0.0044)), 3.0)

func _process(delta: float) -> void:
	t += delta
	if kept:
		charge = 1.0
	if charge >= 0.95:
		if lit < 1.0 and not kept:
			AudioBed.play_at("seed", global_position)
		lit = 1.0
	elif lit >= 1.0 and charge > 0.25:
		lit = 1.0
	else:
		lit = maxf(0.0, lit - delta * 0.13)
	charge = maxf(0.0, charge - delta * 0.28)
	for mem in targets:
		mem.forced = lit
	var shown := maxf(lit, charge * 0.7)
	var pulse := heartbeat() if kept else 1.0
	if light:
		light.energy = shown * 1.2 * pulse
		light.texture_scale = 0.5 + shown * 1.6
	if sprite:
		var dim := 0.45 + shown * 0.9 * pulse
		sprite.modulate = Color(dim, dim, dim, 1.0)
		sprite.position.y = -44.0 + sin(t * 2.0) * (2.0 + shown * 4.0)
		sprite.rotation = sin(t * 1.3) * 0.08
		sprite.scale = Vector2(base, base) * (1.0 + shown * 0.12 + sin(t * 9.0) * 0.02 * shown)
	if halo:
		halo.position = sprite.position if sprite else Vector2(0, -44)
		halo.modulate.a = 0.62 * pulse if kept else shown * (0.5 + 0.12 * sin(t * 7.0))
