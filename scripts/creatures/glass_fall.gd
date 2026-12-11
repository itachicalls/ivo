class_name GlassFall
extends Node2D

# A pane the Pear lets go of. It shivers overhead first, then drops.

var floor_y := 1000.0
var wait := 0.75
var speed := 0.0
var landed := false
var shard: Sprite2D
var mark: Sprite2D

func _ready() -> void:
	z_index = 9
	shard = Sprite2D.new()
	if ResourceLoader.exists(Art.SHARD):
		shard.texture = load(Art.SHARD)
		var s := 62.0 / shard.texture.get_height()
		shard.scale = Vector2(s * 0.6, s)
		shard.material = Art.unshaded()
		shard.modulate = Color(0.8, 1.25, 1.35, 0.0)
	add_child(shard)
	if ResourceLoader.exists(Art.MOTE):
		mark = Sprite2D.new()
		mark.texture = load(Art.MOTE)
		mark.material = Art.unshaded(true)
		mark.top_level = true
		mark.scale = Vector2(2.6, 0.5)
		mark.modulate = Color(0.6, 1.3, 1.5, 0.0)
		add_child(mark)

func _physics_process(delta: float) -> void:
	if landed:
		return
	if mark:
		mark.global_position = Vector2(global_position.x, floor_y - 4.0)
	if wait > 0.0:
		wait -= delta
		shard.modulate.a = minf(1.0, shard.modulate.a + delta * 3.0)
		shard.position.x = sin(wait * 60.0) * 3.0
		if mark:
			mark.modulate.a = 0.35 + 0.25 * sin(wait * 30.0)
		return
	speed += 2600.0 * delta
	position.y += speed * delta
	shard.rotation += delta * 5.0
	var body := get_tree().get_first_node_in_group("player") as Ivo
	if body:
		var to := body.global_position + Vector2(0, -90) - global_position
		if absf(to.x) < 44.0 and absf(to.y) < 100.0:
			body.hurt_from(global_position)
			_break()
			return
	if position.y >= floor_y - 20.0:
		_break()

func _break() -> void:
	landed = true
	AudioBed.play_at("glass_fall", global_position)
	Game.add_trauma(0.12)
	Art.sparks(get_parent(), global_position, 14, Color(0.9, 1.5, 1.7), 280.0, 0.6)
	queue_free()
