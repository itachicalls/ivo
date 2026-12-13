class_name Cue
extends Node2D

# One sentence, on the thing you can use, for as long as you can use it.
# The room's poetry still happens once. This is the part that names the key.

var label: Label
var backing: Sprite2D
var shown := 0.0
var text := ""

func _ready() -> void:
	top_level = true
	z_index = 40
	if ResourceLoader.exists(Art.MIST_POOL):
		backing = Sprite2D.new()
		backing.texture = load(Art.MIST_POOL)
		backing.centered = true
		backing.material = Art.unshaded()
		backing.modulate = Color(0.04, 0.015, 0.07, 0.0)
		add_child(backing)
	label = Label.new()
	# Keep the ink and lettering legible as the lantern swings past the cue.
	label.material = Art.unshaded()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = Vector2(780, 90)
	label.position = Vector2(-390, -56)
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color("f6e2b0"))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.015, 0.08, 0.92))
	label.add_theme_constant_override("outline_size", 8)
	if ResourceLoader.exists("res://assets/fonts/CormorantGaramond-Regular.ttf"):
		label.add_theme_font_override("font", load("res://assets/fonts/CormorantGaramond-Regular.ttf"))
	add_child(label)

func _process(delta: float) -> void:
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	var line := ""
	var at := Vector2.ZERO
	if keeper and not Game.talking and not Game.revising and not _voice_busy():
		var found: Array = _find(keeper)
		line = String(found[0])
		at = found[1] as Vector2
	var want := 1.0 if line != "" else 0.0
	shown = lerpf(shown, want, 1.0 - exp(-8.0 * delta))
	if line != "":
		text = line
		# Low anchors (a letter, seed or swinging grip) put the type across
		# the mask. Leave room for two lines above the keeper's silhouette.
		at.y = minf(at.y, keeper.global_position.y - 274.0)
		global_position = at
		Handset.hold_on_screen(self, label, 780.0, 90.0)
	label.text = text
	label.modulate.a = shown
	if backing and backing.texture:
		var w := label.size.x * 1.12
		var h := 160.0
		backing.scale = Vector2(w / backing.texture.get_width(), h / backing.texture.get_height())
		backing.modulate.a = shown * 0.92

func _voice_busy() -> bool:
	var voice := Game.speech as Speech
	return voice != null and voice.active

func _find(keeper: Node2D) -> Array:
	if bool(keeper.get("suspended")):
		var ride := keeper.get("ride") as SwingVine
		var line := "Hold on. The ring is carrying you." if ride is PerchRing else "Hold on. The vine is carrying you."
		if ride and ride.over_ground():
			line = "Leap with %s to let go." % InputDevice.jump_word()
		return [line, keeper.global_position + Vector2(0, -250)]
	var vine := _vine(keeper)
	if vine:
		if vine is PerchRing:
			return ["Leap with %s. The lantern will catch the ring." % InputDevice.jump_word(), vine.grip_point() + Vector2(0, -150)]
		return ["Leap with %s. The vine will catch you." % InputDevice.jump_word(), vine.grip_point() + Vector2(0, -78)]
	var ear := keeper.call("talk_target") as Node2D
	if ear:
		var tall := 140.0
		var own: Variant = ear.get("tall")
		if own is float:
			tall = own
		elif ear is CinderFollow:
			tall = CinderFollow.TALL
		return [InputDevice.listen_prompt(), ear.global_position + Vector2(0, -tall - 56.0)]
	var pool := _reflection(keeper)
	if pool:
		return ["Hold %s on the reflection." % InputDevice.lantern_word(), pool.hit_center() + Vector2(0, -120)]
	var chime := _near_group(keeper, "chime", 170.0)
	if chime:
		var fruit_at: Vector2 = chime.global_position + Vector2(0, (chime as ChimeFruit).stem)
		return ["Press %s to ring it." % InputDevice.strike_word(), fruit_at + Vector2(0, -60)]
	var thorn := _near_group(keeper, "thorn", 150.0)
	if thorn and (thorn as Bramble).open < 0.45:
		return ["Hold %s on the thorns." % InputDevice.lantern_word(), thorn.global_position + Vector2(0, -130)]
	var glass := _near_group(keeper, "mirror", 190.0)
	if glass and not (glass as GlassMirror).locked:
		return ["Hold %s on the glass." % InputDevice.lantern_word(), glass.global_position + Vector2(0, -150)]
	var seed := _near_group(keeper, "seed", 170.0)
	if seed and not (seed as LightSeed).kept and (seed as LightSeed).lit < 0.85:
		return ["Hold %s on the seed, then leave it burning." % InputDevice.lantern_word(), seed.global_position + Vector2(0, -120)]
	if not Game.flags.get("hands_answered", false):
		var foe := _near_group(keeper, "foe", 420.0)
		if foe:
			return ["Hold %s. The cloak catches a blow. %s throws a shard of light." % [InputDevice.guard_word(), InputDevice.throw_word()], keeper.global_position + Vector2(0, -210)]
	return ["", Vector2.ZERO]

func _vine(keeper: Node2D) -> SwingVine:
	var best: SwingVine = null
	var best_d := 100000.0
	for n in get_tree().get_nodes_in_group("vine"):
		var vine := n as SwingVine
		if vine == null or not vine.beckons(keeper):
			continue
		var d := keeper.global_position.distance_to(vine.grip_point())
		if d < best_d:
			best = vine
			best_d = d
	return best

# A reflection ahead of him, within the lantern's reach, that nothing is holding yet.
func _reflection(keeper: Node2D) -> HangingCage:
	if not keeper.is_on_floor():
		return null
	var facing := float(keeper.get("facing"))
	var best: HangingCage = null
	var best_d := 440.0
	for n in get_tree().get_nodes_in_group("reflection"):
		var one := n as HangingCage
		if one == null or one.is_held():
			continue
		var to := one.hit_center() - keeper.global_position
		var ahead := to.x * facing
		if ahead > 0.0 and ahead < best_d and absf(to.y) < 240.0:
			best = one
			best_d = ahead
	return best

func _near_group(keeper: Node2D, group: String, reach: float) -> Node2D:
	var best: Node2D = null
	var best_d := reach
	for n in get_tree().get_nodes_in_group(group):
		if not n is Node2D:
			continue
		if group == "foe" and (n is MourningPear or n is Chorister or n.get("calmed") == true or n.get("folded") == true):
			continue
		var at := n as Node2D
		var d := absf(keeper.global_position.x - at.global_position.x) + absf(keeper.global_position.y - at.global_position.y) * 0.45
		if d < best_d:
			best = at
			best_d = d
	return best
