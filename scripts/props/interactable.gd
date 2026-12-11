class_name Interactable
extends Node2D

var lines: PackedStringArray = PackedStringArray()
## A sound played when this thing is asked, if it has one ("coat", "letter").
var voice := ""
var source: Callable = Callable()
var after: Callable = Callable()
var bob := true
var frozen := false
## People turn toward the keeper. Objects do not.
var turns := false
var face := 1.0
var tall := 120.0
var moth: Sprite2D
var art: Sprite2D
var art_scale := Vector2.ONE
var t := 0.0
var near_amount := 0.0

func setup(art_path: String, height: float, text: PackedStringArray, sink: float = 6.0) -> void:
	lines = text
	tall = height
	add_to_group("talkable")
	z_index = 6
	t = position.x * 0.01
	if art_path != "" and ResourceLoader.exists(art_path):
		art = Sprite2D.new()
		var tex: Texture2D = load(art_path)
		var normal_path := art_path.get_basename() + "_n.png"
		if ResourceLoader.exists(normal_path):
			var canvas := CanvasTexture.new()
			canvas.diffuse_texture = tex
			canvas.normal_texture = load(normal_path)
			art.texture = canvas
		else:
			art.texture = tex
		var s := height / tex.get_height()
		art_scale = Vector2(s, s)
		art.scale = art_scale
		art.centered = false
		art.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
		art.position = Vector2(0, sink)
		add_child(art)
	if ResourceLoader.exists(Art.MOTH_SMALL):
		moth = Sprite2D.new()
		moth.texture = load(Art.MOTH_SMALL)
		moth.scale = Vector2(0.26, 0.26)
		moth.position = Vector2(0, -height - 34.0)
		moth.modulate = Color(1.3, 1.15, 1.0, 0.0)
		moth.material = Art.unshaded()
		add_child(moth)

func _process(delta: float) -> void:
	t += delta
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if art:
		var breathe := 1.0
		if not frozen:
			breathe = 1.0 + sin(t * 1.7) * 0.014
			if bob:
				art.rotation = sin(t * 0.8) * 0.012
		if turns and body != null:
			var side := body.global_position.x - global_position.x
			if absf(side) > 18.0:
				face = signf(side)
		var sx := art_scale.x * (2.0 - breathe)
		if turns:
			sx = absf(sx) * face
		art.scale = Vector2(sx, art_scale.y * breathe)
	if body == null:
		return
	var reach := absf(global_position.x - body.global_position.x) + absf(global_position.y - body.global_position.y) * 0.5
	var near := reach < 150.0 and visible and not Game.talking
	near_amount = lerpf(near_amount, 1.0 if near else 0.0, 1.0 - exp(-5.0 * delta))
	if moth:
		moth.modulate.a = near_amount
		moth.position = Vector2(sin(t * 2.3) * 10.0, -tall - 34.0 + sin(t * 3.7) * 6.0)
		moth.scale = Vector2(0.26 * signf(cos(t * 2.3) + 0.001), 0.26 * (0.25 + 0.75 * absf(sin(t * 26.0))))

func speak() -> void:
	if Game.talking or Game.speech == null or not visible:
		return
	var text := lines
	if source.is_valid():
		text = source.call()
	if voice != "":
		AudioBed.play_at(voice, global_position)
	Game.speech.play(global_position + Vector2(0, -tall - 90.0), text, _after_line)

func _after_line() -> void:
	if after.is_valid():
		after.call()

func freeze() -> void:
	frozen = true
	bob = false
	if art:
		art.rotation = 0.0
		art.scale = art_scale
