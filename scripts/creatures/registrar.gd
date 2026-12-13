class_name Registrar
extends Node2D

## The Filing, given one body. It reads the hall with one lamp, and whatever moves like
## a sentence under that lamp is stamped. It is never struck. Three seals hold its record
## shut; when the last one opens, it has nothing left to file anyone under.
## The painting faces left, over its lectern.

signal folded_now

const TALL := 620.0
## Where the lamp sits, from the feet, in the painting at this height.
const EYE := Vector2(-91.0, -565.0)
const POOL := 132.0

var sweep_from := 0.0
var sweep_to := 0.0
var floor_y := 0.0
var gaze_x := 0.0
var gaze_dir := -1.0
var state := "sweep"
var timer := 0.0
var rest := 0.0
var folded := false
var seals_left := 3
var by_light := 0
var stamp_x := 0.0
var t := 0.0
var lurch := 0.0

var sprite: PaintRig.Plate
var nod := Vector2.ZERO
var mat: ShaderMaterial
var cone: Sprite2D
var pool: Sprite2D
var pool_light: PointLight2D
var eye_light: PointLight2D
var stamp: Sprite2D
var stamp_tall := 300.0

func _ready() -> void:
	z_index = 3
	floor_y = position.y
	gaze_x = sweep_to
	sprite = PaintRig.Plate.new(Art.REGISTRAR, TALL, PaintRig.Plate.Cut.COAT)
	mat = sprite.mat
	mat.set_shader_parameter("hand", Vector4(0.44, 0.36, -0.19, 0.21))
	add_child(sprite)
	eye_light = PointLight2D.new()
	eye_light.color = Color("ffd98a")
	eye_light.energy = 0.9
	eye_light.position = EYE
	if ResourceLoader.exists(Art.COOKIE):
		eye_light.texture = load(Art.COOKIE)
		eye_light.texture_scale = 0.5
	add_child(eye_light)
	cone = Sprite2D.new()
	if ResourceLoader.exists(Art.BEAM):
		cone.texture = load(Art.BEAM)
		cone.offset = Vector2(cone.texture.get_width() * 0.42, 0)
	cone.material = Art.unshaded(true)
	cone.position = EYE
	cone.z_index = 7
	add_child(cone)
	pool = Sprite2D.new()
	if ResourceLoader.exists(Art.COOKIE):
		pool.texture = load(Art.COOKIE)
		var ps := POOL * 2.6 / pool.texture.get_width()
		pool.scale = Vector2(ps, ps * 0.2)
	pool.material = Art.unshaded(true)
	pool.z_index = 7
	add_child(pool)
	pool_light = PointLight2D.new()
	pool_light.energy = 1.0
	if ResourceLoader.exists(Art.COOKIE):
		pool_light.texture = load(Art.COOKIE)
		pool_light.texture_scale = POOL * 2.4 / 512.0
	add_child(pool_light)
	stamp = Sprite2D.new()
	if ResourceLoader.exists(Art.STAMP):
		stamp.texture = load(Art.STAMP)
		var ss := stamp_tall / stamp.texture.get_height()
		stamp.scale = Vector2(ss, ss)
		stamp.centered = false
		stamp.offset = Vector2(-stamp.texture.get_width() * 0.5, -stamp.texture.get_height())
	stamp.z_index = 9
	stamp.visible = false
	add_child(stamp)
	if bool(Game.flags.get("registrar", false)):
		_rest_folded()

## Each seal tells the Registrar when it opens.
func bind(seal: WaxSeal) -> void:
	seal.opened.connect(_seal_opened)

func _seal_opened(light: bool) -> void:
	seals_left -= 1
	if light:
		by_light += 1
	lurch = 0.5
	if seals_left <= 0:
		fold()

## The lamp is on the keeper, and the keeper is something it can read.
func reads(keeper: Node2D) -> bool:
	if keeper == null or folded:
		return false
	if absf(keeper.global_position.x - gaze_x) > POOL:
		return false
	if keeper.global_position.y < floor_y - 300.0 or keeper.global_position.y > floor_y + 60.0:
		return false
	if keeper.has_method("is_quiet") and bool(keeper.call("is_quiet")):
		return false
	return true

func fold() -> void:
	if folded:
		return
	folded = true
	state = "folded"
	Game.set_flag("registrar")
	if by_light >= 2:
		Game.tend()
	else:
		Game.fell()
	Game._grant(6)
	AudioBed.play_at("gate", global_position)
	AudioBed.play_at("bell", global_position, -3.0, 0.6)
	Game.add_trauma(0.4)
	Fx.ring(get_parent(), global_position + Vector2(0, -TALL * 0.5), 620.0, Color(1.3, 0.9, 0.6, 0.8), 0.9)
	Fx.moths(get_parent(), global_position + EYE, 10, Color(1.4, 1.1, 0.8))
	stamp.visible = false
	folded_now.emit()

func _rest_folded() -> void:
	folded = true
	state = "folded"
	seals_left = 0
	rest = 1.0

func _stamp_down() -> void:
	AudioBed.play_at("clang", Vector2(stamp_x, floor_y), 2.0, 0.6)
	AudioBed.play_at("land", Vector2(stamp_x, floor_y), 4.0, 0.7)
	Game.add_trauma(0.45)
	Fx.ring(get_parent(), Vector2(stamp_x, floor_y - 6.0), 380.0, Color(1.5, 0.6, 0.6, 0.85), 0.5)
	Art.sparks(get_parent(), Vector2(stamp_x, floor_y - 10.0), 14, Color(1.6, 0.6, 0.55), 280.0, 0.6)
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	if keeper == null or not keeper.has_method("hurt_from"):
		return
	if absf(keeper.global_position.x - stamp_x) < 92.0 and keeper.global_position.y > floor_y - 190.0:
		keeper.call("hurt_from", Vector2(stamp_x, floor_y - 120.0))

