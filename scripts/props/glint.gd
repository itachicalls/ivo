class_name Glint
extends Node2D

# A splinter of orchard glass. Five of them mend one crack in the mask.

var key := ""
var t := 0.0
var taken := false
var sprite: Sprite2D
var halo: Sprite2D

func _ready() -> void:
	z_index = 9
	t = position.x * 0.013
	if ResourceLoader.exists(Art.MOTE):
		halo = Sprite2D.new()
		halo.texture = load(Art.MOTE)
		halo.material = Art.unshaded(true)
		halo.modulate = Color(1.5, 1.0, 0.45, 0.55)
		halo.scale = Vector2(1.5, 1.5)
		add_child(halo)
	sprite = Sprite2D.new()
	if ResourceLoader.exists(Art.GLINT):
		sprite.texture = load(Art.GLINT)
		sprite.scale = Vector2(0.36, 0.36)
		sprite.material = Art.unshaded()
	add_child(sprite)

func _process(delta: float) -> void:
	t += delta
	if taken:
		return
	sprite.position.y = sin(t * 2.4) * 6.0
	sprite.rotation = sin(t * 1.3) * 0.25
	sprite.scale.x = 0.36 * (0.55 + 0.45 * absf(cos(t * 1.9)))
	if halo:
		halo.position = sprite.position
		halo.modulate.a = 0.4 + 0.2 * sin(t * 4.0)
	var body := get_tree().get_first_node_in_group("player") as Ivo
	if body == null:
		return
	var to := body.global_position + Vector2(0, -90) - global_position
	if to.length() < 150.0:
		global_position += to.normalized() * (150.0 - to.length()) * 5.0 * delta
	if to.length() < 58.0:
		_take()

func _take() -> void:
	taken = true
	Game.take_glint(key)
	AudioBed.play("glint")
	Art.sparks(get_parent(), global_position, 7, Color(1.8, 1.3, 0.6), 150.0, 0.45)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(0.1, 0.1), 0.18)
	tw.tween_callback(queue_free)
