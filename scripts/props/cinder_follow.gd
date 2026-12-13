class_name CinderFollow
extends Node2D

const TALL := 124.0

var sprite: Sprite2D
var moth: Sprite2D
var t := 0.0
var base := 1.0
var pending := ""
var said_flag := ""
var face := 1.0
var light: PointLight2D
var emerging := false
var arrival := 0.0
var mark := Vector2.ZERO

func _ready() -> void:
	add_to_group("talkable")
	z_index = 9
	sprite = Sprite2D.new()
	if ResourceLoader.exists(Art.CINDER):
		var tex: Texture2D = load(Art.CINDER)
		sprite.texture = tex
		base = TALL / tex.get_height()
		sprite.scale = Vector2(base, base)
		sprite.centered = false
		sprite.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
		sprite.material = Art.unshaded()
	add_child(sprite)
	light = PointLight2D.new()
	light.color = Color("ff8a4a")
	light.energy = 0.5
	light.position = Vector2(0, -70)
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 1.2
	add_child(light)
	if ResourceLoader.exists(Art.MOTH_SMALL):
		moth = Sprite2D.new()
		moth.texture = load(Art.MOTH_SMALL)
		moth.scale = Vector2(0.22, 0.22)
		moth.position = Vector2(0, -TALL - 28.0)
		moth.modulate = Color(1.3, 1.15, 1.0, 0.0)
		moth.material = Art.unshaded()
		add_child(moth)

func ready_to_speak() -> bool:
	return visible and pending != ""

func emerge(at: Vector2) -> void:
	mark = at
	global_position = at
	face = -1.0
	arrival = 0.0
	emerging = true
	modulate.a = 0.0

func _process(delta: float) -> void:
	var follow: bool = bool(Game.flags.get("cinder_following", false))
	visible = follow and not Game.revising
	if not follow:
		pending = ""
		emerging = false
		return
	var body := get_tree().get_first_node_in_group("player") as Ivo
	if body == null:
		return
	t += delta
	var goal := body.global_position + Vector2(-92.0 * body.facing, 0)
	if emerging and (not Game.staged or Game.room != "pear"):
		emerging = false
	if emerging:
		arrival += delta
		var reveal := smoothstep(0.18, 1.52, arrival)
		goal = mark + Vector2(115.0 * reveal, -64.0 * sin(reveal * PI))
		modulate.a = smoothstep(0.0, 0.9, arrival)
		light.energy = 0.5 * modulate.a + 0.45 * sin(reveal * PI)
	else:
		modulate.a = 1.0
		light.energy = 0.6 * LightSeed.heartbeat()
	var before := global_position.x
	global_position = global_position.lerp(goal, 1.0 - exp(-3.0 * delta))
	var pace := absf(global_position.x - before) / maxf(delta, 0.0001)
	var hop := absf(sin(t * 9.0)) * minf(pace * 0.05, 12.0)
	sprite.position.y = 4.0 - hop
	sprite.rotation = sin(t * 3.1) * 0.05 + clampf((global_position.x - before) * 0.02, -0.14, 0.14)
	var flicker := 0.86 + sin(t * 14.0) * 0.07 + sin(t * 27.0) * 0.05
	sprite.modulate = Color(1.25, 0.8 + flicker * 0.25, 0.55, 1.0)
	var side := body.global_position.x - global_position.x
	var want := signf(side) if absf(side) > 10.0 else face
	face = move_toward(face, want, delta * 10.0)
	if absf(face) < 0.08:
		face = 0.08 * want
	sprite.scale = Vector2(base * face, base * (1.0 + sin(t * 6.0) * 0.03))
	_consider(body)
	if moth:
		var shown := 1.0 if ready_to_speak() else 0.0
		moth.modulate.a = lerpf(moth.modulate.a, shown, 1.0 - exp(-6.0 * delta))
		moth.position = Vector2(sin(t * 2.3) * 10.0, -TALL - 28.0 + sin(t * 3.7) * 5.0)
		moth.scale = Vector2(0.22 * signf(cos(t * 2.3) + 0.001), 0.22 * (0.25 + 0.75 * absf(sin(t * 26.0))))

# She keeps pace in silence. Three times on the walk home she has one line,
# and the moth only comes down for that line.
func _consider(body: Node2D) -> void:
	if pending != "" or Game.talking:
		return
	var x := body.global_position.x
	match Game.room:
		"pear":
			if x < 1100.0:
				_offer("cinder_said_close", "*Don't close me.")
		"bridge":
			if x > 1500.0 and x < 3600.0:
				_offer("cinder_said_light", "*The light you left is walking.")
		"descent":
			if x < 1700.0:
				_offer("cinder_said_story", "*You smell like the story.")
		# Past the hall she has one thing to say in each country, and says it once.
		"ink":
			if x > 700.0 and x < 1400.0:
				_offer("cinder_said_ink", "*She read to me from this. She always stopped before the end.")
		"ribs":
			if x > 1150.0 and x < 1900.0:
				_offer("cinder_said_ribs", "*It is warm in here. Like being held too hard.")
		"salt":
			if x > 3000.0 and x < 3500.0:
				_offer("cinder_said_salt", "*That one has your face. It does not have your quiet.")
		"nursery":
			if x > 3250.0 and x < 3700.0:
				_offer("cinder_said_nursery", "*They look like me. Nobody finished them.")
		"canopy":
			if x > 400.0 and x < 1100.0 and body.global_position.y > 2900.0:
				_offer("cinder_said_canopy", "*If you say it, will I still be here?")

func _offer(flag: String, line: String) -> void:
	if Game.flags.get(flag, false):
		return
	said_flag = flag
	pending = line

func speak() -> void:
	if Game.talking or Game.speech == null or not ready_to_speak():
		return
	var line := pending
	pending = ""
	if said_flag != "":
		Game.set_flag(said_flag)
		said_flag = ""
	Game.speech.play(global_position + Vector2(0, -TALL - 80.0), PackedStringArray([line]))
