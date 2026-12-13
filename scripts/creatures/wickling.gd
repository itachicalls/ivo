class_name Wickling
extends CharacterBody2D

# A fear with a burning tail. It prowls, crouches, and pounces.
# Two lantern blows shatter it. Held light quiets it for good.

var home := 0.0
var span := 220.0
var dir := 1.0
var state := "prowl"
var timer := 0.0
var hp := 2
var calm_charge := 0.0
var calmed := false
var flash := 0.0
var held := 0.0
var squash := 1.0
var spit_cool := 0.6
var rig: PaintRig
var glow: PointLight2D
var bite: Area2D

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
	shape.size = Vector2(64, 44)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -22)
	add_child(col)
	rig = PaintRig.new()
	rig.z_index = 8
	add_child(rig)
	if ResourceLoader.exists(Art.WICKLING):
		rig.build(Art.WICKLING, 68.0, PaintRig.Plate.Cut.WICK)
	glow = PointLight2D.new()
	glow.color = Color("ff8a4a")
	glow.energy = 0.22
	glow.position = Vector2(0, -36)
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.5
	add_child(glow)
	bite = Area2D.new()
	bite.collision_layer = 0
	bite.collision_mask = 2
	var hit := RectangleShape2D.new()
	hit.size = Vector2(70, 46)
	var hcol := CollisionShape2D.new()
	hcol.shape = hit
	hcol.position = Vector2(0, -26)
	bite.add_child(hcol)
	add_child(bite)

func hit_center() -> Vector2:
	return global_position + Vector2(0, -30)

func soothe() -> void:
	calmed = true
	state = "calm"

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.2
	calm_charge = minf(1.0, calm_charge + delta * 1.55)
	if calm_charge >= 1.0:
		soothe()
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position)
		Art.sparks(get_parent(), hit_center(), 10, Color(1.6, 1.3, 0.8), 120.0, 0.7)
		Fx.ring(get_parent(), hit_center(), 230.0, Color(1.5, 1.3, 0.8, 0.9), 0.6)
		Fx.moths(get_parent(), hit_center(), 3)
		SaveGame.write_save()

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		# The cloak turned it: it reels, but nothing in it breaks.
		state = "stagger"
		timer = 0.5
		velocity = Vector2(signf(global_position.x - from.x) * 260.0, -180.0)
		return
	hp -= power
	flash = 1.0
	state = "stagger"
	timer = 0.34
	var away := signf(global_position.x - from.x)
	if away == 0.0:
		away = 1.0
	velocity = Vector2(away * 330.0, -230.0)
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("shatter", global_position)
		Art.sparks(get_parent(), hit_center(), 18, Color(1.9, 0.9, 0.5), 320.0, 0.7)
		Fx.shards(get_parent(), hit_center(), 12, Color(1.5, 0.9, 1.1))
		Fx.burst(get_parent(), hit_center(), 240.0, Color(1.9, 1.0, 0.6))
		SaveGame.write_save()
		if rig.body:
			rig.body.shed(self, Vector2(away * 25, -38), away * 0.42, Vector2(0.45, 1.18), 0.39)
		queue_free()
	else:
		AudioBed.play_at("wick_hurt", global_position)

