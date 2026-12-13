class_name SwingVine
extends Node2D

# A pendulum that keeps its own time. At each end of the swing the fruit
# rises onto a cliff; in the middle it dips. Leap into the line and it takes you.

var length := 520.0
var reach := 0.82
var angle := 0.0
var ang_vel := 0.0
var phase := 0.0
var rider: CharacterBody2D
var fruit: Sprite2D
var fruit_mat: ShaderMaterial
var tip_light: PointLight2D
var moth: Sprite2D
var segments: Array[Sprite2D] = []
var link_h: Array[float] = []
## How much of the swing's speed goes with the rider when it lets go. A vine only
## sets him down; a ring of gold throws him.
var fling := 0.12
var catch_sound := "vine_catch"
var let_sound := "vine_let"
## Hangs below the grip: how far under the tip the rider's feet are.
var hang := 96.0
## How hard the pendulum pulls, how hard a held direction pumps it, and how much
## of a jump it takes on. A ring keeps the quicker numbers. A vine does not.
var pull := 1.05
var pump := 1.4
var kick := 0.55

const LINKS := 8

func _ready() -> void:
	add_to_group("vine")
	z_index = 7
	phase = position.x * 0.017
	_build()
	if ResourceLoader.exists(Art.MOTH_SMALL):
		moth = Sprite2D.new()
		moth.texture = load(Art.MOTH_SMALL)
		moth.material = Art.unshaded()
		moth.scale = Vector2(0.22, 0.22)
		moth.modulate = Color(1.4, 1.2, 0.9, 0.0)
		add_child(moth)
	tip_light = PointLight2D.new()
	tip_light.color = _light_color()
	tip_light.energy = 0.45
	if ResourceLoader.exists(Art.COOKIE):
		tip_light.texture = load(Art.COOKIE)
		tip_light.texture_scale = 0.85
	add_child(tip_light)
	_pose(0.0)

# The painted parts: the line, and what hangs at the end of it.
func _build() -> void:
	var tex: Texture2D = load(Art.VINE) if ResourceLoader.exists(Art.VINE) else null
	# Cut one continuous painted stem into the existing bending rig. Eight
	# whole stems scaled to link height used to disappear at phone scale.
	for i in LINKS:
		var link := Sprite2D.new()
		if tex:
			link.texture = tex
			var strip := tex.get_height() * 0.68 / LINKS
			link.region_enabled = true
			link.region_rect = Rect2(0, i * strip, tex.get_width(), strip + 2.0)
			var s := length / (strip * LINKS)
			link.scale = Vector2(s * 0.47, s * 1.085)
			link.modulate = Color(1.32, 1.34, 1.26)
		link.centered = true
		segments.append(link)
		link_h.append(absf(link.scale.y))
		add_child(link)
	fruit = Sprite2D.new()
	if ResourceLoader.exists(Art.FRUIT):
		fruit.texture = load(Art.FRUIT)
		var fs := 78.0 / fruit.texture.get_height()
		fruit.scale = Vector2(fs, fs)
		fruit_mat = ShaderMaterial.new()
		fruit_mat.shader = load("res://shaders/glass.gdshader")
		fruit.material = fruit_mat
	add_child(fruit)

func _light_color() -> Color:
	return Color("9aebdd")

func grip_point() -> Vector2:
	return global_position + Vector2(sin(angle), cos(angle)) * length

func can_grab(_body: Node2D) -> bool:
	return rider == null

func over_ground() -> bool:
	var from := grip_point() + Vector2(0, 30)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 520), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func beckons(body: Node2D) -> bool:
	if rider != null or body == null or not can_grab(body):
		return false
	var chest := body.global_position + Vector2(0, -80)
	if not body.is_on_floor() and chest.distance_to(global_position) < length + 180.0:
		return true
	var side := -1.0 if chest.x < global_position.x else 1.0
	var tip := global_position + Vector2(sin(side * reach), cos(reach)) * length
	return body.global_position.distance_to(tip) < 240.0

func grab(body: CharacterBody2D) -> void:
	if rider != null:
		return
	rider = body
	body.suspended = true
	body.set("ride", self)
	ang_vel += clampf(body.velocity.x / length, -kick, kick)
	body.velocity = Vector2.ZERO
	AudioBed.play(catch_sound)
	Fx.ring(get_parent(), grip_point(), 130.0, Color(1.2, 1.5, 1.3, 0.8), 0.3)

