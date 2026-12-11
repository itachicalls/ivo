extends Node

signal travel_requested(room_id: String, entrance: String)
signal revised
signal health_changed
signal soot_changed
signal flags_changed
signal glints_changed

var glints := 0
var stopping := false
var health := 4
var health_max := 4
var soot := 1.0
var moth_burst := false
var syllables := 0
var calmed := 0
var shattered := 0
var deaths := 0
var shake_enabled := true
var music_enabled := true
var force_touch := false
var revising := false
## Someone is speaking, or a scene is being played out. Either way the keeper waits.
var talking: bool:
	get:
		return speaking or staged
	set(value):
		speaking = value
var speaking := false
## A staged scene holds the world between its lines, not only during them.
var staged := false
var travel_lock := 0.0
var trauma := 0.0

var room := "conservatory"
var checkpoint_room := "conservatory"
var checkpoint_pos := Vector2(420, 980)
var lantern_position := Vector2.ZERO
var lantern_radius := Feel.LANTERN_RADIUS
var lantern_energy := 1.0

var speech: Node = null
var director: Node = null

var flags := {
	"met_maren": false,
	"death_acknowledged": false,
	"saw_coat": false,
	"saw_letter": false,
	"shard_tombs": false,
	"mantis_defeated": false,
	"moth_burst": false,
	"cinder_following": false,
	"maren_witnessed": false,
	"orchard_open": false,
	"hint_leap": false,
	"hint_light": false,
	"hint_mantis": false,
	"hint_bridge": false,
	"hint_mirrors": false,
	# The second book.
	"prologue_seen": false,
	"weir_open": false,
	"met_verger": false,
	"pendulum": false,
	"aviary_sung": false,
	"aviary_true": false,
	"aviary_name_lost": false,
	"aviary_told": false,
	"shard_high": false,
	# The rest of the book.
	"ink_open": false,
	"sentence": false,
	"ribs_open": false,
	"quiet": false,
	"ribs_seen": false,
	"salt_open": false,
	"parry": false,
	"nursery_open": false,
	"lend": false,
	"lent_burst": false,
	"canopy_open": false,
	"ending_spoken": false,
	"ending_tended": false,
	"ending_shared": false,
	"cinder_kind": false,
}

func _process(delta: float) -> void:
	travel_lock = maxf(0.0, travel_lock - delta)
	lantern_energy = 0.28 + 0.72 * soot
	lantern_radius = Feel.LANTERN_RADIUS * (0.55 + 0.45 * soot)

func ask_travel(room_id: String, entrance: String) -> void:
	if travel_lock > 0.0 or revising:
		return
	travel_lock = 0.7
	travel_requested.emit(room_id, entrance)

func set_flag(key: String, value: bool = true) -> void:
	flags[key] = value
	if key == "moth_burst":
		moth_burst = value
	flags_changed.emit()
	SaveGame.write_save()

func set_checkpoint(room_id: String, pos: Vector2) -> void:
	checkpoint_room = room_id
	checkpoint_pos = pos
	SaveGame.write_save()

func add_trauma(amount: float) -> void:
	if shake_enabled:
		trauma = clampf(trauma + amount, 0.0, 1.0)

func hurt() -> void:
	health = maxi(0, health - 1)
	health_changed.emit()
	add_trauma(0.45)
	if health <= 0:
		revise()
	else:
		SaveGame.write_save()

func revise() -> void:
	if revising or staged:
		return
	revising = true
	deaths += 1
	health = health_max
	soot = 1.0
	health_changed.emit()
	revised.emit()

func note_soot() -> void:
	soot_changed.emit()

func mend(amount: int = 1) -> void:
	if health >= health_max:
		return
	health = mini(health_max, health + amount)
	health_changed.emit()

func take_glint(key: String) -> void:
	glints += 1
	soot = minf(1.0, soot + 0.12)
	if glints % 5 == 0:
		mend(1)
	glints_changed.emit()
	set_flag(key)

func hitstop(seconds: float) -> void:
	if stopping or seconds <= 0.0:
		return
	stopping = true
	Engine.time_scale = 0.06
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
	stopping = false
