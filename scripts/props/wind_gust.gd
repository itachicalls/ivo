class_name WindGust
extends Node2D

## Aster's attention, which is weather. A band of air that gathers, blows, and rests.
## While it blows it carries the keeper sideways. The cloak, held, sheds most of it.
## The node sits in the middle of the band.

var size := Vector2(1200, 520)
var way := 1.0
var strength := 340.0
var rest := 2.4
var gather := 0.7
var blow := 1.7
var clock := 0.0
var blowing := false
var motes: CPUParticles2D

func _ready() -> void:
	clock = fmod(absf(position.y) * 0.004, rest)
	motes = CPUParticles2D.new()
	if ResourceLoader.exists(Art.MOTE):
		motes.texture = load(Art.MOTE)
	motes.material = Art.unshaded(true)
	motes.emitting = false
	motes.amount = 46 if not Handset.on else 22
	motes.lifetime = 1.1
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(50, size.y * 0.5)
	motes.direction = Vector2(way, 0.04)
	motes.spread = 5.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = size.x * 0.75
	motes.initial_velocity_max = size.x * 1.05
	motes.scale_amount_min = 0.1
	motes.scale_amount_max = 0.26
	motes.color = Color(1.4, 1.3, 1.0, 0.5)
	motes.z_index = 14
	motes.position = Vector2(-way * size.x * 0.5, 0)
	add_child(motes)

func holds(body: Node2D) -> bool:
	if body == null:
		return false
	var to := body.global_position - global_position
	return absf(to.x) < size.x * 0.5 and absf(to.y + 80.0) < size.y * 0.5

func _physics_process(delta: float) -> void:
	if Game.talking or Game.revising:
		motes.emitting = false
		blowing = false
		return
	clock += delta
	var cycle := rest + gather + blow
	var at := fmod(clock, cycle)
	var was := blowing
	blowing = at > rest + gather
	# The air shows itself a breath before it pushes.
	motes.emitting = at > rest
	motes.speed_scale = 1.0 if blowing else 0.45
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	if blowing and not was and keeper and absf(keeper.global_position.y - global_position.y) < 900.0:
		AudioBed.play_at("chor_gust", global_position, -6.0, 1.15)
	if blowing and holds(keeper) and keeper.get("wind") != null:
		keeper.set("wind", way * strength)
