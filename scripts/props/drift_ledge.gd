class_name DriftLedge
extends AnimatableBody2D

var origin := Vector2.ZERO
var travel := Vector2(0, 0)
var period := 5.0
var t := 0.0

func _ready() -> void:
	sync_to_physics = true

func _physics_process(delta: float) -> void:
	t += delta
	var u := sin(t * TAU / maxf(0.5, period))
	position = origin + travel * u