func _physics_process(delta: float) -> void:
	t += delta
	lurch = maxf(0.0, lurch - delta)
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	if folded:
		rest = minf(1.0, rest + delta * 0.8)
	elif Game.talking or Game.revising:
		if Game.staged and Game.director and Game.director.mode == "reveal":
			# The first reading runs over the wax, never over the keeper.
			gaze_x = move_toward(gaze_x, 4760.0 if Game.director.shot_i == 0 else 5500.0, 620.0 * delta)
			gaze_dir = -1.0
	else:
		match state:
			"sweep":
				# Each seal that opens leaves it less to read, and it reads faster.
				gaze_x += gaze_dir * (170.0 + 55.0 * float(3 - seals_left)) * delta
				if gaze_x <= sweep_from:
					gaze_x = sweep_from
					gaze_dir = 1.0
					state = "dwell"
					timer = 0.7
				elif gaze_x >= sweep_to:
					gaze_x = sweep_to
					gaze_dir = -1.0
					state = "dwell"
					timer = 0.7
				if reads(keeper):
					_notice(keeper)
			"dwell":
				timer -= delta
				if reads(keeper):
					_notice(keeper)
				elif timer <= 0.0:
					state = "sweep"
			"notice":
				# The lamp stays on him for as long as he can still be read.
				timer -= delta
				if keeper:
					gaze_x = move_toward(gaze_x, clampf(keeper.global_position.x, sweep_from, sweep_to), 420.0 * delta)
				if timer <= 0.0:
					state = "stamp"
					timer = 0.26
					stamp_x = gaze_x
					stamp.visible = true
					lurch = 0.4
					AudioBed.play_at("mantis_swing", global_position, 0.0, 0.6)
			"stamp":
				timer -= delta
				if timer <= 0.0:
					_stamp_down()
					state = "lift"
					timer = 1.1
			"lift":
				timer -= delta
				if timer <= 0.0:
					stamp.visible = false
					state = "sweep"
	_show(delta)

func _notice(keeper: Node2D) -> void:
	state = "notice"
	timer = 0.62
	AudioBed.play_at("pear_groan", global_position, -3.0, 1.5)
	Fx.ring(get_parent(), Vector2(keeper.global_position.x, floor_y - 8.0), 300.0, Color(1.5, 0.5, 0.55, 0.8), 0.6)

func _show(delta: float) -> void:
	var angry := state == "notice" or state == "stamp" or state == "lift"
	var tint := Color(1.6, 0.55, 0.6) if angry else Color(1.5, 1.2, 0.7)
	var lit := 1.0 - rest
	# The head follows the lamp, and the whole figure bows once it has nothing to read.
	var lean := clampf((gaze_x - global_position.x + 600.0) / 1400.0, -0.5, 0.5) * 0.07
	var focus := smoothstep(0, 0.56, 0.62 - timer) if state == "notice" else 0.0
	var impact := smoothstep(0.78, 1.1, timer) if state == "lift" else 0.0
	var knock := sin(lurch * 16) * lurch
	var read := Vector2(lean * 530 - focus * 17 + knock * 32, sin(t * 1.3) * 5 - focus * 14 + impact * 23)
	nod = nod.lerp(read.lerp(Vector2(-29, 58), rest), 1.0 - exp(-12 * delta))
	var wrist := Vector2(8 * knock, -14 * focus + 11 * impact)
	sprite.bend(nod, wrist, Vector2.ZERO, Vector2(sin(t * 1.1) * 6 * lit + 15 * knock, 0))
	sprite.modulate = Color.WHITE.lerp(Color(0.7, 0.66, 0.78), rest)
	if mat:
		mat.set_shader_parameter("ember", Vector3(0.16, 0.03, 0.05) if angry and not folded else Vector3.ZERO)
	var eye := global_position + EYE + nod
	var foot := Vector2(gaze_x, floor_y - 10.0)
	var reach := foot - eye
	eye_light.position = EYE + nod
	eye_light.color = Color(tint.r, tint.g, tint.b).clamp()
	eye_light.energy = (0.9 + sin(t * 9.0) * 0.06) * lit
	cone.visible = lit > 0.02 and cone.texture != null
	if cone.visible:
		cone.position = eye_light.position
		cone.rotation = reach.angle()
		cone.scale = Vector2(reach.length() / (cone.texture.get_width() * 0.92), 0.5)
		cone.modulate = Color(tint.r, tint.g, tint.b, 0.3 * lit)
	pool.visible = lit > 0.02
	pool.global_position = foot + Vector2(0, 8.0)
	pool.modulate = Color(tint.r, tint.g, tint.b, 0.55 * lit)
	pool_light.global_position = foot + Vector2(0, -40.0)
	pool_light.color = Color(tint.r, tint.g, tint.b).clamp()
	pool_light.energy = 1.0 * lit
	if stamp.visible:
		var squash := impact * sin((1.1 - timer) * 29) * 0.075
		if stamp.texture:
			stamp.scale = Vector2(1.0 + squash, 1.0 - squash) * (stamp_tall / stamp.texture.get_height())
		var high := floor_y - 900.0
		var y := floor_y
		if state == "stamp":
			var u := 1.0 - clampf(timer / 0.26, 0.0, 1.0)
			y = lerpf(high, floor_y, u * u)
		elif state == "lift":
			var up := 1.0 - clampf(timer / 1.1, 0.0, 1.0)
			y = lerpf(floor_y, high, smoothstep(0.35, 1.0, up))
		stamp.global_position = Vector2(stamp_x, y + 6.0)