func _physics_process(delta: float) -> void:
	var body := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if rider == null:
		_idle(delta, body)
		if body and can_grab(body) and _wants_catch(body) and _in_reach(body.global_position + Vector2(0, -90)):
			grab(body)
	else:
		var drive := Input.get_axis("move_left", "move_right") * pump
		ang_vel += (-sin(angle) * pull + drive) * delta
		ang_vel *= 0.993
		if absf(angle) > 1.08 and signf(ang_vel) == signf(angle):
			ang_vel *= 0.62
		angle = clampf(angle + ang_vel * delta, -1.15, 1.15)
		var end := grip_point()
		rider.global_position = end + Vector2(0, hang)
		rider.velocity = Vector2.ZERO
		if "facing" in rider and absf(ang_vel) > 0.12:
			rider.facing = signf(ang_vel)
		if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("burst"):
			_release()
	_pose(delta)

func _idle(delta: float, body: CharacterBody2D) -> void:
	var reaching := false
	if body and can_grab(body) and not bool(body.get("suspended")) and float(body.get("grab_lock")) <= 0.0 and not body.is_on_floor() and not Game.talking:
		var chest: Vector2 = body.global_position + Vector2(0, -90)
		if chest.distance_to(global_position) < length + 260.0:
			reaching = true
			var want := clampf(atan2(chest.x - global_position.x, chest.y - global_position.y), -reach, reach)
			var prev := angle
			angle = move_toward(angle, want, 1.75 * delta)
			ang_vel = (angle - prev) / maxf(delta, 0.001)
	if not reaching:
		phase += delta * 0.42
		var prev := angle
		angle = sin(phase) * reach
		ang_vel = (angle - prev) / maxf(delta, 0.001)

func _wants_catch(body: CharacterBody2D) -> bool:
	if bool(body.get("suspended")) or float(body.get("grab_lock")) > 0.0 or Game.talking or Game.revising:
		return false
	if body.is_on_floor():
		return false
	return true

func _in_reach(chest: Vector2) -> bool:
	var jumping := Input.is_action_pressed("jump") or Input.is_action_pressed("interact")
	var grip_r := 230.0 if jumping else 175.0
	var rope_r := 118.0 if jumping else 92.0
	if chest.distance_to(grip_point()) < grip_r:
		return true
	return _rope_distance(chest) < rope_r

func _rope_distance(point: Vector2) -> float:
	var a := global_position
	var along := grip_point() - a
	var denom := along.length_squared()
	if denom < 1.0:
		return point.distance_to(a)
	var u := clampf((point - a).dot(along) / denom, 0.15, 1.0)
	return point.distance_to(a + along * u)

func _pose(delta: float) -> void:
	var tip := Vector2(sin(angle), cos(angle)) * length
	var side := Vector2(cos(angle), -sin(angle))
	var bow := clampf(ang_vel, -1.4, 1.4) * length * 0.028
	for i in segments.size():
		var u := (float(i) + 0.5) / float(segments.size())
		var p := tip * u + side * sin(u * PI) * bow
		segments[i].position = p
		var tangent := tip + side * (bow * PI * cos(u * PI))
		if tangent.length_squared() > 0.001:
			segments[i].rotation = tangent.angle() - PI * 0.5
		var wind := 0.96 + sin(phase * 2.0 + u * 5.0) * 0.05
		segments[i].scale.y = link_h[i] * wind
	fruit.position = tip
	fruit.rotation = clampf(ang_vel, -1.0, 1.0) * 0.18
	tip_light.position = tip
	var near := 0.0
	var body := get_tree().get_first_node_in_group("player") as Node2D
	if body and rider == null and beckons(body):
		near = 1.0
	var beat := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006)
	_glow(near, beat, delta)
	if moth:
		moth.modulate.a = near
		moth.position = tip + Vector2(sin(phase * 3.0) * 28.0, -36.0 + cos(phase * 2.4) * 10.0)
		moth.scale = Vector2(0.22 * signf(cos(phase * 3.0) + 0.01), 0.22 * (0.3 + 0.7 * absf(sin(phase * 18.0))))

func _glow(near: float, beat: float, delta: float) -> void:
	if fruit_mat:
		fruit_mat.set_shader_parameter("pulse", lerpf(0.25, 1.0, near) * beat)
		fruit_mat.set_shader_parameter("soot", 0.0)
	tip_light.energy = lerpf(tip_light.energy, 0.35 + near * 0.7, 1.0 - exp(-6.0 * delta))

func _release() -> void:
	if rider == null:
		return
	var tangent := Vector2(cos(angle), -sin(angle))
	var body := rider
	body.suspended = false
	body.set("ride", null)
	body.set("grab_lock", 0.28)
	body.set("burst_used", false)
	# A vine has already carried them: letting go is a drop onto whatever the fruit
	# hangs over, with just enough shove to clear the lip. A ring keeps its speed.
	body.velocity = tangent * ang_vel * length * fling + Vector2(sin(angle) * 70.0, -90.0 - maxf(0.0, fling - 0.12) * 220.0)
	rider = null
	AudioBed.play(let_sound)

func _exit_tree() -> void:
	if rider == null:
		return
	rider.suspended = false
	rider.set("ride", null)
	rider = null
