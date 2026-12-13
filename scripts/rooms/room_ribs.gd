class_name RibsRoom
extends SomnaRoom

# Inside Aster. The city files what was not written down. Ivo is a smudge.
# A side chapel plays the memory of the hands that made him. Past the Auditors
# the Filing has one body, one lamp, and three seals on its record.

const HALL_FROM := 4560.0
const HALL_TO := 5700.0

var registrar: Registrar
var remembering := false

func compose() -> void:
	room_id = "ribs"
	room_size = Vector2(6600, 1500)
	ground_y = 1100
	var g := ground_y
	spawns = {
		"default": Vector2(240, g),
		"from_ink": Vector2(240, g),
		"from_salt": Vector2(6300, g),
	}
	tour = [Vector2(420, g), Vector2(1100, g), Vector2(2250, g - 70.0), Vector2(3060, g - 360.0), Vector2(4700, g), Vector2(5600, g)]
	grade(Color(0.72, 0.62, 0.66))
	sky(Art.SKY)
	backdrop(Art.RIBS_CITY, 0.4, 0.6, -10, 1700.0)
	view_top = ground_y + 26.0 - 0.6 * 1700.0 + 4.0
	haze(0.55, g - 80.0, 0.22, 3.0, -6, 420.0, Color(0.7, 0.45, 0.5))
	ground(-200, 2000, "ribs")
	ground(2500, 3700, "ribs")
	ground(4100, 6800, "ribs")
	pit_mist(2000, 2500)
	pit_mist(3700, 4100)
	# The first bank: what was put away, the chapel, and the first of the tall ones.
	checkpoint(360)
	var cabinet := listenable(Art.RIBS_CABINET, Vector2(660, g), 330.0, _cabinet_lines, 8.0)
	cabinet.freeze()
	lamp(Vector2(660, g - 250.0), Color("e8b0a0"), 0.3, 260.0)
	var chapel := Interactable.new()
	chapel.position = Vector2(1050, g)
	add_child(chapel)
	chapel.setup(Art.MAREN, 260, PackedStringArray())
	chapel.turns = true
	chapel.source = _chapel_lines
	chapel.after = _memory
	chapel.freeze()
	if chapel.art:
		chapel.art.modulate = Color(1.0, 0.86, 0.9, 0.82)
	lamp(Vector2(1050, g - 300), Color("e8b0a0"), 0.5, 380.0)
	var first := Auditor.new()
	first.position = Vector2(1600, g)
	first.span = 160.0
	add_child(first)
	ledge(Art.LEDGE_RIBS, 2250, g - 70.0, 280.0, true, 0.04)
	glints([Vector2(2170, g - 190.0), Vector2(2250, g - 220.0), Vector2(2330, g - 190.0)])
	# The second bank: another of the tall ones, and a page put up where they do not look.
	var second := Auditor.new()
	second.position = Vector2(3100, g)
	second.span = 200.0
	second.dir = 1.0
	add_child(second)
	ledge(Art.LEDGE_RIBS, 2760, g - 180.0, 250.0, true, 0.04)
	ledge(Art.LEDGE_RIBS, 3060, g - 360.0, 260.0, true, 0.04)
	page("ribs", Vector2(3060, g - 364.0))
	glints([Vector2(3420, g - 150.0), Vector2(3520, g - 170.0)])
	var raft := drift_ledge(Art.LEDGE_RIBS, 3900, g - 50.0, 230.0, Vector2(70, 0), 5.0, 0.04)
	# The leaps this room asks for.
	stand(Vector2(1900, g), 100.0, false)
	stand(Vector2(2250, g - 70.0), 117.0)
	stand(Vector2(2600, g), 100.0)
	stand(Vector2(2700, g), 60.0, false)
	stand(Vector2(2760, g - 180.0), 105.0)
	stand(Vector2(3060, g - 360.0), 109.0)
	stand(Vector2(3600, g), 100.0, false)
	stand(Vector2(3900, g - 50.0), 96.0, true, raft, Vector2(-70, 0))
	stand(Vector2(3900, g - 50.0), 96.0, true, raft, Vector2(70, 0))
	stand(Vector2(4200, g), 100.0)
	# The hall of record.
	checkpoint(4270)
	var seals: Array[WaxSeal] = []
	var closed := bool(Game.flags.get("registrar", false))
	for x: float in [4760.0, 5130.0, 5500.0]:
		# Each seal is pinned to the top of a cabinet of record.
		standing(Art.RIBS_CABINET, x, 470.0, 2, int(x) % 2 == 0).modulate = Color(0.82, 0.78, 0.86)
		if closed:
			continue
		var seal := WaxSeal.new()
		seal.position = Vector2(x, g - 230.0)
		add_child(seal)
		seals.append(seal)
	registrar = Registrar.new()
	registrar.position = Vector2(5980, g)
	registrar.sweep_from = HALL_FROM
	registrar.sweep_to = HALL_TO
	add_child(registrar)
	for seal in seals:
		registrar.bind(seal)
	registrar.folded_now.connect(_record_closed)
	lamp(Vector2(5980, g - 520.0), Color("e8b0a0"), 0.35, 520.0)
	exit_to(Rect2(-40, g - 420, 120, 520), "ink", "from_ribs")
	gate_to(6470, "salt", "from_ribs", _door_open)
	fireflies(Color(1.2, 0.7, 0.65, 0.55), 0.4)

