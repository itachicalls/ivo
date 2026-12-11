class_name RootWave
extends Node2D

# A root that runs under the turf like a struck bell's ripple. Leap it.

var way := 1.0
var speed := 500.0
var life := 1.25
var age := 0.0
var sprite: Sprite2D

func _ready() -> void:
	z_index = 9
	sprite = Sprite2D.new()
	if ResourceLoader.exists(Art.ROOT):
		sprite.texture = load(Art.ROOT)
		var s := 170.0 / sprite.texture.get_width()
		sprite.scale = Vector2(s * way, s * 1.5)
		sprite.position = Vector2(0, -14)
		sprite.modulate = Color(1.5, 1.05, 0.9)
	add_child(sprite)

func _physics_process(delta: float) -> void:
	age += delta
	position.x += way * speed * delta
	var u := age / life
	sprite.position.y = -14.0 - absf(sin(age * 22.0)) * 9.0
	sprite.rotation = sin(age * 22.0) * 0.12 * way
	sprite.modulate.a = clampf((1.0 - u) * 3.0, 0.0, 1.0)
	if int(age * 30.0) % 3 == 0:
		Art.sparks(get_parent(), global_position + Vector2(-way * 60.0, -6.0), 1, Color(1.2, 0.9, 1.3, 0.6), 70.0, 0.3)
	var body := get_tree().get_first_node_in_group("player") as Ivo
	if body and u < 0.85:
		var to := body.global_position - global_position
		if absf(to.x) < 62.0 and to.y > -30.0 and to.y < 46.0:
			body.hurt_from(global_position)
	if age >= life:
		queue_free()
