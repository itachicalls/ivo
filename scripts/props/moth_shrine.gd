class_name MothShrine
extends Node2D

# Three moths asleep over a stone. Spoken to, they go into the cloak.

var moths: Array[Sprite2D] = []
var given := false
var t := 0.0
var prompt := 0.0
var light: PointLight2D

func _ready() -> void:
	add_to_group("talkable")
	z_index = 6
	given = Game.moth_burst
	if ResourceLoader.exists(Art.PEDESTAL):
		var stone := Sprite2D.new()
		var tex: Texture2D = load(Art.PEDESTAL)
		stone.texture = tex
		var s := 96.0 / tex.get_height()
		stone.scale = Vector2(s, s)
		stone.centered = false
		stone.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
		stone.position = Vector2(0, 8)
		stone.modulate = Color(0.62, 0.6, 0.8)
		add_child(stone)
	light = PointLight2D.new()
	light.color = Color("d8c2ff")
	light.energy = 0.0 if given else 0.7
	light.position = Vector2(0, -150)
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 1.3
	add_child(light)
	if given or not ResourceLoader.exists(Art.MOTH_SMALL):
		return
	for i in 3:
		var moth := Sprite2D.new()
		moth.texture = load(Art.MOTH_SMALL)
		moth.material = Art.unshaded()
		moth.modulate = Color(1.3, 1.15, 1.25)
		add_child(moth)
		moths.append(moth)

func _process(delta: float) -> void:
	t += delta
	for i in moths.size():
		var moth := moths[i]
		if moth.has_meta("leaving"):
			continue
		var k := float(i)
		var at := Vector2(cos(t * (0.8 + k * 0.3) + k * 2.1) * (34.0 + k * 10.0), -150.0 + sin(t * (1.2 + k * 0.2) + k) * 22.0)
		var way := signf(at.x - moth.position.x)
		moth.position = at
		moth.scale = Vector2(0.3 * (way if way != 0.0 else 1.0), 0.3 * (0.25 + 0.75 * absf(sin(t * 24.0 + k))))
	if not given:
		light.energy = 0.6 + sin(t * 2.0) * 0.12
	else:
		light.energy = maxf(0.0, light.energy - delta * 0.6)

func speak() -> void:
	if Game.talking or Game.speech == null:
		return
	var at := global_position + Vector2(0, -260)
	if Game.moth_burst:
		Game.speech.play(at, PackedStringArray(["They are already in the cloak."]))
		return
	given = true
	Game.moth_burst = true
	Game.set_flag("moth_burst")
	AudioBed.play("burst")
	AudioBed.play("flutter", 4.0)
	Fx.ring(get_parent(), global_position + Vector2(0, -150), 300.0, Color(1.4, 1.2, 1.8, 0.9), 0.7)
	var body := get_tree().get_first_node_in_group("player") as Node2D
	for moth in moths:
		moth.set_meta("leaving", true)
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		var goal := Vector2(0, -90)
		if body:
			goal = to_local(body.global_position + Vector2(0, -90))
		tw.tween_property(moth, "position", goal, 0.55)
		tw.tween_callback(moth.queue_free)
	moths.clear()
	Art.sparks(get_parent(), global_position + Vector2(0, -150), 16, Color(1.4, 1.2, 1.8), 220.0, 0.8)
	Game.speech.play(at, PackedStringArray(["They go into the cloak. The air will hold you a second time."]))
