class_name PaintRig
extends Node2D

const Plate := preload("res://scripts/anim/enemy_plate.gd")
var body: Plate
var phase := 0.0
var paw := Vector2.ZERO
var dip := 0.0
var nip := 0.0

func build(path: String, pixel_height: float, cut: Plate.Cut) -> void:
	# The hound's painted feet end nearly a fifth of a canvas above its edge.
	body = Plate.new(path, pixel_height, cut, Vector2(0.5, 0.81 if cut == Plate.Cut.HOUND else 0.99))
	add_child(body)
	phase = global_position.x * 0.017

func set_flash(amount: float) -> void:
	body.mat.set_shader_parameter("flash", amount)

func set_ember(color: Color) -> void:
	body.mat.set_shader_parameter("ember", Vector3(color.r, color.g, color.b))

func animate(delta: float, speed: float, mood: float, length: float, side: float, squash: float) -> void:
	phase += delta * (2.1 + mood * 4.0)
	paw = body.step(delta, speed, length)
	nip = Plate.nip(get_parent())
	scale = Vector2(body.facing(side, delta) * (2.0 - squash), squash)
	dip = absf(paw.y) * length * 0.065
	body.position.y = -dip

func pose(head: Vector2, tail: Vector2, reach: float, bound := 0.0) -> void:
	var swing := paw.x * reach
	var lift := paw.y * reach * 0.62
	body.bend(head + Vector2(nip * 9.0, -nip * 3.0), tail,
		Vector2(swing - bound, dip - maxf(0.0, lift)),
		Vector2(-swing + bound, dip + minf(0.0, lift)))
