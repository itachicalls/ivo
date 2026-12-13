extends Node

signal travel_requested(room_id: String, entrance: String)
signal revised
signal health_changed
signal soot_changed
signal flags_changed
signal glints_changed
signal craft_changed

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
## What the cloak has learned. Ranks run 0..3. Influence at 3 does not let go.
var craft_xp := 0
var craft_next := 8
var craft_points := 0
var rank_influence := 0
var rank_ward := 0
var rank_moth := 0
var rank_shard := 0
var shards := 3
var shard_fill := 0.0
var shake_enabled := true
var music_enabled := true
var levels := {"Music": 100, "Air": 100, "Sfx": 100}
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
	if shards < shards_max():
		shard_fill += delta
		if shard_fill >= 2.7:
			shard_fill = 0.0
			shards += 1
			craft_changed.emit()
	else:
		shard_fill = 0.0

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

## How far the light leans. Kept fears warm it. Felled ones darken it.
func temper() -> float:
	var n := calmed + shattered
	if n <= 0:
		return 0.0
	return clampf(float(calmed - shattered) / float(n), -1.0, 1.0)

func calm_span() -> float:
	if influence_mastered():
		return 99999.0
	return 36.0 + float(rank_influence) * 18.0

func influence_mastered() -> bool:
	return rank_influence >= 3

func shards_max() -> int:
	return 3 + rank_shard

func ward_drain() -> float:
	return 0.28 * (1.0 - 0.18 * float(rank_ward))

func ward_chip() -> float:
	return 0.3 * (1.0 - 0.2 * float(rank_ward))

func tend() -> void:
	calmed += 1
	_grant(3)

func fell() -> void:
	shattered += 1
	_grant(2)

func _grant(amount: int) -> void:
	craft_xp += amount
	while craft_xp >= craft_next:
		craft_xp -= craft_next
		craft_points += 1
		craft_next = mini(22, craft_next + 2)
	craft_changed.emit()

func spend(which: int) -> bool:
	if craft_points <= 0:
		return false
	match which:
		0:
			if rank_influence >= 3:
				return false
			rank_influence += 1
		1:
			if rank_ward >= 3:
				return false
			rank_ward += 1
		2:
			if rank_moth >= 3:
				return false
			rank_moth += 1
		3:
			if rank_shard >= 3:
				return false
			rank_shard += 1
			shards = mini(shards_max(), shards + 1)
		_:
			return false
	craft_points -= 1
	craft_changed.emit()
	SaveGame.write_save()
	return true

func take_shard() -> bool:
	if shards <= 0:
		return false
	shards -= 1
	craft_changed.emit()
	return true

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
