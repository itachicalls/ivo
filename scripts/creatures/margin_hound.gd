class_name MarginHound
extends CharacterBody2D

## A dog of crossed-out sentences. It edits whatever keeps moving.
## Light held on it lets the sentence stay.

const TALL := 150.0

var home := 0.0
var span := 180.0
var dir := 1.0
var state := "pad"
var timer := 1.2
var hp := 2
var calmed := false
var calm_charge := 0.0
var held := 0.0
var flash := 0.0
var squash := 1.0
var bit := false
var rig: PaintRig
var glow: PointLight2D

func _ready() -> void:
	add_to_group("foe")
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("calmable")
	add_to_group("wild")
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 8
	home = position.x
	var shape := RectangleShape2D.new()
	shape.size = Vector2(120, 70)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -36)
	add_child(col)
	rig = PaintRig.new()
	rig.z_index = 8
	add_child(rig)
	if ResourceLoader.exists(Art.HOUND):
		rig.build(Art.HOUND, TALL, PaintRig.Plate.Cut.HOUND)
	glow = PointLight2D.new()
	glow.color = Color("e07030")
	glow.energy = 0.25
	glow.position = Vector2(36, -48)
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.55
	add_child(glow)
	var bite := Area2D.new()
	bite.collision_layer = 0
	bite.collision_mask = 2
	var hit := RectangleShape2D.new()
	hit.size = Vector2(90, 50)
	var hcol := CollisionShape2D.new()
	hcol.shape = hit
	hcol.position = Vector2(dir * 70, -40)
	bite.add_child(hcol)
	bite.body_entered.connect(func(body: Node) -> void:
		if state == "run" and body.has_method("hurt_from"):
			body.call("hurt_from", global_position)
	)
	add_child(bite)

func _floor_ahead(way: float) -> bool:
	if way == 0.0:
		return true
	var from := global_position + Vector2(way * 48.0, -12.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 80), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func hit_center() -> Vector2:
	return global_position + Vector2(0, -70)

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.25
	calm_charge = minf(1.0, calm_charge + delta * 0.7)
	if calm_charge >= 1.0:
		calmed = true
		state = "calm"
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position)
		Fx.ring(get_parent(), hit_center(), 220.0, Color(1.2, 0.7, 0.4, 0.8), 0.5)

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		return
	hp -= power
	flash = 0.8
	velocity.x = signf(global_position.x - from.x) * 200.0
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("shatter", global_position)
		Fx.shards(get_parent(), hit_center(), 10, Color(0.6, 0.4, 0.9))
		if rig.body:
			rig.body.shed(self, Vector2(-dir * 23, 0), -dir * 0.34, Vector2(0.78, 0.35), 0.3)
		queue_free()
	else:
		AudioBed.play_at("beetle_voice", global_position, 2.0, 0.8)

func _physics_process(delta: float) -> void:
	if flash > 0.0:
		flash -= delta
	timer = maxf(0.0, timer - delta)
	held = maxf(0.0, held - delta)
	if not calmed and held <= 0.0:
		calm_charge = maxf(0.0, calm_charge - delta * 0.3)
	if not is_on_floor():
		velocity.y = minf(velocity.y + Feel.GRAVITY * delta, 1400.0)
	else:
		velocity.y = 0.0
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	var mood := 0.12
	var want := 1.0
	var ember := Color(0.12, 0.03, 0.0)
	if calmed and not Kindled.lapse(self, delta, "pad"):
		pass
	if calmed:
		Kindled.drive(self, delta, 180.0)
		if not _floor_ahead(dir):
			velocity.x = 0.0
		mood = 0.05
		ember = Color(0.2, 0.12, 0.02)
		glow.color = Color("ffcf8a")
	elif keeper and held <= 0.0 and absf(keeper.global_position.x - global_position.x) < 560.0 and absf(keeper.global_position.y - global_position.y) < 180.0 and not Game.talking and not Game.revising:
		var to_x := keeper.global_position.x - global_position.x
		dir = signf(to_x) if absf(to_x) > 4.0 else dir
		match state:
			"pad", "run":
				state = "crouch"
				timer = 0.38
				velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
				AudioBed.play_at("beetle_voice", global_position, -2.0, 0.7)
			"crouch":
				mood = 0.9
				want = 0.82
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
				if timer <= 0.0:
					state = "lunge"
					timer = 0.34
					bit = false
			"lunge":
				mood = 1.0
				want = 1.08
				if not _floor_ahead(dir):
					state = "recover"
					timer = 0.45
					velocity.x = 0.0
				else:
					velocity.x = dir * 320.0
				if not bit and absf(to_x) < 96.0:
					bit = true
					if keeper.has_method("hurt_from"):
						keeper.call("hurt_from", global_position)
				if timer <= 0.0:
					state = "recover"
					timer = 0.5
			"recover":
				mood = 0.25
				velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
				if timer <= 0.0:
					state = "crouch"
					timer = 0.28
			_:
				state = "crouch"
				timer = 0.3
	else:
		state = "pad"
		mood = 0.18
		if absf(global_position.x - home) > span:
			dir = signf(home - global_position.x)
		velocity.x = dir * 78.0
	if rig and rig.body:
		squash = lerpf(squash, want, 0.18)
		rig.animate(delta, absf(velocity.x), mood, 43.0, dir, squash)
		# A low nose reads the page in short double sniffs. The tail goes
		# rigid during the bite, then drops before the shoulders release.
		var sniff := pow(maxf(0.0, sin(rig.phase)), 4.0) * sin(rig.phase * 6.0)
		var jaw := Vector2(3 * sniff, 4 * sniff + 3 * absf(rig.paw.x))
		var tail := Vector2(3 * cos(rig.phase), -6 * sin(rig.phase) - rig.body.turn * 10)
		match state:
			"crouch":
				jaw += Vector2(-7, 10) * (1.0 - smoothstep(0.0, 0.38, timer))
				tail.y -= 12
			"lunge":
				jaw = Vector2(14, 7 if bit else -3)
				tail = Vector2(-9, -22)
			"recover":
				jaw.y += 12 * smoothstep(0.1, 0.45, timer)
				tail.y += 7 * sin(timer * 7)
		jaw += Vector2(-13, -9) * smoothstep(0.54, 0.8, flash) + Vector2(-3, 6) * calm_charge
		rig.pose(jaw, tail, 7.5)
		rig.set_flash(flash)
		rig.set_ember(ember)
	glow.position.x = dir * 40.0
	glow.energy = lerpf(glow.energy, 0.7 if calmed else (0.45 if state == "lunge" else 0.22), 0.08)
	move_and_slide()
