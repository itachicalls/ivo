class_name Rehearsal
extends Node2D

## The Ivo who was allowed a mouth. It says the line, and then it strikes with it.
## Glass Parry — the lantern still lit, the cloak still up — catches the line in the glass.
## Three caught lines and there is no scene left to stage. It can also simply be broken.

const TALL := 280.0
const LINES: Array[String] = ["Say it.", "The name is already in your mouth.", "She was afraid you would."]
## How many lines must be caught before the scene has nothing left to say.
const CATCHES := 3

var broken := false
var hp := 9
var catches := 0
var timer := 1.4
var state := "wait"
var pose := 0.0
var flash := 0.0
var t := 0.0
var line_i := 0
var home := 0.0
var span := 620.0
var lunge_from := 0.0
var lunge_to := 0.0
var face := -1.0
var sprite: PaintRig.Plate
var hand := Vector2.ZERO
var last_mark := 0.0
var bow := 0.0
var mat: ShaderMaterial
var glow: PointLight2D

func _ready() -> void:
	add_to_group("foe")
	add_to_group("hittable")
	z_index = 6
	home = position.x
	last_mark = home
	sprite = PaintRig.Plate.new(Art.REHEARSAL, TALL, PaintRig.Plate.Cut.COAT, Vector2(0.42, 0.97))
	mat = sprite.mat
	mat.set_shader_parameter("hand", Vector4(0.28, 0.62, 0.22, 0.34))
	add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("7ee0d0")
	glow.energy = 0.45
	glow.position = Vector2(-70, -150)
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.7
	add_child(glow)
	if bool(Game.flags.get("parry", false)):
		_rest_broken()

func tall() -> float:
	return TALL

func hit_center() -> Vector2:
	return global_position + Vector2(0, -150)

func _keeper() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func receive_hit(from: Vector2, power: int = 1) -> void:
	if broken or power <= 0:
		return
	# A scene that has just had its line caught has no guard up.
	var open := state == "stagger" or state == "recover"
	hp -= power * (2 if open else 1)
	pose = 0.34
	flash = 1.0
	position.x = clampf(position.x + signf(global_position.x - from.x) * 16.0, home - span, home + span)
	AudioBed.play_at("wick_hurt", global_position, -1.0, 1.25)
	if hp <= 0:
		_break_scene(false)

## Says the next line of the script into the air. It does not wait to be asked.
func speak() -> void:
	if broken or Game.speech == null or Game.talking:
		return
	var voice := Game.speech as Speech
	if voice and voice.active and voice.hint_left <= 0.0:
		return
	Game.speech.play(global_position + Vector2(0, -TALL - 70.0), PackedStringArray([LINES[line_i % LINES.size()]]), Callable(), 1.5)
	line_i += 1

## The blow itself. A cloak alone turns it. A cloak with the lantern lit behind it catches it.
func strike_now() -> void:
	if broken:
		return
	pose = 0.42
	var keeper := _keeper()
	if keeper == null or not keeper.has_method("hurt_from"):
		return
	keeper.call("hurt_from", global_position)
	if bool(keeper.get("parry_landed")):
		keeper.set("parry_landed", false)
		_caught()

func _caught() -> void:
	catches += 1
	state = "stagger"
	timer = 1.5
	flash = 1.0
	Game.add_trauma(0.25)
	AudioBed.play_at("mirror", global_position)
	Fx.ring(get_parent(), hit_center(), 320.0, Color(0.7, 1.4, 1.3, 0.85), 0.5)
	Fx.shards(get_parent(), hit_center(), 6, Color(0.8, 1.2, 1.15))
	if catches >= CATCHES:
		_break_scene(true)

func _break_scene(caught: bool = true) -> void:
	if broken:
		return
	broken = true
	state = "fold"
	if not bool(Game.flags.get("parry", false)):
		if caught:
			Game.tend()
		else:
			Game.fell()
		Game._grant(6)
	Game.set_flag("parry")
	Game.add_trauma(0.4)
	AudioBed.play_at("glass_fall", global_position)
	Fx.shards(get_parent(), global_position + Vector2(0, -140), 14, Color(0.9, 0.85, 1.0))
	Fx.ring(get_parent(), global_position + Vector2(0, -140), 420.0, Color(1.2, 0.9, 0.6, 0.8), 0.7)
	Fx.moths(get_parent(), global_position + Vector2(0, -160), 8, Color(1.3, 1.15, 0.95))
	_dim()
	if Game.speech != null and not Game.talking:
		Game.speech.play(global_position + Vector2(0, -TALL - 70.0), PackedStringArray(["#The scene breaks. The mouth was never yours."]), Callable(), 3.4)

func _rest_broken() -> void:
	broken = true
	bow = 1.0
	state = "fold"
	_dim()

func _dim() -> void:
	if sprite:
		sprite.modulate = Color(0.7, 0.65, 0.75, 0.45)
	if glow:
		glow.energy = 0.08