func _door_open() -> bool:
	return bool(Game.flags.get("quiet", false)) and bool(Game.flags.get("registrar", false))

func _cabinet_lines() -> PackedStringArray:
	return PackedStringArray([
		"A drawer, left open. One shoe, the size of a hand.",
		"It is filed under weather.",
	])

func _chapel_lines() -> PackedStringArray:
	if not Game.flags.get("quiet", false):
		Game.set_flag("quiet")
		Game.set_flag("ribs_seen")
		AudioBed.play("span")
	return PackedStringArray([
		"Younger hands. She builds a mask.",
		"She closes her hand on a word and will not open it.",
		"The cloak, held, and the feet kept slow. That is how a smudge is not filed.",
	])

## The memory she locked, played once, without her permission.
func _memory() -> void:
	if remembering or bool(Game.flags.get("hands_seen", false)):
		return
	var d := Game.director as Director
	if d == null:
		return
	remembering = true
	Game.set_flag("hands_seen")
	d.open()
	d.look(Vector2(1050, ground_y - 163), 2.36, 1.1)
	d.gesture(-0.65)
	await d.wait(1.28)
	await d.panels([{
		"art": Art.PANEL_HANDS,
		"lines": [
			"#A memory, playing without her permission.",
			"#The mask first. Then the cloak. The lantern last, to keep the word in.",
			"#She did not make a mouth.",
		],
		"start": Vector2(0.76, 0.56), "focus": Vector2(0.52, 0.56),
		"from": 1.55, "to": 1.08, "move": 8.5, "sound": "whisper", "quiet": 0.5, "silence_on": 2,
	}])
	d.close()
	remembering = false

func _record_closed() -> void:
	aside(Vector2(5700, ground_y - 560.0), "The record is closed. It has no line for you.", 4.2)

func _process(_delta: float) -> void:
	var g := ground_y
	if bool(Game.flags.get("quiet", false)) and player_near(1180, 1440):
		whisper("hint_quiet", Vector2(1320, g - 320.0), "Hold %s and walk slowly. What was not written is not seen." % InputDevice.guard_word())
	if registrar and not registrar.folded and player_near(4300, 4640):
		whisper("hint_seals", Vector2(4560, g - 360.0), "Three seals hold the record shut. Break one, or melt it, while the eye is elsewhere.")
	if not bool(Game.flags.get("quiet", false)) and player_near(6200, 6600):
		whisper("hint_ribs_door", Vector2(6300, g - 340.0), "The door is filed shut. Something behind you has not been seen.")
