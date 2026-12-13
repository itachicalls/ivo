class_name MourningPear
extends Node2D

# Not a foe. A grief with roots. Each mirror Ivo wakes shows it more of
# itself, and it thrashes harder before it finally opens.

const TALL := 520.0

var mirrors: Array[GlassMirror] = []
var seed: Interactable
var timer := 2.2
var telegraph := 0.0
var live := 0.0
var side := 1
var root: Sprite2D
var opened := false
var sprite: PaintRig.Plate
var light: PointLight2D
var seen := 0
var shudder := 0.0
var birth_light := 0.0
var glass_timer := 3.0
var brood_timer := 2.0
var t := 0.0
var heart := 0.0
var unfurl := 0.0
var sweep_col: CollisionShape2D

## She fills the room. Once she has opened, the heart stops hearing her.
var looms := true
var asleep: bool:
	get:
		return opened

func _ready() -> void:
	add_to_group("foe")
	z_index = 3
	sprite = PaintRig.Plate.new(Art.PEAR, TALL, PaintRig.Plate.Cut.PEAR)
	sprite.position = Vector2(0, 26)
	add_child(sprite)
	light = PointLight2D.new()
	light.color = Color("ff9a45")
	light.energy = 0.7
	light.position = Vector2(0, -250)
	if ResourceLoader.exists(Art.COOKIE):
		light.texture = load(Art.COOKIE)
		light.texture_scale = 2.6
	add_child(light)
	root = Sprite2D.new()
	root.z_index = 6
	root.modulate.a = 0.0
	if ResourceLoader.exists(Art.ROOT):
		root.texture = load(Art.ROOT)
		root.scale = Vector2(760.0 / root.texture.get_width(), 0.75)
	root.position = Vector2(0, -22)
	add_child(root)
	var area := Area2D.new()
	area.name = "Sweep"
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(720, 44)
	sweep_col = CollisionShape2D.new()
	sweep_col.shape = shape
	sweep_col.position = Vector2(0, -22)
	area.add_child(sweep_col)
	add_child(area)

func bind(list: Array[GlassMirror]) -> void:
	mirrors = list

func _ready_seed() -> void:
	seed = Interactable.new()
	seed.position = Vector2(0, -6)
	seed.setup(Art.SHARD, 70, PackedStringArray())
	seed.source = _seed_lines
	seed.visible = false
	add_child(seed)

func _seed_lines() -> PackedStringArray:
	return PackedStringArray(["A child's pulse, unfinished."])

func lit_count() -> int:
	var count := 0
	for mirror in mirrors:
		if mirror.locked:
			count += 1
	return count

func _process(delta: float) -> void:
	t += delta
	if seed == null:
		_ready_seed()
	var lit := lit_count()
	if lit > seen:
		seen = lit
		shudder = 1.0
		Game.add_trauma(0.35)
		AudioBed.play("pear_hit")
		Art.sparks(get_parent(), global_position + Vector2(0, -260), 20, Color(1.9, 1.2, 0.6), 320.0, 0.8)
	shudder = maxf(0.0, shudder - delta * 1.4)
	var player := get_tree().get_first_node_in_group("player") as Ivo
	if sprite and sprite.texture:
		if opened:
			unfurl = minf(1, unfurl + delta * 0.68)
		heart += delta * lerpf(2.2 + float(seen) * 1.3, 1.3, unfurl)
		var beat := sin(heart) + 0.27 * sin(2 * heart - 0.7)
		var draw := (1.0 - smoothstep(0, 0.55, telegraph)) if telegraph > 0 and not opened else 0.0
		var snap := smoothstep(0, 0.4, live) if not opened else 0.0
		var recoil := 24 * snap - 16 * draw
		var stem := Vector2(side * recoil + 7 * sin(heart - 0.8), 6 * beat + 21 * unfurl)
		var heart_width := beat * (26 + seen * 9) + shudder * sin(t * 46) * 56
		var spread := 15 * unfurl + birth_light * 8
		sprite.bend(stem, Vector2(heart_width + 32 * unfurl, -heart_width * 0.75),
			Vector2(-spread - (recoil if side < 0 else 0), -7 * draw),
			Vector2(spread + (recoil if side > 0 else 0), -7 * draw))
		var lean := 0.0
		if player and not opened:
			lean = clampf((player.global_position.x - global_position.x) * 0.00006, -0.05, 0.05)
		sprite.rotation = lerpf(sprite.rotation, lean + shudder * sin(t * 39.0) * 0.03, 0.1)
	light.energy = 0.55 + float(seen) * 0.22 + sin(t * 3.0) * 0.08 + birth_light
	var woke := not mirrors.is_empty() and lit >= mirrors.size()
	if woke and not opened:
		opened = true
		seed.visible = not Game.flags.get("cinder_following", false)
		seed.after = Callable(self, "note_spoken")
		AudioBed.play("mirror")
		for node in get_tree().get_nodes_in_group("calmable"):
			if node.has_method("soothe"):
				node.soothe()
	if opened:
		root.modulate.a = 0.0
		($Sweep as Area2D).monitoring = false
		if Game.flags.get("cinder_following", false):
			modulate = modulate.lerp(Color(1.15, 1.05, 0.9), 0.05)
		return
	if Game.talking or Game.revising or player == null:
		return
	_roots(delta, player)
	if seen >= 1:
		glass_timer -= delta
		if glass_timer <= 0.0:
			glass_timer = 2.6 if seen == 1 else 1.7
			var fall := GlassFall.new()
			fall.floor_y = global_position.y
			fall.position = Vector2(player.global_position.x + player.velocity.x * 0.4, global_position.y - 640.0)
			get_parent().add_child(fall)
	if seen >= 2:
		brood_timer -= delta
		if brood_timer <= 0.0:
			brood_timer = 7.0
			var alive := 0
			for node in get_tree().get_nodes_in_group("calmable"):
				if node is Wickling and not (node as Wickling).calmed:
					alive += 1
			if alive < 2:
				var wick := Wickling.new()
				var way := -1.0 if player.global_position.x > global_position.x else 1.0
				wick.position = Vector2(global_position.x + way * 380.0, global_position.y - 4.0)
				get_parent().add_child(wick)
				Art.sparks(get_parent(), wick.position + Vector2(0, -30), 12, Color(1.8, 0.8, 0.4), 200.0, 0.6)