func _face_keeper() -> void:
	var body := _keeper()
	if body == null:
		return
	var side := body.global_position.x - global_position.x
	if absf(side) >= 16.0:
		face = signf(side)

func _process(delta: float) -> void:
	t += delta
	pose = maxf(0.0, pose - delta)
	flash = maxf(0.0, flash - delta * 3.5)
	if not broken and state != "lunge":
		_face_keeper()
	if sprite and sprite.texture:
		# The lantern sits on the left of the painting, so the mirror points that hand at the keeper.
		sprite.scale.x = sprite.facing(-face, delta, 0.16)
	var winding := state == "wind" or state == "line"
	# Its arm remembers the gesture a beat after Ivo has lowered the lamp.
	var echo: float = Game.director.performance(1) if Game.staged and Game.director else 0.0
	if sprite and mat:
		var step := sprite.step(delta, minf(120, absf(position.x - last_mark) / maxf(delta, 0.001)), 47)
		last_mark = position.x
		var word := sin((0.85 - timer) * 16) if state == "line" else 0.0
		var draw := smoothstep(0, 0.43, 0.5 - timer) if state == "wind" else 0.0
		var swing := smoothstep(0, 0.16, 0.2 - timer) if state == "lunge" else clampf(pose / 0.42, 0, 1)
		var lean := -draw * 0.16 + swing * 0.16 - echo * 0.072 + word * 0.022 - flash * 0.15
		var cue := Vector2(-6 * word + 12 * draw - 22 * swing, -21 * draw - 13 * echo - 6 * swing)
		if state == "stagger":
			lean = (-0.22 + sin(t * 22.0) * 0.03) * smoothstep(0, 0.5, timer)
			cue = Vector2(sin(timer * 15) * timer * 6, 15)
		if broken:
			bow = minf(1.0, bow + delta * 1.55)
			cue = Vector2(6, 18)
		hand = hand.lerp(cue, 1.0 - exp(-21 * delta))
		var head := Vector2(flash * 13 - 12 * bow, word * 5 + 19 * bow + sin(t * 1.9) * 2 * (1 - bow))
		var hem := 6 * step.x + 11 * swing
		sprite.bend(head, hand, Vector2(hem, -absf(step.y) * 6), Vector2(-hem * 0.5, 0))
		sprite.rotation = lerpf(sprite.rotation, lean * face if not broken else 0.2, 1.0 - exp(-12 * delta))
		sprite.scale.y = 1.0 - 0.22 * smoothstep(0, 1, bow)
		mat.set_shader_parameter("ember", Vector3(0.15, 0.35, 0.3) if (pose > 0.0 or winding) and not broken else Vector3.ZERO)
		mat.set_shader_parameter("flash", flash)
	if glow:
		glow.position = sprite.transform * (Vector2(-31, -86) + hand)
		glow.energy = lerpf(glow.energy, 0.12 if broken else (1.1 if winding or pose > 0.0 else 0.45 + echo * 0.65), 0.1)
	if broken or Game.talking or Game.revising:
		return
	var keeper := _keeper()
	if keeper == null:
		return
	var far := absf(keeper.global_position.x - global_position.x)
	# The scene does not begin until someone walks onto the stage.
	if state == "wait" and far > 760.0:
		timer = maxf(timer, 0.8)
		return
	timer -= delta
	match state:
		"wait":
			# Between lines it keeps its distance, the way a rehearsal keeps its mark.
			var want := keeper.global_position.x - face * 250.0
			position.x = move_toward(position.x, clampf(want, home - span, home + span), 120.0 * delta)
			if timer <= 0.0:
				state = "line"
				timer = 0.85
				speak()
		"line":
			if timer <= 0.0:
				state = "wind"
				timer = 0.5
				AudioBed.play_at("pear_groan", global_position, -2.0, 1.4)
		"wind":
			if timer <= 0.0:
				state = "lunge"
				timer = 0.2
				lunge_from = position.x
				lunge_to = clampf(keeper.global_position.x - face * 70.0, home - span, home + span)
				AudioBed.play_at("mantis_swing", global_position, -2.0, 1.2)
		"lunge":
			var u := 1.0 - clampf(timer / 0.2, 0.0, 1.0)
			position.x = lerpf(lunge_from, lunge_to, 1.0 - pow(1.0 - u, 2.0))
			if timer <= 0.0:
				if absf(keeper.global_position.x - global_position.x) < 130.0 and absf(keeper.global_position.y - global_position.y) < 170.0:
					strike_now()
				else:
					pose = 0.42
				if state == "lunge":
					state = "recover"
					timer = 0.95
		"recover":
			if timer <= 0.0:
				state = "wait"
				timer = 1.5 - 0.25 * float(catches)
		"stagger":
			if timer <= 0.0:
				state = "wait"
				timer = 0.9