func _floor_ahead(way: float) -> bool:
	var from := global_position + Vector2(way * 46.0, -12.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 70), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _physics_process(delta: float) -> void:
	timer = maxf(0.0, timer - delta)
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 5.0)
	spit_cool = maxf(0.0, spit_cool - delta)
	if not is_on_floor():
		velocity.y += Feel.GRAVITY * delta
	var mood := 0.15
	var want_squash := 1.0
	var ember := Color(0, 0, 0)
	if calmed and not Kindled.lapse(self, delta, "prowl"):
		pass
	if calmed:
		Kindled.drive(self, delta, 120.0)
		want_squash = 0.8
		mood = 0.0
		ember = Color(0.16, 0.1, 0.02)
		glow.energy = lerpf(glow.energy, 0.6, 0.05)
		glow.color = Color("ffcf8a")
	else:
		calm_charge = maxf(0.0, calm_charge - delta * 0.22)
		var player := get_tree().get_first_node_in_group("player") as Node2D
		var to := Vector2(9999, 0)
		if player:
			to = player.global_position - global_position
		var sees := absf(to.x) < 470.0 and absf(to.y) < 210.0 and not Game.talking and not Game.revising
		match state:
			"prowl":
				if absf(position.x - home) > span:
					dir = -signf(position.x - home)
				if is_on_wall() or not _floor_ahead(dir):
					dir = -dir
				velocity.x = dir * 46.0
				if sees:
					state = "stalk"
					timer = 0.25
					AudioBed.play_at("wick_voice", global_position)
			"stalk":
				mood = 0.6
				dir = signf(to.x) if to.x != 0.0 else dir
				var pace := 140.0 * (0.35 if held > 0.0 else 1.0)
				if timer <= 0.0 and absf(to.x) > 200.0 and absf(to.x) < 500.0 and spit_cool <= 0.0 and is_on_floor():
					state = "spit"
					timer = 0.46
					velocity.x = 0.0
				elif absf(to.x) > 250.0 and _floor_ahead(dir):
					velocity.x = dir * pace
				else:
					velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
					if timer <= 0.0 and absf(to.x) < 330.0 and is_on_floor():
						state = "crouch"
						timer = 0.46
				if not sees:
					state = "prowl"
			"spit":
				mood = 0.85
				velocity.x = 0.0
				want_squash = 0.78
				ember = Color(0.45, 0.16, 0.28) * (0.55 + 0.45 * sin(timer * 36.0))
				if timer <= 0.0:
					var aim := global_position + Vector2(dir * 280.0, -40.0)
					if player:
						aim = player.global_position + Vector2(0, -70)
					GlassShot.cast(get_parent(), global_position + Vector2(dir * 18.0, -28.0), aim, false)
					spit_cool = 2.0
					state = "recover"
					timer = 0.45
					AudioBed.play_at("wick_spit", global_position)
			"crouch":
				mood = 1.0
				velocity.x = 0.0
				want_squash = 0.72
				ember = Color(0.5, 0.16, 0.04) * (0.6 + 0.4 * sin(timer * 40.0))
				if timer <= 0.0:
					state = "pounce"
					timer = 0.16
					velocity = Vector2(dir * clampf(absf(to.x) * 1.85, 300.0, 560.0), -410.0)
					AudioBed.play_at("wick_pounce", global_position)
			"pounce":
				mood = 1.0
				want_squash = 1.12
				ember = Color(0.45, 0.14, 0.03)
				for body in bite.get_overlapping_bodies():
					if body is Ivo:
						(body as Ivo).hurt_from(global_position)
				if is_on_floor() and timer <= 0.0:
					state = "recover"
					timer = 0.75
			"recover":
				want_squash = 0.88
				velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
				if timer <= 0.0:
					state = "stalk"
					timer = 0.35
			"stagger":
				velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
				if timer <= 0.0 and is_on_floor():
					state = "stalk"
					timer = 0.3
		if held > 0.0:
			ember = Color(0.3, 0.24, 0.1) * calm_charge
		glow.energy = lerpf(glow.energy, 0.22 + mood * 0.25, 0.1)
	squash = lerpf(squash, want_squash, 1.0 - exp(-14.0 * delta))
	if rig and rig.body:
		var airborne := state == "pounce" or not is_on_floor()
		rig.animate(delta, 0.0 if airborne else absf(velocity.x), mood, 22.0, dir, squash)
		rig.set_flash(flash)
		rig.set_ember(ember)
		# The flame is buoyant even when the kitten flattens to spring.
		var flame := Vector2(4.0 * sin(rig.phase * 1.9), sin(rig.phase * 1.4) * 9.0 - mood * 7.0)
		var muzzle := Vector2(2.0 * mood, sin(rig.phase) * 2.0)
		var bound := 0.0
		match state:
			"spit":
				muzzle += Vector2(-6, -9) * smoothstep(0.0, 0.34, 0.46 - timer)
			"crouch":
				muzzle += Vector2(-4, 5) * smoothstep(0.0, 0.38, 0.46 - timer)
				flame.y -= 8.0
			"pounce":
				bound = 7.0
				flame = Vector2(-9, clampf(-velocity.y * 0.037, -16, 16))
			"recover":
				if spit_cool > 1.0:
					muzzle.x += 9.0 * smoothstep(0.25, 0.45, timer)
				else:
					muzzle.y += 8.0 * smoothstep(0.52, 0.75, timer)
			"stagger":
				muzzle.y -= timer * 20.0
		muzzle += Vector2(-8, -6) * flash + Vector2(-2, 5) * calm_charge
		flame += Vector2(7, 10) * rig.body.turn
		rig.pose(muzzle, flame, 6.0, bound)
		if state == "pounce":
			rig.rotation = lerpf(rig.rotation, clampf(velocity.y * 0.0012, -0.5, 0.5) * dir, 0.3)
		else:
			rig.rotation = lerpf(rig.rotation, 0.0, 0.25)
	move_and_slide()
