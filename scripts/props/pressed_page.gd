class_name PressedPage
extends Interactable

## One page of the bedtime story, pressed with a flower and left where few would walk.
## Read once, it is kept: the pause remembers it, and the cloak learns a little.

var id := ""
var glow: PointLight2D
var lift := 0.0

func place(which: String) -> void:
	id = which
	setup(Art.PRESSED_PAGE, 78.0, PackedStringArray(), -30.0)
	voice = "letter"
	source = _lines
	after = _kept
	if art:
		art.material = Art.unshaded()
	glow = PointLight2D.new()
	glow.color = Color("f0c27a")
	glow.energy = 0.5
	glow.position = Vector2(0, -70)
	if ResourceLoader.exists(Art.COOKIE):
		glow.texture = load(Art.COOKIE)
		glow.texture_scale = 0.55
	add_child(glow)
	_dress()

func _lines() -> PackedStringArray:
	return Pages.lines(id)

func _kept() -> void:
	if Pages.found(id):
		return
	Game.set_flag("page_" + id)
	Game._grant(4)
	Game.mend(1)
	AudioBed.play_at("glint", global_position)
	Fx.ring(get_parent(), global_position + Vector2(0, -70), 220.0, Color(1.5, 1.25, 0.8, 0.8), 0.6)
	Fx.moths(get_parent(), global_position + Vector2(0, -70), 5, Color(1.4, 1.2, 0.9))
	_dress()

func _dress() -> void:
	var kept := Pages.found(id)
	if art:
		art.modulate = Color(0.78, 0.74, 0.86, 0.8) if kept else Color(1.2, 1.12, 1.0)
	if glow:
		glow.energy = 0.16 if kept else 0.5

func _process(delta: float) -> void:
	super._process(delta)
	lift += delta
	if art:
		art.position.y = -30.0 + sin(lift * 1.4) * 6.0
	if glow and not Pages.found(id):
		glow.energy = 0.42 + sin(lift * 2.2) * 0.1
