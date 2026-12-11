class_name GlassShot
extends Node2D

# A shard of the orchard's glass. The keeper throws light. The things with
# teeth throw the darker piece. Both are paintings, and both can be caught
# by the cloak.

var velocity := Vector2.ZERO
var friendly := false
var life := 0.85
var sprite: Sprite2D
var glow: PointLight2D
## The creature a keeper's shard is bending toward. Enemy shots fly straight.
var quarry: Node2D

static func cast(host: Node, from: Vector2, to: Vector2, from_keeper: bool) -> GlassShot:
	var shot := GlassShot.new()
	shot.friendly = from_keeper
	shot.life = 0.95 if from_keeper else 1.35
	var aim := to - from
	if aim.length_squared() < 4.0:
		aim = Vector2.RIGHT
	if from_keeper:
		shot.quarry = _find_quarry(host, from, aim)
		if shot.quarry != null:
			aim = _center(shot.quarry) - from
	var speed := 860.0 if from_keeper else 430.0
	shot.velocity = aim.normalized() * speed
	shot.position = from
	host.add_child(shot)
	return shot

static func _center(n: Node) -> Vector2:
	if n.has_method("hit_center"):
		return n.call("hit_center")
	return (n as Node2D).global_position

# The nearest creature in front of the throw, close enough that the shard can still reach it.
static func _find_quarry(host: Node, from: Vector2, aim: Vector2) -> Node2D:
	var tree := host.get_tree()
	if tree == null:
		return null
	var facing := signf(aim.x)
	if facing == 0.0:
		facing = 1.0
	var best: Node2D = null
	var best_d := 680.0
	for n in tree.get_nodes_in_group("foe"):
		if n == null or not is_instance_valid(n) or not n.has_method("receive_hit"):
			continue
		if not n.is_in_group("hittable"):
			continue
		var at := _center(n)
		var along := (at.x - from.x) * facing
		if along < 28.0 or along > best_d:
			continue
		if absf(at.y - from.y) > 260.0:
			continue
		var d := from.distance_to(at)
		if d < best_d:
			best = n as Node2D
			best_d = d
	return best

func _ready() -> void:
	z_index = 12
	var path := Art.MOTE if friendly else Art.SHARD
	sprite = Sprite2D.new()
	if ResourceLoader.exists(path):
		sprite.texture = load(path)
		var s := (34.0 if friendly else 40.0) / maxf(1.0, sprite.texture.get_height())
		sprite.scale = Vector2(s, s)
	sprite.material = Art.unshaded(friendly)
	sprite.modulate = Color(1.5, 1.25, 0.85) if friendly else Color(1.35, 0.85, 1.15)
	add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("ffd2a1") if friendly else Color("e7b0ff")
	glow.energy = 0.55
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.35
	add_child(glow)

func _physics_process(delta: float) -> void:
	if friendly and quarry != null and is_instance_valid(quarry):
		var want := _center(quarry) - global_position
		if want.length_squared() > 16.0:
			var speed := maxf(velocity.length(), 720.0)
			velocity = velocity.lerp(want.normalized() * speed, clampf(delta * 8.0, 0.0, 0.45)).normalized() * speed
	elif friendly:
		quarry = null
	var step := velocity * delta
	var dest := global_position + step
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position, dest, 1)
	var wall := space.intersect_ray(query)
	var wall_d := step.length()
	if not wall.is_empty():
		wall_d = global_position.distance_to(wall.position)
	if friendly and _strike_along(dest, wall_d):
		return
	if wall_d < step.length() - 0.5:
		_break()
		return
	global_position = dest
	life -= delta
	rotation += delta * (9.0 if friendly else -7.0)
	if not friendly:
		var keeper := get_tree().get_first_node_in_group("player") as Node2D
		if keeper and keeper.has_method("hurt_from"):
			var to := keeper.global_position + Vector2(0, -70) - global_position
			if absf(to.x) < 36.0 and absf(to.y) < 78.0:
				AudioBed.play_at("shard_take", global_position)
				keeper.call("hurt_from", global_position)
				_break()
				return
	if life <= 0.0:
		queue_free()

# True when the shard meets a body before it would meet the wall.
func _strike_along(dest: Vector2, wall_d: float) -> bool:
	var travel := dest - global_position
	var span := travel.length()
	if span < 0.001:
		return false
	for n in get_tree().get_nodes_in_group("hittable"):
		if n == null or not is_instance_valid(n) or not n.has_method("receive_hit"):
			continue
		var at := _center(n)
		var u := clampf((at - global_position).dot(travel) / (span * span), 0.0, 1.0)
		var closest := global_position + travel * u
		if closest.distance_to(at) > 58.0:
			continue
		if closest.distance_to(global_position) > wall_d + 6.0:
			continue
		n.receive_hit(global_position, 1)
		_break()
		return true
	return false

func _break() -> void:
	var tint := Color(1.7, 1.35, 0.8) if friendly else Color(1.45, 0.9, 1.3)
	AudioBed.play_at("shard_hit", global_position, -4.0 if friendly else 0.0)
	Art.sparks(get_parent(), global_position, 6, tint, 160.0, 0.35)
	queue_free()
