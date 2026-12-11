class_name CheckpointFruit
extends Node2D

const TALL := 118.0

var dark := false
var pulse := 0.0
var swell := 0.0
var sprite: Sprite2D
var light: PointLight2D
var base := 1.0

func _ready() -> void:
	z_index = 5
	pulse = position.x * 0.01
	var path := Art.FRUIT_DARK if dark else Art.FRUIT
	if ResourceLoader.exists(path):
		sprite = Sprite2D.new()
		var tex: Texture2D = load(path)
		sprite.texture = tex
		base = TALL / tex.get_height()
		sprite.scale = Vector2(base, base)
		sprite.centered = false
		sprite.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
		sprite.position = Vector2(0, 14)
		var glass := ShaderMaterial.new()
		glass.shader = load("res://shaders/glass.gdshader")
		sprite.material = glass
		add_child(sprite)
	light = PointLight2D.new()
	light.color = Color("8fd8ff") if dark else Color("ffb15a")
	light.energy = 0.3 if dark else 0.6
	light.position = Vector2(0, -60)
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 1.5
	add_child(light)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(90, 140)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -60)
	area.add_child(col)
	area.body_entered.connect(_claim)
	add_child(area)
	if dark:
		add_to_group("talkable")

func _process(delta: float) -> void:
	pulse += delta
	swell = maxf(0.0, swell - delta * 1.6)
	if sprite == null:
		return
	var heart: float = 1.0 if bool(Game.flags.get("cinder_following", false)) else 0.4
	var beat := (sin(pulse * (3.2 if heart > 0.5 else 1.5)) * 0.5 + 0.5) * heart
	(sprite.material as ShaderMaterial).set_shader_parameter("pulse", beat + swell)
	var near := 0.0
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if body:
		near = clampf(1.0 - global_position.distance_to(body.global_position) / 240.0, 0.0, 1.0)
	sprite.rotation = sin(pulse * 1.3) * (0.03 + near * 0.05)
	var grow := 1.0 + beat * 0.03 + near * 0.04 + swell * 0.16
	sprite.scale = Vector2(base * (2.0 - grow) , base * grow)
	light.energy = (0.3 if dark else 0.6) + near * 0.25 + swell * 0.8

func _claim(_body: Node) -> void:
	var room := _room()
	if room == null:
		return
	var previous := Game.checkpoint_pos
	Game.set_checkpoint(room.room_id, global_position)
	if previous.distance_to(Game.checkpoint_pos) > 40.0 or Game.health < Game.health_max:
		AudioBed.play("bell")
		swell = 1.0
		Game.mend(Game.health_max)
		Art.sparks(get_parent(), global_position + Vector2(0, -60), 14, Color(0.8, 1.4, 1.7) if dark else Color(1.8, 1.3, 0.6), 200.0, 0.7)

func speak() -> void:
	if Game.speech == null or not dark:
		return
	Game.speech.play(global_position + Vector2(0, -210), PackedStringArray([
		"The keeper's mark is scratched away. Something inside is counting."
	]))

func _room() -> SomnaRoom:
	var node := get_parent()
	while node:
		if node is SomnaRoom:
			return node
		node = node.get_parent()
	return null
