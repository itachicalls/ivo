class_name SongPane
extends Node2D

# One window of the Chorister's song. Each window is a line of the verse,
# lit from behind. It can be listened to. And lantern-light held on it long
# enough puts it out, and that line leaves the song for good.

signal went_dark(pane: SongPane)

const TALL := 330.0
const DARKEN := 1.6

var kind := "lamp"
var line := ""
var art_path := ""
var dark := false
var charge := 0.0
var held := 0.0
var t := 0.0
var locked := false
var tall := TALL
var sprite: Sprite2D
var light: PointLight2D
var moth: Sprite2D
var near_amount := 0.0

func _ready() -> void:
	add_to_group("beamed")
	add_to_group("talkable")
	add_to_group("pane")
	z_index = 2
	t = position.x * 0.01
	sprite = Sprite2D.new()
	if ResourceLoader.exists(art_path):
		sprite.texture = load(art_path)
		var s := TALL / sprite.texture.get_height()
		sprite.scale = Vector2(s, s)
		sprite.centered = false
		sprite.offset = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height())
	sprite.material = Art.unshaded()
	sprite.position = Vector2(0, -8)
	add_child(sprite)
	light = PointLight2D.new()
	light.color = Color("ffd9a0")
	light.energy = 0.7
	light.position = Vector2(0, -TALL * 0.5)
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 1.5
	add_child(light)
	if ResourceLoader.exists(Art.MOTH_SMALL):
		moth = Sprite2D.new()
		moth.texture = load(Art.MOTH_SMALL)
		moth.scale = Vector2(0.26, 0.26)
		moth.modulate = Color(1.3, 1.15, 1.0, 0.0)
		moth.material = Art.unshaded()
		moth.z_index = 6
		add_child(moth)
	if dark:
		_show_dark(true)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -150)

func ready_to_speak() -> bool:
	return not dark

func speak() -> void:
	if Game.talking or Game.speech == null or dark:
		return
	AudioBed.play_at("pane_listen", global_position)
	var lines := PackedStringArray([line])
	if kind == "name" and Game.flags.get("cinder_following", false):
		lines.append("*That one is not mine. It is near mine.")
	Game.speech.play(global_position + Vector2(0, -TALL - 70.0), lines)

func receive_beam(delta: float) -> void:
	if dark or locked or Game.talking:
		return
	held = 0.25
	charge = minf(1.0, charge + delta / DARKEN)
	if charge >= 1.0:
		put_out()

## The line goes out of the song.
func put_out(quiet: bool = false) -> void:
	if dark:
		return
	dark = true
	_show_dark(false)
	if not quiet:
		AudioBed.play_at("pane_dark", global_position)
		Game.add_trauma(0.3)
		Fx.shards(get_parent(), hit_center(), 9, Color(1.3, 1.0, 0.8), 240.0)
		Fx.ring(get_parent(), hit_center(), 360.0, Color(0.7, 0.6, 1.0, 0.8), 0.6)
		went_dark.emit(self)

func _show_dark(at_once: bool) -> void:
	var soot := Color(0.2, 0.19, 0.3)
	if at_once:
		sprite.modulate = soot
		light.energy = 0.0
	else:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sprite, "modulate", soot, 0.8)
		tw.tween_property(light, "energy", 0.0, 0.8)

func _process(delta: float) -> void:
	t += delta
	held = maxf(0.0, held - delta)
	if dark:
		if moth:
			moth.modulate.a = 0.0
		return
	if held <= 0.0:
		charge = maxf(0.0, charge - delta * 0.5)
	# Lit from behind and breathing. As the lantern is held on it, it gutters.
	var gutter := charge * (0.5 + 0.5 * sin(t * 40.0))
	var breath := 1.0 + sin(t * 1.3) * 0.05
	sprite.modulate = Color(1.25, 1.15, 1.05).lerp(Color(0.5, 0.45, 0.6), gutter) * breath
	light.energy = (0.7 + sin(t * 1.3) * 0.08) * (1.0 - gutter * 0.8)
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if moth and body:
		var reach := absf(global_position.x - body.global_position.x) + absf(global_position.y - body.global_position.y) * 0.5
		var near := reach < 150.0 and not Game.talking
		near_amount = lerpf(near_amount, 1.0 if near else 0.0, 1.0 - exp(-5.0 * delta))
		moth.modulate.a = near_amount
		moth.position = Vector2(sin(t * 2.3) * 10.0, -TALL - 30.0 + sin(t * 3.7) * 6.0)
		moth.scale = Vector2(0.26 * signf(cos(t * 2.3) + 0.001), 0.26 * (0.25 + 0.75 * absf(sin(t * 26.0))))
