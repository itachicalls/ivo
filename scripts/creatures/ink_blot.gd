class_name InkBlot
extends CharacterBody2D

## A sentence that grew legs. It prowls the wet page, crouches, and lunges.
## Held light dries it into something that will walk with you.

const TALL := 96.0

var home := 0.0
var span := 160.0
var dir := 1.0
var state := "prowl"
var timer := 0.4
var hp := 2
var calm_charge := 0.0
var calmed := false
var held := 0.0
var flash := 0.0
var squash := 1.0
var bit := false
var rig: PaintRig
var glow: PointLight2D

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("calmable")
	add_to_group("foe")
	add_to_group("wild")
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 6
	home = position.x
	dir = 1.0 if int(position.x) % 2 == 0 else -1.0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(70, 40)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -22)
	add_child(col)
	rig = PaintRig.new()
	rig.z_index = 8
	add_child(rig)
	if ResourceLoader.exists(Art.INK_BLOT):
		rig.build(Art.INK_BLOT, TALL, PaintRig.Plate.Cut.INK)
	glow = PointLight2D.new()
	glow.color = Color("e07030")
	glow.energy = 0.18
	glow.position = Vector2(18, -28)
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.45
	add_child(glow)

func hit_center() -> Vector2:
	return global_position + Vector2(dir * 16.0, -28)

func soothe() -> void:
	calmed = true
	state = "calm"

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.22
	calm_charge = minf(1.0, calm_charge + delta * 1.4)
	if calm_charge >= 1.0:
		soothe()
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position, -2.0, 1.1)
		Fx.ring(get_parent(), hit_center(), 200.0, Color(1.4, 0.7, 0.35, 0.85), 0.5)
		SaveGame.write_save()

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		state = "recover"
		timer = 0.45
		velocity.x = signf(global_position.x - from.x) * 160.0
		return
	hp -= power
	flash = 1.0
	velocity.x = signf(global_position.x - from.x) * 220.0
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("shatter", global_position)
		Fx.shards(get_parent(), hit_center(), 12, Color(0.85, 0.35, 0.2))
		Fx.burst(get_parent(), hit_center(), 180.0, Color(1.4, 0.55, 0.25))
		SaveGame.write_save()
		if rig.body:
			rig.body.shed(self, Vector2(-dir * 9, 0), 0.0, Vector2(1.34, 0.08), 0.42)
		queue_free()
	else:
		AudioBed.play_at("wick_hurt", global_position, 1.0, 0.9)

func _floor_ahead(way: float) -> bool:
	var from := global_position + Vector2(way * 42.0, -10.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 64), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _physics_process(delta: float) -> void:
	timer = maxf(0.0, timer - delta)
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 5.0)
	if not is_on_floor():
		velocity.y += Feel.GRAVITY * delta
	else:
		velocity.y = 0.0
	var mood := 0.2
	var want := 1.0
	var ember := Color(0.15, 0.04, 0.0)
	if not calmed and held <= 0.0:
		calm_charge = maxf(0.0, calm_charge - delta * 0.25)
	if calmed and not Kindled.lapse(self, delta, "prowl"):
		pass
	if calmed:
		Kindled.drive(self, delta, 130.0)
		if not _floor_ahead(dir):
			velocity.x = 0.0
		mood = 0.05
		ember = Color(0.2, 0.12, 0.02)
		glow.color = Color("ffcf8a")
		glow.energy = lerpf(glow.energy, 0.55, 0.08)
	else:
		var player := get_tree().get_first_node_in_group("player") as Node2D
		var to := Vector2(9999, 0)
		if player:
			to = player.global_position - global_position
		var sees := absf(to.x) < 460.0 and absf(to.y) < 160.0 and not Game.talking and not Game.revising
		match state:
			"prowl":
				mood = 0.15
				if absf(position.x - home) > span or not _floor_ahead(dir):
					dir = -dir
				velocity.x = dir * 52.0
				if sees and held <= 0.0:
					dir = signf(to.x) if absf(to.x) > 4.0 else dir
					state = "crouch"
					timer = 0.32
					velocity.x = 0.0
					AudioBed.play_at("wick_voice", global_position, -4.0, 1.3)
			"crouch":
				mood = 0.85
				want = 0.78
				dir = signf(to.x) if absf(to.x) > 4.0 else dir
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
				if held > 0.0 or not sees:
					state = "prowl"
				elif timer <= 0.0:
					state = "lunge"
					timer = 0.28
					bit = false
					velocity.x = dir * 340.0
			"lunge":
				mood = 1.0
				want = 1.12
				velocity.x = dir * 340.0
				if not bit and player and absf(to.x) < 78.0 and absf(to.y) < 80.0:
					bit = true
					if player.has_method("hurt_from"):
						player.call("hurt_from", global_position)
				if timer <= 0.0 or not _floor_ahead(dir):
					state = "recover"
					timer = 0.42
					velocity.x = dir * 40.0
			"recover":
				mood = 0.3
				want = 0.9
				velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
				if timer <= 0.0:
					state = "prowl"
			_:
				state = "prowl"
		if held > 0.0 and state != "lunge":
			velocity.x *= 0.35
			ember = Color(0.35, 0.16, 0.04) * calm_charge
			glow.energy = lerpf(glow.energy, 0.45, 0.1)
		else:
			glow.energy = lerpf(glow.energy, 0.22 if state == "lunge" else 0.12, 0.08)
			glow.color = Color("e07030")
	if rig and rig.body:
		squash = lerpf(squash, want, 0.2)
		rig.animate(delta, absf(velocity.x), mood, 38.0, dir, squash)
		# The wet brush drags behind the nib, then washes past on the stop.
		var brush := Vector2(6 * cos(rig.phase), 7 * sin(rig.phase - 1.2))
		var nib := Vector2(-flash * 12.0, sin(rig.phase) * 3.0 + calm_charge * 4.0)
		match state:
			"crouch":
				var gather := smoothstep(0, 0.28, 0.32 - timer)
				nib += Vector2(-9, 7) * gather
				brush += Vector2(8, -13) * gather
			"lunge":
				nib += Vector2(17, 5) * smoothstep(0, 0.08, timer)
				brush = Vector2(-15, -6 + timer * 22)
			"recover":
				brush += Vector2(13, -12) * sin(timer * 9)
				nib.y += timer * 13
		brush.x += rig.body.turn * 16
		rig.pose(nib, brush, 9)
		rig.set_flash(flash)
		rig.set_ember(ember)
	glow.position.x = dir * 22.0
	move_and_slide()
