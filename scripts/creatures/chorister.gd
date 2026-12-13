class_name Chorister
extends Node2D

# The Aviary's choirmaster, perched over its windows, singing the lamp verse
# wrong on purpose. It is never struck. It sings shards down, beats its wings
# so the air itself pushes, and calls its gulls. Each line of the verse put
# out makes it louder. When the song is over, either way, it folds.

const TALL := 540.0

var room: Node
var sung := false
var looms := true
var asleep := false
var darkened := 0
var state := "sing"
var timer := 3.0
var turn := 0
var t := 0.0
var face := 1.0
var lean := 0.0
var want_lean := 0.0
var swell := 0.0
var ember := Vector3.ZERO
var gust_way := 1.0
var sprite: PaintRig.Plate
var tuck := 0.0
var release := 0.0
var mantle := Vector2.ZERO
var mat: ShaderMaterial
var light: PointLight2D
var wind_fx: CPUParticles2D
var gulls: Array[MaskGull] = []

func _ready() -> void:
	add_to_group("foe")
	z_index = 3
	sprite = PaintRig.Plate.new(Art.CHORISTER, TALL, PaintRig.Plate.Cut.CHOIR, Vector2(0.42, 1))
	mat = sprite.mat
	add_child(sprite)
	light = PointLight2D.new()
	light.color = Color("ff9a6a")
	light.energy = 0.6
	light.position = Vector2(0, -TALL * 0.5)
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 2.4
	add_child(light)
	wind_fx = CPUParticles2D.new()
	if ResourceLoader.exists(Art.MOTE):
		wind_fx.texture = load(Art.MOTE)
	wind_fx.material = Art.unshaded(true)
	wind_fx.emitting = false
	wind_fx.amount = 36 if Handset.on else 70
	wind_fx.lifetime = 0.9
	wind_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	wind_fx.emission_rect_extents = Vector2(60, 420)
	wind_fx.direction = Vector2(1, 0)
	wind_fx.spread = 6.0
	wind_fx.gravity = Vector2.ZERO
	wind_fx.initial_velocity_min = 900.0
	wind_fx.initial_velocity_max = 1500.0
	wind_fx.scale_amount_min = 0.12
	wind_fx.scale_amount_max = 0.3
	wind_fx.color = Color(0.8, 1.3, 1.25, 0.5)
	wind_fx.z_index = 14
	wind_fx.top_level = true
	add_child(wind_fx)
	if sung:
		_fold(true)

func _exit_tree() -> void:
	AudioBed.hold("song_loop", false)

func breast() -> Vector2:
	return global_position + Vector2(face * 40.0, -TALL * 0.46)

## A line of the verse has been put out. It does not take it quietly.
func provoke() -> void:
	darkened += 1
	swell = 1.0
	timer = minf(timer, 0.9)
	AudioBed.play_at("chor_cry", global_position)
	Game.add_trauma(0.35)

## The song is over. It folds its wings and sits.
func hush() -> void:
	if sung:
		return
	sung = true
	_fold(false)

func _fold(at_once: bool) -> void:
	asleep = true
	state = "folded"
	wind_fx.emitting = false
	AudioBed.hold("song_loop", false)
	for gull in gulls:
		if is_instance_valid(gull):
			gull.soothe()
	if at_once:
		tuck = 1.0
		sprite.modulate = Color(0.7, 0.72, 0.9)
		light.energy = 0.25
	else:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sprite, "modulate", Color(0.7, 0.72, 0.9), 2.0)
		tw.tween_property(light, "energy", 0.25, 2.0)

func _alive_gulls() -> int:
	var n := 0
	for gull in gulls:
		if is_instance_valid(gull) and not gull.calmed:
			n += 1
	return n

