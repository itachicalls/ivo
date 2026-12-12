class_name Kindled
extends RefCounted

## A fear the lantern has quieted. It keeps the light for a while, and while it
## does it turns on the fears that are still hunting. Mastered light does not leave them.

static func kindle(host: Node) -> void:
	host.set_meta("kindled_for", Game.calm_span())
	host.set_meta("kindled_swing", 0.4)

static func lapse(host: Node, delta: float, again: String) -> bool:
	if not bool(host.get("calmed")):
		return false
	_cool(host, delta)
	if Game.influence_mastered():
		return true
	var left := float(host.get_meta("kindled_for", 0.0)) - delta
	host.set_meta("kindled_for", left)
	if left > 0.0:
		return true
	host.set("calmed", false)
	host.set("state", again)
	return false

static func drive(host: CharacterBody2D, delta: float, pace: float) -> void:
	var foe := quarry(host)
	if foe == null:
		host.velocity.x = move_toward(host.velocity.x, 0.0, 800.0 * delta)
		return
	var dir := signf(foe.global_position.x - host.global_position.x)
	if dir == 0.0:
		dir = 1.0
	if host.get("dir") != null:
		host.set("dir", dir)
	if absf(foe.global_position.x - host.global_position.x) > 56.0:
		host.velocity.x = dir * pace
	else:
		host.velocity.x = move_toward(host.velocity.x, 0.0, 900.0 * delta)
		nip(host, foe, 90.0)

## True when a flying ally has a quarry and has steered toward it.
static func fly(host: Node2D, delta: float) -> bool:
	var foe := quarry(host)
	if foe == null:
		return false
	var aim := foe.global_position + Vector2(0, -36.0)
	var vel := host.get("vel") as Vector2
	host.set("vel", vel.lerp((aim - host.global_position) * 2.2, 1.0 - exp(-3.0 * delta)))
	nip(host, foe, 80.0)
	return true

static func quarry(host: Node2D) -> Node2D:
	var best: Node2D = null
	var best_d := 540.0
	for n in host.get_tree().get_nodes_in_group("wild"):
		if n == host or not (n is Node2D):
			continue
		if bool(n.get("calmed")) or not n.has_method("receive_hit"):
			continue
		var d := host.global_position.distance_to((n as Node2D).global_position)
		if d < best_d:
			best = n
			best_d = d
	return best

static func nip(host: Node, foe: Node, reach: float) -> void:
	if float(host.get_meta("kindled_swing", 0.0)) > 0.0:
		return
	if host is Node2D and foe is Node2D:
		if (host as Node2D).global_position.distance_to((foe as Node2D).global_position) > reach:
			return
	foe.call("receive_hit", (host as Node2D).global_position, 1)
	host.set_meta("kindled_swing", 0.95)

static func _cool(host: Node, delta: float) -> void:
	var left := float(host.get_meta("kindled_swing", 0.0)) - delta
	host.set_meta("kindled_swing", maxf(0.0, left))
