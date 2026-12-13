class_name DraftDaughter
extends Node2D

## An earlier daughter, more mouth than body. She is the boss and the sibling.
## She wails, and the wail pushes. She reaches, and what she reaches for is the glow.
## A reach turned aside by the cloak leaves her winded, and that is when light can be
## held on her long enough. She can also be struck down, and the room remembers which.
## The painting faces right.

signal settled(kept: bool)

const TALL := 300.0
const LINES: Array[String] = [
	"Why was she allowed to finish?",
	"There is no answer that will do.",
	"Leave me the road. I will stand where I choose.",
]

var home := 0.0
var span := 520.0
var hp := 12
var state := "sulk"
var timer := 1.2
var calm := 0.0
var held := 0.0
var flash := 0.0
var done := false
var kept := false
var face := -1.0
var dash_from := 0.0
var dash_to := 0.0
var turn := 0
var t := 0.0
var hand := Vector2.ZERO
var settling := 0.0
var swell := 0.0
var tall := TALL
var sprite: PaintRig.Plate
var mat: ShaderMaterial
var glow: PointLight2D
var moth: Sprite2D

func _ready() -> void:
	z_index = 6
	home = position.x
	Art.contact(self, 132.0)
	sprite = PaintRig.Plate.new(Art.DRAFT, TALL, PaintRig.Plate.Cut.COAT, Vector2(0.5, 0.92))
	mat = sprite.mat
	mat.set_shader_parameter("hand", Vector4(0.53, 0.55, 0.25, 0.22))
	add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("f0d0a0")
	glow.energy = 0.3
	glow.position = Vector2(0, -170)
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.8
	add_child(glow)
	if ResourceLoader.exists(Art.MOTH_SMALL):
		moth = Sprite2D.new()
		moth.texture = load(Art.MOTH_SMALL)
		moth.scale = Vector2(0.26, 0.26)
		moth.position = Vector2(0, -TALL - 34.0)
		moth.modulate = Color(1.3, 1.15, 1.0, 0.0)
		moth.material = Art.unshaded()
		add_child(moth)
	if bool(Game.flags.get("draft_done", false)):
		done = true
		settling = 1.0
		kept = bool(Game.flags.get("draft_kept", false))
		state = "still" if kept else "gone"
		if kept:
			add_to_group("talkable")
		else:
			_smudge()
	else:
		add_to_group("foe")
		add_to_group("hittable")
		add_to_group("beamed")

func hit_center() -> Vector2:
	return global_position + Vector2(0, -TALL * 0.5)

func _keeper() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func ready_to_speak() -> bool:
	return done and kept

func speak() -> void:
	if not ready_to_speak() or Game.talking or Game.speech == null:
		return
	if not bool(Game.flags.get("cinder_kind", false)):
		Game.set_flag("cinder_kind")
	Game.speech.play(global_position + Vector2(0, -TALL - 90.0), PackedStringArray(LINES))

func receive_beam(delta: float) -> void:
	if done:
		return
	held = 0.25
	# Light reaches her at any time. It only stays on her while she has no breath to push it off.
	var rate := 0.62 if state == "winded" else 0.1
	calm = minf(1.0, calm + delta * rate)
	if calm >= 1.0:
		_settle(true)

func receive_hit(from: Vector2, power: int = 1) -> void:
	if done or power <= 0:
		return
	hp -= power * (2 if state == "winded" else 1)
	flash = 1.0
	position.x = clampf(position.x + signf(global_position.x - from.x) * 14.0, home - span, home + span)
	AudioBed.play_at("wick_hurt", global_position, 0.0, 0.7)
	if hp <= 0:
		_settle(false)