func _process(delta: float) -> void:
	t += delta
	swell = maxf(0.0, swell - delta * 0.8)
	var keeper := get_tree().get_first_node_in_group("player") as Ivo
	ember = Vector3.ZERO
	want_lean = sin(t * 0.9) * 0.02
	if sung:
		want_lean = 0.16
		_pose(delta)
		return
	var here := keeper != null and absf(keeper.global_position.x - global_position.x) < 2400.0
	AudioBed.hold("song_loop", here and not Game.talking, -15.0 + float(darkened) * 2.0)
	if keeper == null or Game.talking or Game.revising:
		if Game.staged and Game.director and Game.director.mode == "reveal":
			face = -1.0
			var breath: float = Game.director.performance(1)
			want_lean = 0.16 * breath
			ember = Vector3(0.35, 0.12, 0.04) * breath
		_pose(delta)
		return
	var to := keeper.global_position - global_position
	if absf(to.x) > 60.0 and state == "sing":
		face = signf(to.x)
	timer -= delta
	match state:
		"sing":
			if timer <= 0.0:
				turn += 1
				var pick := turn % 4
				if pick == 2:
					state = "wind_gust"
					timer = 0.95
					gust_way = signf(to.x) if to.x != 0.0 else 1.0
					AudioBed.play_at("chor_cry", global_position, -3.0, 0.85)
				elif pick == 0 and _alive_gulls() < 1 + mini(darkened, 1):
					state = "wind_call"
					timer = 0.8
					AudioBed.play_at("gull_cry", global_position, 3.0, 0.7)
				else:
					state = "wind_shards"
					timer = 0.85
					AudioBed.play_at("chor_song", global_position)
		"wind_shards":
			# The masks on its breast light, one after another. Then the verse comes down as glass.
			want_lean = -0.12 * face
			ember = Vector3(0.5, 0.2, 0.1) * (0.5 + 0.5 * sin(t * 36.0))
			if timer <= 0.0:
				_sing_shards(keeper)
				state = "sing"
				timer = maxf(1.3, 2.7 - float(darkened) * 0.55)
		"wind_gust":
			# It leans back and opens. The cloak, held, is the answer to this.
			want_lean = -0.26 * face
			ember = Vector3(0.1, 0.4, 0.4) * (0.5 + 0.5 * sin(t * 30.0))
			if timer <= 0.0:
				state = "gust"
				timer = 1.7 + float(darkened) * 0.3
				AudioBed.play_at("chor_gust", global_position)
				wind_fx.direction = Vector2(gust_way, 0.06)
				wind_fx.global_position = global_position + Vector2(-gust_way * 900.0, 420.0)
				wind_fx.emitting = true
		"gust":
			want_lean = 0.3 * face + sin(t * 26.0) * 0.03
			keeper.wind = gust_way * (470.0 + float(darkened) * 50.0)
			wind_fx.global_position = keeper.global_position + Vector2(-gust_way * 950.0, -140.0)
			if timer <= 0.0:
				wind_fx.emitting = false
				state = "sing"
				timer = maxf(1.2, 2.4 - float(darkened) * 0.5)
		"wind_call":
			want_lean = -0.2 * face
			ember = Vector3(0.1, 0.4, 0.4) * (0.5 + 0.5 * sin(t * 30.0))
			if timer <= 0.0:
				_call_gull()
				state = "sing"
				timer = maxf(1.4, 2.6 - float(darkened) * 0.5)
	_pose(delta)

func _pose(delta: float) -> void:
	if sung:
		tuck = minf(1.0, tuck + delta * 0.67)
	release = maxf(0.0, release - delta * 2.8)
	var breath := sin(t * 1.6) * (1.0 - tuck * 0.7)
	var beak := Vector2(4 * breath, 6 * sin(t * 2.7))
	var wing := Vector2(-4, 7) * breath
	match state:
		"wind_gust":
			wing = Vector2(-37, -38) * smoothstep(0, 0.76, 0.95 - timer)
		"gust":
			wing = Vector2(-25, -8) + Vector2(17, 36) * sin(t * 12)
		"wind_shards":
			beak = Vector2(-12, -19) * smoothstep(0, 0.72, 0.85 - timer)
		"wind_call":
			beak = Vector2(4, -31)
			wing = Vector2(-27, 9)
		"folded":
			beak = Vector2(-32, 47) * smoothstep(0, 1, tuck)
			wing = Vector2(16, 13) * tuck
	beak += Vector2(22 * release - 15 * swell, 13 * release + 8 * swell * sin(t * 36))
	mantle = mantle.lerp(wing, 1.0 - exp(-14 * delta))
	var chimes := Vector2(10 * sin(t * 3.6) - 24 * lean * face, 9 * breath + 18 * release)
	sprite.bend(beak, Vector2(-mantle.x, -mantle.y) * 0.5, chimes, mantle)
	lean = lerpf(lean, want_lean, 1.0 - exp(-7.0 * delta))
	sprite.scale.x = sprite.facing(face, delta, 0.13) * (1 - breath * 0.012)
	sprite.rotation = lean * 0.75
	mat.set_shader_parameter("ember", ember + Vector3(0.5, 0.15, 0.1) * swell)

func _sing_shards(keeper: Ivo) -> void:
	release = 1.0
	var from := breast()
	var aim := keeper.global_position + Vector2(0, -80) - from
	var count := 3 + darkened
	AudioBed.play_at("chor_shard", from)
	for i in count:
		var spread := (float(i) - float(count - 1) * 0.5) * 0.2
		var way := aim.rotated(spread)
		var shot := GlassShot.cast(get_parent(), from, from + way, false)
		shot.life = 2.6
		shot.velocity = way.normalized() * (400.0 + float(darkened) * 40.0)

func _call_gull() -> void:
	release = 1.0
	var gull := MaskGull.new()
	gull.position = position + Vector2(-face * 200.0, -120.0)
	get_parent().add_child(gull)
	gull.home = position + Vector2(face * 420.0, 160.0)
	gull.state = "rise"
	gull.cool = 2.2
	gulls.append(gull)
	Fx.burst(get_parent(), gull.global_position, 200.0, Color(0.9, 1.5, 1.4))
