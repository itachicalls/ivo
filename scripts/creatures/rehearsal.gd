class_name Rehearsal
extends Node2D

## The Ivo who was allowed a mouth. It says the line and then it strikes.
## Glass Parry — the lantern still lit, the cloak still up — breaks the scene.

const TALL := 280.0

var broken := false
var hp := 4
var timer := 1.4
var state := "wait"
var pose := 0.0
var t := 0.0
var sprite: Sprite2D
var mat: ShaderMaterial
var glow: PointLight2D

func _ready() -> void:
	add_to_group("foe")
	add_to_group("hittable")
	add_to_group("talkable")
	z_index = 6
	sprite = Sprite2D.new()
	if ResourceLoader.exists(Art.REHEARSAL):
		sprite.texture = load(Art.REHEARSAL)
		var s := TALL / sprite.texture.get_height()
		sprite.scale = Vector2(s, s)
		sprite.centered = false
		sprite.offset = Vector2(-sprite.texture.get_width() * 0.42, -sprite.texture.get_height())
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/hem.gdshader")
	mat.set_shader_parameter("hem", 0.5)
	sprite.material = mat
	add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("7ee0d0")
	glow.energy = 0.45
	glow.position = Vector2(-70, -150)
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.7
	add_child(glow)

func tall() -> float:
	return TALL

func hit_center() -> Vector2:
	return global_position + Vector2(0, -150)

func receive_hit(_from: Vector2, power: int = 1) -> void:
	if broken:
		return
	if power <= 0:
		_break_scene()
		return
	hp -= power
	pose = 0.34
	if mat:
		mat.set_shader_parameter("flash", 1.0)
	if hp <= 0:
		_break_scene()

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
	pose = 0.42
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
	if glow:
		glow.energy = 0.08

func _face_keeper() -> void:
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if body == null or sprite == null or sprite.texture == null:
		return
	var side := body.global_position.x - global_position.x
	if absf(side) < 16.0:
		return
	var s := absf(sprite.scale.y)
	# The lantern sits on the left of the painting, so the mirror points that hand at the keeper.
	sprite.scale.x = -s * signf(side)

func _process(delta: float) -> void:
	t += delta
	pose = maxf(0.0, pose - delta)
	_face_keeper()
	if sprite and mat:
		var wind := 1.0 if state == "wind" else 0.0
		var lean := wind * 0.08 + clampf(pose / 0.42, 0.0, 1.0) * 0.14
		sprite.rotation = lerpf(sprite.rotation, lean * signf(sprite.scale.x) if not broken else 0.2, 0.18)
		sprite.position.x = lerpf(sprite.position.x, signf(sprite.scale.x) * (18.0 if pose > 0.0 else 0.0), 0.25)
		mat.set_shader_parameter("sway", t * (0.9 + wind * 3.0))
		mat.set_shader_parameter("stride", sin(t * 7.0) * (0.35 + wind))
		mat.set_shader_parameter("ember", Vector3(0.15, 0.35, 0.3) if pose > 0.0 else Vector3.ZERO)
		mat.set_shader_parameter("flash", clampf(pose / 0.34, 0.0, 1.0))
		if glow:
			glow.position.x = -70.0 * signf(sprite.scale.x if sprite.scale.x != 0.0 else 1.0)
			glow.energy = lerpf(glow.energy, 0.15 if broken else (0.9 if pose > 0.0 or state == "wind" else 0.4), 0.1)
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