func _roots(delta: float, player: Node2D) -> void:
	timer -= delta
	var sweep := $Sweep as Area2D
	var reach := 560.0
	if telegraph > 0.0:
		telegraph -= delta
		root.modulate = Color(1.5, 0.9, 0.8, 0.35 + sin(telegraph * 30.0) * 0.2)
		root.position = Vector2(reach * side, -22.0 + sin(telegraph * 50.0) * 2.0)
		root.scale.x = absf(root.scale.x) * side
		if telegraph <= 0.0:
			live = 0.4
			sweep.monitoring = true
			AudioBed.play_at("pear_root", global_position)
			sweep_col.position.x = reach * side
			Game.add_trauma(0.22)
			Art.sparks(get_parent(), global_position + Vector2(reach * side, -10), 14, Color(1.2, 0.9, 1.4, 0.7), 240.0, 0.5)
	elif live > 0.0:
		live -= delta
		root.modulate = Color(1.3, 1.0, 1.0, 1.0)
		root.position.y = -40.0 - sin((0.4 - live) / 0.4 * PI) * 26.0
		for body in sweep.get_overlapping_bodies():
			if body is Ivo:
				(body as Ivo).hurt_from(global_position + Vector2(reach * side, 0))
		if live <= 0.0:
			sweep.monitoring = false
			root.modulate.a = 0.0
			timer = maxf(0.7, 1.9 - float(seen) * 0.45)
	elif timer <= 0.0:
		side = -1 if player.global_position.x < global_position.x else 1
		telegraph = maxf(0.5, 0.8 - float(seen) * 0.1)
		AudioBed.play_at("pear_groan", global_position)

func note_spoken() -> void:
	if Game.flags.get("cinder_following", false):
		return
	var d := Game.director as Director
	if d == null or not get_parent() is PearRoom:
		Game.set_flag("cinder_following")
		return
	_born(d)

# The seed has been asked. The light stands up, and she is in it.
func _born(d: Director) -> void:
	d.open()
	AudioBed.hush(5.2)
	d.look(global_position + Vector2(0, -205), 1.84, 1.7)
	await d.lead(global_position.x - 148.0, 1.6)
	if not is_inside_tree():
		return
	var keeper := get_tree().get_first_node_in_group("player") as Ivo
	if keeper:
		keeper.facing = 1.0
	d.gesture(1.0)
	var pulse := create_tween().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(self, "birth_light", 0.24, 0.66)
	pulse.tween_property(self, "birth_light", -0.74, 1.55)
	AudioBed.play("seed", -6.0)
	await d.wait(0.68)
	seed.visible = false
	for actor in get_tree().get_nodes_in_group("talkable"):
		if actor is CinderFollow:
			actor.emerge(global_position)
	Game.set_flag("cinder_following")
	AudioBed.play("birth", -4.0)
	d.look(global_position + Vector2(-14, -141), 2.42, 2.3)
	await d.wait(1.72)
	d.gesture(0.25)
	await d.say(global_position, PackedStringArray(["*You opened me once already.", "*You smell like the story."]))
	if not is_inside_tree():
		return
	# She is already on his trailing side when they turn for home.
	if keeper:
		keeper.facing = -1.0
	d.close()
	var room := get_parent()
	if room is SomnaRoom:
		AudioBed.set_room((room as SomnaRoom).room_id)
