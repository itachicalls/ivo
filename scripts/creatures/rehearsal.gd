class_name Rehearsal
extends Node2D

## The Ivo who was allowed a mouth. It says the line and then it strikes.
## Glass Parry — the lantern still lit, the cloak still up — breaks the scene.

const TALL := 280.0

var broken := false
var timer := 1.4
var state := "wait"
var sprite: Sprite2D

func _ready() -> void:
	add_to_group("foe")
	add_to_group("talkable")
	z_index = 6
	sprite = Sprite2D.new()
	if ResourceLoader.exists(Art.REHEARSAL):
		sprite.texture = load(Art.REHEARSAL)
		var s := TALL / sprite.texture.get_height()
		sprite.scale = Vector2(s, s)
		sprite.centered = false
		sprite.offset = Vector2(-sprite.texture.get_width() * 0.42, -sprite.texture.get_height())
	sprite.material = Art.unshaded()
	add_child(sprite)

func tall() -> float:
	return TALL

func speak() -> void:
	if broken or Game.speech == null:
		return
	Game.speech.play(global_position + Vector2(0, -TALL - 40.0), PackedStringArray([
		"Say it.",
		"The name is already in your mouth.",
		"She was afraid you would.",
	]))

func strike_now() -> void:
	if broken:
		return
	state = "strike"
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	if keeper and keeper.has_method("hurt_from"):
		keeper.call("hurt_from", global_position)
		if keeper.get("parry_landed"):
			_break_scene()

func _break_scene() -> void:
	if broken:
		return
	broken = true
	state = "fold"
	Game.set_flag("parry")
	AudioBed.play_at("glass_fall", global_position)
	Fx.shards(get_parent(), global_position + Vector2(0, -140), 12, Color(0.9, 0.85, 1.0))
	Fx.ring(get_parent(), global_position + Vector2(0, -140), 280.0, Color(1.2, 0.9, 0.6, 0.8), 0.6)
	if sprite:
		sprite.modulate = Color(0.7, 0.65, 0.75, 0.45)

func _face_keeper() -> void:
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if body == null or sprite == null or sprite.texture == null:
		return
	var side := body.global_position.x - global_position.x
	if absf(side) < 16.0:
		return
	var s := absf(sprite.scale.y)
	sprite.scale.x = s * signf(side)

func _process(delta: float) -> void:
	_face_keeper()
	if broken:
		return
	timer -= delta
	if state == "wait" and timer <= 0.0:
		state = "wind"
		timer = 0.45
		AudioBed.play_at("pear_groan", global_position, -2.0, 1.4)
	elif state == "wind" and timer <= 0.0:
		strike_now()
		timer = 2.2
		state = "wait"