func _settle(by_light: bool) -> void:
	if done:
		return
	done = true
	kept = by_light
	remove_from_group("foe")
	remove_from_group("hittable")
	remove_from_group("beamed")
	Game.set_flag("draft_done")
	Game._grant(8)
	Game.add_trauma(0.3)
	if by_light:
		state = "still"
		Game.set_flag("draft_kept")
		Game.tend()
		add_to_group("talkable")
		AudioBed.play_at("calm", global_position)
		AudioBed.play_at("flower", global_position)
		Fx.ring(get_parent(), hit_center(), 460.0, Color(1.4, 1.2, 0.8, 0.85), 0.8)
		Fx.moths(get_parent(), hit_center(), 10, Color(1.4, 1.25, 0.95))
	else:
		state = "gone"
		Game.fell()
		AudioBed.play_at("glass_fall", global_position)
		Fx.shards(get_parent(), hit_center(), 14, Color(0.8, 0.78, 0.9))
		Fx.ring(get_parent(), hit_center(), 380.0, Color(0.8, 0.75, 1.0, 0.7), 0.7)
		_smudge()
		if Game.speech != null and not Game.talking:
			Game.speech.play(global_position + Vector2(0, -220.0), PackedStringArray(["#A smudge of graphite where she stood. It is still warm."]), Callable(), 3.6)
	settled.emit(by_light)

func _smudge() -> void:
	if sprite:
		sprite.modulate = Color(0.5, 0.5, 0.6, 0.22)
	if glow:
		glow.energy = 0.05

func _wail(keeper: Node2D) -> void:
	# The wail is wind. A cloak held up sheds most of it.
	var away := signf(keeper.global_position.x - global_position.x)
	if away == 0.0:
		away = face
	var near := absf(keeper.global_position.x - global_position.x)
	if near < 900.0 and keeper.get("wind") != null:
		keeper.set("wind", away * 480.0 * clampf(1.15 - near / 1100.0, 0.35, 1.0))

func _process(delta: float) -> void:
	t += delta
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 3.5)
	var keeper := _keeper()
	if not done and held <= 0.0:
		calm = maxf(0.0, calm - delta * 0.05)
	if keeper and state != "dash":
		var side := keeper.global_position.x - global_position.x
		if absf(side) > 14.0:
			face = signf(side)
	var mouth := 0.0
	if Game.staged and Game.director:
		mouth = -0.58 * Game.director.performance(1)
	if not done and keeper and not Game.talking and not Game.revising:
		var far := absf(keeper.global_position.x - global_position.x)
		if state == "sulk":
			if far < 700.0:
				timer -= delta
				if timer <= 0.0:
					_next(keeper)
		else:
			timer -= delta
			match state:
				"inhale":
					mouth = -0.5
					if timer <= 0.0:
						state = "wail"
						timer = 1.5
						AudioBed.play_at("chor_cry", global_position, 0.0, 1.35)
						Game.add_trauma(0.2)
				"wail":
					mouth = 1.0
					_wail(keeper)
					if int(t * 12.0) % 3 == 0:
						Art.sparks(get_parent(), hit_center() + Vector2(face * 60.0, -30.0), 2, Color(1.2, 1.1, 1.4, 0.7), 420.0, 0.5)
					if timer <= 0.0:
						state = "sulk"
						timer = 1.3
				"reach":
					mouth = 0.4
					if timer <= 0.0:
						state = "dash"
						timer = 0.3
						dash_from = position.x
						dash_to = clampf(keeper.global_position.x - face * 40.0, home - span, home + span)
						AudioBed.play_at("wick_pounce", global_position, 2.0, 0.7)
				"dash":
					var u := 1.0 - clampf(timer / 0.3, 0.0, 1.0)
					position.x = lerpf(dash_from, dash_to, 1.0 - pow(1.0 - u, 2.0))
					if timer <= 0.0:
						_grab(keeper)
				"winded":
					mouth = -0.3
					if timer <= 0.0:
						state = "sulk"
						timer = 0.8
	_show(delta, mouth)

func _next(keeper: Node2D) -> void:
	turn += 1
	if turn % 3 == 0:
		state = "inhale"
		timer = 0.8
		AudioBed.play_at("pear_groan", global_position, -2.0, 1.7)
	else:
		state = "reach"
		timer = 0.55
		AudioBed.play_at("wick_voice", global_position, 5.0, 0.6)
	if keeper:
		Fx.ring(get_parent(), hit_center(), 240.0, Color(1.3, 1.0, 1.4, 0.7), 0.4)

