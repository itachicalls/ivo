class_name InkMoth
extends Node2D

## A moth pressed out of a wet page. It hangs over the gap, then falls on the light.
## Held light lets the candles settle, and it will carry the quarrel for you.

const TALL := 148.0

var home := Vector2.ZERO
var state := "circle"
var timer := 0.8
var hp := 2
var calm_charge := 0.0
var calmed := false
var held := 0.0
var flash := 0.0
var t := 0.0
var vel := Vector2.ZERO
var stung := false
var sprite: Sprite2D
var mat: ShaderMaterial
var glow: PointLight2D

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("beamed")
	add_to_group("calmable")
	add_to_group("foe")
	add_to_group("wild")
	home = position
	t = position.x * 0.01
	z_index = 9
	sprite = Sprite2D.new()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/wings.gdshader")
	if ResourceLoader.exists(Art.INK_MOTH):
		sprite.texture = load(Art.INK_MOTH)
		var s := TALL / sprite.texture.get_height()
		sprite.scale = Vector2(s, s)
		mat.set_shader_parameter("aspect", float(sprite.texture.get_width()) / float(sprite.texture.get_height()))
	mat.set_shader_parameter("body", 0.1)
	mat.set_shader_parameter("reach", 0.72)
	sprite.material = mat
	add_child(sprite)
	glow = PointLight2D.new()
	glow.color = Color("ff9a45")
	glow.energy = 0.35
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.55
	add_child(glow)

func hit_center() -> Vector2:
	return global_position

func soothe() -> void:
	if calmed:
		return
	calmed = true
	state = "calm"

func receive_beam(delta: float) -> void:
	if calmed:
		return
	held = 0.2
	calm_charge = minf(1.0, calm_charge + delta * 1.15)
	if calm_charge >= 1.0:
		soothe()
		Kindled.kindle(self)
		Game.tend()
		AudioBed.play_at("calm", global_position, -3.0, 1.15)
		Fx.ring(get_parent(), global_position, 200.0, Color(1.5, 0.85, 0.4, 0.85), 0.5)
		SaveGame.write_save()

func receive_hit(from: Vector2, power: int = 1) -> void:
	if power <= 0:
		state = "rise"
		timer = 0.7
		vel = Vector2(signf(global_position.x - from.x) * 180.0, -160.0)
		return
	hp -= power
	flash = 1.0
	vel = Vector2(signf(global_position.x - from.x) * 140.0, -80.0)
	if hp <= 0:
		Game.fell()
		AudioBed.play_at("flutter", global_position, 4.0)
		Fx.shards(get_parent(), global_position, 10, Color(0.9, 0.45, 0.25))
		SaveGame.write_save()
		queue_free()
	else:
		state = "rise"
		timer = 0.45

func _process(delta: float) -> void:
	t += delta
	timer = maxf(0.0, timer - delta)
	held = maxf(0.0, held - delta)
	flash = maxf(0.0, flash - delta * 5.0)
	if not calmed and held <= 0.0:
		calm_charge = maxf(0.0, calm_charge - delta * 0.22)
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	var flap := sin(t * 5.0)
	var ember := Vector3.ZERO
	if calmed and not Kindled.lapse(self, delta, "circle"):
		state = "circle"
	if calmed:
		if not Kindled.fly(self, delta):
			var ring := home + Vector2(cos(t * 0.7) * 90.0, sin(t * 1.1) * 24.0)
			vel = vel.lerp((ring - position) * 1.6, 1.0 - exp(-2.0 * delta))
		flap = sin(t * 7.0) * 0.6
		ember = Vector3(0.28, 0.16, 0.04)
		glow.color = Color("ffd98a")
	else:
		match state:
			"circle":
				var ring := home + Vector2(cos(t * 0.85) * 160.0, sin(t * 1.3) * 36.0)
				vel = vel.lerp((ring - position) * 1.8, 1.0 - exp(-2.4 * delta))
				if held > 0.0:
					vel *= 0.86
					ember = Vector3(0.4, 0.2, 0.05) * calm_charge
				if keeper and held <= 0.0 and not Game.talking and not Game.revising:
					var to := keeper.global_position - global_position
					if absf(to.x) < 520.0 and to.y > -40.0 and to.y < 520.0:
						state = "mark"
						timer = 0.48
						AudioBed.play_at("flutter", global_position, -2.0, 0.8)
			"mark":
				vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * delta))
				flap = sin(t * 18.0) * 0.35 + 0.55
				ember = Vector3(0.45, 0.18, 0.04)
				if held > 0.0 or Game.talking:
					state = "circle"
				elif timer <= 0.0:
					state = "dive"
					timer = 0.7
					stung = false
					if keeper:
						var aim := keeper.global_position - global_position
						vel = aim.normalized() * 520.0
			"dive":
				flap = -0.35
				ember = Vector3(0.5, 0.16, 0.02)
				if keeper and not stung and global_position.distance_to(keeper.global_position) < 70.0:
					stung = true
					if keeper.has_method("hurt_from"):
						keeper.call("hurt_from", global_position)
				if timer <= 0.0 or (keeper and global_position.y > keeper.global_position.y + 20.0):
					state = "rise"
					timer = 0.6
					vel.y = -220.0
			"rise":
				flap = sin(t * 14.0)
				vel = vel.lerp((home - position) * 1.4, 1.0 - exp(-2.0 * delta))
				if timer <= 0.0 and position.distance_to(home) < 80.0:
					state = "circle"
			_:
				state = "circle"
		glow.color = Color("ff9a45")
	position += vel * delta
	mat.set_shader_parameter("flap", flap)
	mat.set_shader_parameter("flash", flash)
	mat.set_shader_parameter("ember", ember)
	glow.energy = lerpf(glow.energy, 0.7 if state == "mark" or state == "dive" else 0.32, 0.12)
	sprite.rotation = lerpf(sprite.rotation, clampf(vel.x * 0.0008, -0.25, 0.25), 0.15)
	var face := vel.x
	if keeper and absf(vel.x) < 12.0:
		face = keeper.global_position.x - global_position.x
	if sprite.texture and absf(face) > 4.0:
		var s := absf(sprite.scale.y)
		sprite.scale.x = s * signf(face)
