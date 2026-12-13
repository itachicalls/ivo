extends RefCounted
## Marks are measured from the walked floor, never from the viewport. Start on
## solid ground before the first attack, not at the instant the room loads.
const MARKS := {
	"tombs": [2320, 2520, "mantis_defeated"],
	"pear": [260, 465, "cinder_following"],
	"choir": [190, 355, "aviary_sung"],
	"ribs": [4220, 4420, "registrar"],
	"salt": [3040, 3270, "parry"],
	"nursery": [3320, 3440, "draft_done"],
}

static func ready_for(room: SomnaRoom) -> bool:
	if not MARKS.has(room.room_id):
		return false
	var mark: Array = MARKS[room.room_id]
	return not Game.flags.get("met_" + room.room_id, false) and not Game.flags.get(mark[2], false)

static func try_start(room: SomnaRoom, keeper: Ivo, d: Director) -> bool:
	if Game.talking or Game.revising or d.showing() or not keeper.is_on_floor():
		return false
	if keeper.suspended or keeper.sentence_t > 0.0 or keeper.strike_t > 0.0 or keeper.hurt_t > 0.0:
		return false
	var mark: Array = MARKS[room.room_id]
	var p := keeper.global_position
	var g := room.ground_y
	if p.x < mark[0] or p.x > mark[1] or absf(p.y - g) > 16.0:
		return false
	if not ready_for(room):
		return true
	# Each move has a subject, a travel time, then a rest for the eye.
	var shots: Array
	match room.room_id:
		"tombs":
			shots = [
				_mark(Vector2(2850, g - 220), 1.32, 0.84, 0.14, "bell", -0.4),
				_mark(Vector2(3220, g - 142), 2.34, 0.68, 0.72, "mantis_voice", -0.8),
			]
		"pear":
			shots = [
				_mark(Vector2(710, g - 235), 1.5, 0.84, 0.22, "mirror", 0.6),
				_mark(Vector2(1770, g - 325), 1.28, 1.62, 0.86, "pear_groan", 0.1),
			]
		"choir":
			shots = [
				_mark(Vector2(1220, g - 370), 1.04, 1.35, 0.2, "pane_listen", 0.55),
				_mark(Vector2(1990, g - 962), 1.24, 1.45, 0.94, "chor_song", 0.0),
			]
		"ribs":
			shots = [
				_mark(Vector2(5100, g - 235), 1.58, 1.32, 0.18, "letter", -0.5),
				_mark(Vector2(5720, g - 316), 1.24, 1.15, 0.75, "door", -0.95),
			]
		"salt":
			# The same pool of light, with two keepers at its edges.
			shots = [
				_mark(Vector2(3290, g - 170), 2.15, 0.95, 0.48, "coat", 0.8),
				_mark(Vector2((p.x + 3950) * 0.5, g - 188), 1.49, 1.26, 0.84, "step_wood", 0.0),
			]
		"nursery":
			shots = [
				_mark(Vector2(p.x - 40, g - 125), 2.5, 0.8, 0.48, "", 0.6),
				_mark(Vector2(4090, g - 178), 1.96, 1.45, 0.9, "wick_voice", -0.45),
			]
	if shots.is_empty():
		return false
	Game.set_flag("met_" + room.room_id)
	d.reveal(shots)
	return true

static func _mark(point: Vector2, lens: float, move: float, rest: float, sound: String, offer: float) -> Dictionary:
	return {"point": point, "lens": lens, "move": move, "rest": rest, "sound": sound, "offer": offer}