func _grab(keeper: Node2D) -> void:
	var close := absf(keeper.global_position.x - global_position.x) < 120.0 and absf(keeper.global_position.y - global_position.y) < 170.0
	if not close or not keeper.has_method("hurt_from"):
		state = "sulk"
		timer = 0.9
		return
	var before := Game.health
	var guarded := bool(keeper.get("guarding"))
	keeper.call("hurt_from", global_position)
	if guarded and Game.health == before:
		# The cloak turned her hand. For a breath she has nothing to push with.
		state = "winded"
		timer = 2.6
		flash = 0.6
		AudioBed.play_at("beetle_flip", global_position, 0.0, 1.2)
		return
	if Game.health < before:
		# What she reached for, she took.
		Game.soot = 0.0
		Game.note_soot()
		Fx.moths(get_parent(), keeper.global_position + Vector2(0, -90), 5, Color(1.4, 1.2, 0.8))
	state = "sulk"
	timer = 1.1

func _show(delta: float, mouth: float) -> void:
	swell = lerpf(swell, mouth, 1.0 - exp(-10.0 * delta))
	if done:
		settling = minf(1.0, settling + delta * 1.45)
	if sprite:
		var fade := smoothstep(0, 1, settling) if done and not kept else 0.0
		var wide := 1.0 + swell * 0.14
		var high := 1.0 - swell * 0.08 + sin(t * 2.0) * 0.012 * (1 - fade)
		if state == "winded":
			high = 0.9 + sin(t * 9.0) * 0.02
		if fade < 1:
			sprite.scale.x = sprite.facing(face, delta, 0.18) * wide
		sprite.scale.y = high - 0.26 * fade
		var lean := 0.0
		var reach := Vector2(2 * sin(t * 2.8), 0)
		var hem := sin(t * 2.3) * 2
		match state:
			"inhale":
				lean = -0.16 * smoothstep(0, 0.66, 0.8 - timer)
				reach = Vector2(8, -10)
			"wail":
				lean = 0.12 + sin(t * 40.0) * 0.02
				reach = Vector2(-14, -6 + sin(t * 15) * 4)
				hem = -11 + sin(t * 17) * 4
			"reach":
				lean = -0.1
				reach = Vector2(12, -14) * smoothstep(0, 0.48, 0.55 - timer)
			"dash":
				lean = 0.22
				reach = Vector2(21, -13)
				hem = timer * -52
			"winded":
				lean = -0.2 * smoothstep(0, 0.75, timer)
				reach.y = 8 + 5 * sin(t * 9)
			"still":
				lean = 0.06 * sin(settling * PI)
		hand = hand.lerp(reach, 1.0 - exp(-16 * delta))
		var chin := Vector2(9 * swell - flash * 12, 8 * calm + 18 * fade - 5 * swell)
		sprite.bend(chin, hand * (1 - fade), Vector2(hem, 0) * (1 - fade), Vector2(hem * 0.5, 0) * (1 - fade))
		sprite.rotation = lerpf(sprite.rotation, (lean - flash * 0.18) * face, 1.0 - exp(-9.0 * delta))
		if not done:
			sprite.modulate = Color.WHITE.lerp(Color(1.25, 1.15, 0.9), calm)
		elif kept:
			sprite.modulate = sprite.modulate.lerp(Color(1.12, 1.06, 0.96), 1.0 - exp(-2.0 * delta))
	if mat:
		mat.set_shader_parameter("flash", flash)
		mat.set_shader_parameter("ember", Vector3(0.25, 0.2, 0.08) * calm if not done else (Vector3(0.12, 0.1, 0.04) if kept else Vector3.ZERO))
	if glow and (not done or kept):
		glow.energy = lerpf(glow.energy, 0.3 + calm * 0.8 + (0.5 if state == "wail" else 0.0), 0.1)
	if moth:
		var keeper := _keeper()
		var near := false
		if keeper and ready_to_speak() and not Game.talking:
			near = absf(keeper.global_position.x - global_position.x) + absf(keeper.global_position.y - global_position.y) * 0.5 < 150.0
		moth.modulate.a = lerpf(moth.modulate.a, 1.0 if near else 0.0, 1.0 - exp(-5.0 * delta))
		moth.position = Vector2(sin(t * 2.3) * 10.0, -TALL - 34.0 + sin(t * 3.7) * 6.0)
		moth.scale = Vector2(0.26 * signf(cos(t * 2.3) + 0.001), 0.26 * (0.25 + 0.75 * absf(sin(t * 26.0))))
