class_name GameCamera
extends Camera2D

var look := 0.0
var drop := 0.0
## A staged scene may ask the camera to look at a place instead of at the keeper.
var staged := false
var stage_point := Vector2.ZERO
var stage_zoom := 1.0
var start_point := Vector2.ZERO
var start_zoom := 1.0
var elapsed := 0.0
var duration := 0.0
var home := Vector2.ZERO
var zoom_now := 1.0
var base_zoom := 1.0

func _ready() -> void:
	position = Vector2(0, -210)
	zoom = Vector2.ONE
	position_smoothing_enabled = true
	position_smoothing_speed = 6.5
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	make_current()

## Look at a place in the world, closer or wider, until let go.
func hold(point: Vector2, closeness: float = 1.0, seconds: float = 1.05) -> void:
	_begin_move(seconds)
	staged = true
	stage_point = point
	stage_zoom = closeness

func let_go(seconds: float = 0.78) -> void:
	if not staged:
		return
	_begin_move(seconds)
	staged = false
	stage_zoom = base_zoom

func _begin_move(seconds: float) -> void:
	# A second mark may arrive halfway through the first move.
	start_point = get_screen_center_position()
	start_zoom = zoom.x
	elapsed = 0.0
	duration = maxf(0.01, seconds)
	position_smoothing_enabled = false

## Each room says how it wants to be framed: how wide, and how far above the keeper.
func frame(room_zoom: float, lift: float) -> void:
	base_zoom = room_zoom
	home = Vector2(0, -210.0 - lift)
	position = home
	look = 0.0
	drop = 0.0
	offset = Vector2.ZERO
	position_smoothing_enabled = true
	staged = false
	duration = 0.0
	stage_zoom = base_zoom
	zoom_now = base_zoom * _hand_factor()
	zoom = Vector2(zoom_now, zoom_now)

func _physics_process(delta: float) -> void:
	var body := get_parent() as Ivo
	if body == null:
		return
	Game.trauma = maxf(0.0, Game.trauma - delta * 1.7)
	var ahead := 70.0 if Handset.on and Handset.portrait() else 190.0
	var lead := body.facing * (ahead * 0.7) + clampf(body.velocity.x * 0.12, -60.0, 60.0)
	look = lerpf(look, lead, 1.0 - exp(-2.2 * delta))
	drop = lerpf(drop, clampf(body.velocity.y * 0.06, -30.0, 110.0), 1.0 - exp(-4.0 * delta))
	var shake := Vector2.ZERO
	if Game.shake_enabled:
		var mag := Game.trauma * Game.trauma * 22.0
		shake = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * mag
	var cap := 70.0 if Handset.on and Handset.portrait() else 190.0
	var follow := Vector2(clampf(look, -cap, cap), drop)
	var goal := base_zoom * _hand_factor()
	if duration > 0.0:
		elapsed = minf(duration, elapsed + delta)
		var u := smoothstep(0.0, duration, elapsed)
		# A staged frame has a composition of its own, not the phone's gameplay crop.
		if staged:
			var view := get_viewport_rect().size
			goal = stage_zoom * minf(view.x / 1760.0, view.y / 1080.0)
		zoom_now = lerpf(start_zoom, goal, u)
		var target := stage_point if staged else body.global_position + home
		global_position = start_point.lerp(target, u)
		# Camera2D applies offset *after* room limits. Ease it back separately
		# so the keeper doesn't jump a full look-ahead at the ends of a room.
		offset = Vector2.ZERO if staged else follow * u
		if not staged and elapsed >= duration:
			duration = 0.0
			position = home
			offset = follow
			position_smoothing_enabled = true
			reset_smoothing()
	else:
		offset = follow + shake
		zoom_now = lerpf(zoom_now, goal, 1.0 - exp(-2.4 * delta))
	zoom = Vector2(zoom_now, zoom_now)

## A phone shows the same rooms as a desk, so without this the keeper is a speck. Closer on a short glass, and closer still when the glass is tall.
func _hand_factor() -> float:
	if not Handset.on:
		return 1.0
	var view := get_viewport().get_visible_rect().size
	if view.x < 8.0 or view.y < 8.0:
		return 1.0
	if Handset.portrait():
		return clampf(maxf(view.x / 720.0, view.y / 980.0), 1.35, 4.0)
	return clampf(view.y / 640.0, 1.28, 2.05)
