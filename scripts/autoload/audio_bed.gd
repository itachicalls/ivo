extends Node
## Every sound in the game: the music of each place, the air of each place, and the effects.
## All of it is cut from free-licensed recordings by tools/cut_audio.py; the recordings, their
## authors and their licences are listed in assets/audio/credits.json, which the credits read.

const SFX_DIR := "res://assets/audio/sfx/"
const AIR_DIR := "res://assets/audio/air/"
const MUSIC_DIR := "res://assets/audio/music/"
const CREDITS := "res://assets/audio/credits.json"

## How loud each effect sits, in dB. Anything not listed plays at -6.
const LEVEL := {
	"step_soil": -15.0, "step_stone": -14.0, "step_wet": -12.0, "step_wood": -13.0,
	"jump": -11.0, "land": -9.0,
	"strike_1": -7.0, "strike_2": -7.0, "strike_3": -5.0,
	"hit": -4.0, "shatter": -3.0, "clang": -5.0, "pogo": -6.0, "hurt": -3.0,
	"guard_up": -10.0, "guard_block": -4.0, "throw": -8.0, "shard_hit": -7.0, "shard_take": -8.0,
	"beam_on": -12.0, "burst": -5.0, "flutter": -14.0,
	"vine_catch": -7.0, "vine_let": -10.0, "glint": -6.0, "bell": -5.0, "calm": -5.0, "fruit": -7.0, "mirror": -5.0,
	"revise": -4.0, "birth": -2.0, "gate": -4.0, "door": -5.0, "seed": -4.0, "span": -6.0,
	"page": -12.0, "ui_move": -12.0, "ui_ok": -10.0, "ui_back": -12.0, "whisper": -14.0,
	"letter": -10.0, "coat": -10.0, "flower": -5.0,
	"splash": -4.0, "freeze": -6.0, "thaw": -9.0, "ring_catch": -7.0, "ring_let": -10.0,
	"pane_dark": -3.0, "pane_listen": -8.0, "verger_bell": -9.0,
	"wick_voice": -13.0, "wick_spit": -9.0, "wick_pounce": -9.0, "wick_hurt": -8.0,
	"mantis_voice": -8.0, "mantis_swing": -6.0, "mantis_die": -4.0,
	"pear_groan": -5.0, "pear_root": -5.0, "pear_hit": -4.0, "glass_fall": -7.0,
	"beetle_voice": -11.0, "beetle_charge": -7.0, "beetle_flip": -6.0, "moth_voice": -15.0,
	"gull_cry": -10.0, "gull_dive": -8.0, "gull_die": -7.0, "gull_far": -17.0, "wing": -12.0,
	"heron_voice": -10.0, "heron_thrust": -6.0, "bell_ring": -5.0,
	"chor_song": -6.0, "chor_cry": -4.0, "chor_gust": -6.0, "chor_shard": -8.0,
}
## Tuned sounds keep their pitch; everything else is nudged a little each time so it never repeats exactly.
const TUNED := ["bell", "calm", "fruit", "mirror", "birth", "flower", "glint", "ui_ok", "beam_on", "seed", "span",
	"revise", "pane_dark", "pane_listen", "verger_bell", "bell_ring", "chor_song", "freeze", "ring_catch"]
## Names the older scripts used.
const ALIAS := {"strike": "strike_1"}

const ROOM_MUSIC := {
	"title": "moment", "conservatory": "moment", "descent": "penumbra", "glade": "penumbra", "tombs": "stone",
	"bridge": "unraveling", "pear": "katabasis",
	"weir": "rest", "nave": "rest", "loft": "rest", "choir": "anabasis", "credits": "wildflowers",
	"ink": "stone", "ribs": "katabasis", "salt": "unraveling", "nursery": "penumbra", "canopy": "anabasis",
}
const ROOM_AIR := {
	"conservatory": "air_hall", "descent": "air_orchard", "glade": "air_orchard", "bridge": "air_orchard",
	"tombs": "air_tombs", "pear": "air_tombs",
	"weir": "air_aviary", "nave": "air_aviary", "loft": "air_aviary", "choir": "air_aviary",
	"ink": "air_hall", "ribs": "air_tombs", "salt": "air_hall", "nursery": "air_hall", "canopy": "air_orchard",
}
## Room size and how wet the echo is.
const ROOM_ECHO := {
	"conservatory": [0.5, 0.16], "descent": [0.3, 0.08], "glade": [0.3, 0.08], "bridge": [0.45, 0.12],
	"tombs": [0.7, 0.22], "pear": [0.8, 0.26],
	"weir": [0.85, 0.3], "nave": [0.95, 0.36], "loft": [0.85, 0.3], "choir": [0.95, 0.38],
	"ink": [0.7, 0.2], "ribs": [0.9, 0.28], "salt": [0.75, 0.22], "nursery": [0.4, 0.1], "canopy": [0.85, 0.18],
}
const ROOM_FLOOR := {
	"conservatory": "stone", "descent": "soil", "glade": "soil", "bridge": "soil", "tombs": "stone", "pear": "soil",
	"weir": "wet", "nave": "wet", "loft": "wet", "choir": "wet",
	"ink": "stone", "ribs": "stone", "salt": "stone", "nursery": "soil", "canopy": "soil",
}
const ORCHARD := ["descent", "glade", "tombs", "bridge", "pear"]
const AVIARY := ["weir", "nave", "loft", "choir"]

const MUSIC_DB := -7.0
const AIR_DB := -6.0

var bank := {}
var last_pick := {}
var last_time := {}
var voices: Array[AudioStreamPlayer] = []
var placed: Array[AudioStreamPlayer2D] = []
var voice_i := 0
var placed_i := 0

var music_now: AudioStreamPlayer
var music_old: AudioStreamPlayer
var music_name := ""
var music_place := {}
var music_gain := 0.0
var air_now: AudioStreamPlayer
var air_old: AudioStreamPlayer
var air_name := ""
var air_gain := 0.0
var air_departure := 0.0
var air_duck := 0.0
var held := {}
var heart: AudioStreamPlayer
var tension := 0.0
var tension_check := 0.0
var tension_want := 0.0
var room_id := ""
var floor_kind := "soil"
var quiet := 0.0
## Sustained silence belongs to a story mark, not to an auto-read timer.
var stillness := 0.0
var mix_depth := 0.0
var gull_wait := 9.0
var echo: AudioEffectReverb
var muffle: AudioEffectLowPassFilter

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_buses()
	for i in 14:
		var v := AudioStreamPlayer.new()
		v.bus = "Sfx"
		_web_stream(v)
		add_child(v)
		voices.append(v)
	for i in 10:
		var p := AudioStreamPlayer2D.new()
		p.bus = "Sfx"
		p.max_distance = 2300.0
		p.attenuation = 1.6
		p.panning_strength = 0.7
		_web_stream(p)
		add_child(p)
		placed.append(p)
	music_now = _stream_player("Music")
	music_old = _stream_player("Music")
	air_now = _stream_player("Air")
	air_old = _stream_player("Air")
	heart = _stream_player("Air")
	heart.stream = _loop_stream(AIR_DIR + "tension.ogg")
	heart.volume_db = -60.0
	apply_music()

func _buses() -> void:
	var music_bus := _bus("Music")
	var air_bus := _bus("Air")
	var sfx_bus := _bus("Sfx")
	_bus("Ui")
	AudioServer.set_bus_volume_db(music_bus, 0.0)
	AudioServer.set_bus_volume_db(air_bus, 0.0)
	if AudioServer.get_bus_effect_count(sfx_bus) == 0:
		echo = AudioEffectReverb.new()
		echo.room_size = 0.4
		echo.damping = 0.45
		echo.spread = 0.9
		echo.hipass = 0.12
		echo.dry = 1.0
		echo.wet = 0.1
		AudioServer.add_bus_effect(sfx_bus, echo)
	if AudioServer.get_bus_effect_count(music_bus) == 0:
		muffle = AudioEffectLowPassFilter.new()
		muffle.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(music_bus, muffle)
	if AudioServer.get_bus_effect_count(0) == 0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -0.6
		AudioServer.add_bus_effect(0, limit)

func _bus(bus_name: String) -> int:
	var i := AudioServer.get_bus_index(bus_name)
	if i == -1:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
	return i

func _stream_player(bus_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	p.volume_db = -60.0
	_web_stream(p)
	add_child(p)
	return p

## The browser build cannot pre-render a whole piece of music. It has to play the file as it goes.
func _web_stream(player: Node) -> void:
	if OS.has_feature("web"):
		player.set("playback_type", AudioServer.PLAYBACK_TYPE_STREAM)

func _loop_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	return stream

func _takes(id: String) -> Array:
	if bank.has(id):
		return bank[id]
	var takes: Array = []
	for n in range(1, 9):
		var path := "%s%s_%d.wav" % [SFX_DIR, id, n]
		if not ResourceLoader.exists(path):
			break
		takes.append(load(path))
	bank[id] = takes
	return takes

func _pick(id: String) -> AudioStream:
	var takes := _takes(id)
	if takes.is_empty():
		return null
	var i := randi() % takes.size()
	if takes.size() > 1 and i == int(last_pick.get(id, -1)):
		i = (i + 1) % takes.size()
	last_pick[id] = i
	return takes[i]

func _too_soon(id: String, gap: float) -> bool:
	var now := Time.get_ticks_msec() * 0.001
	if now - float(last_time.get(id, -10.0)) < gap:
		return true
	last_time[id] = now
	return false

func _tune(id: String, pitch: float) -> float:
	return pitch if id in TUNED else pitch * randf_range(0.955, 1.045)

## Plays an effect where the listener stands.
func play(id: String, volume: float = 0.0, pitch: float = 1.0) -> void:
	id = ALIAS.get(id, id)
	if _too_soon(id, 0.045):
		return
	var stream := _pick(id)
	if stream == null:
		return
	var v := voices[voice_i]
	voice_i = (voice_i + 1) % voices.size()
	v.stream = stream
	v.volume_db = float(LEVEL.get(id, -6.0)) + volume
	v.pitch_scale = _tune(id, pitch)
	v.bus = "Ui" if id.begins_with("ui_") or id == "page" else "Sfx"
	v.play()

## Plays an effect at a place in the world, so it pans and fades with distance.
func play_at(id: String, at: Vector2, volume: float = 0.0, pitch: float = 1.0) -> void:
	id = ALIAS.get(id, id)
	if _too_soon(id, 0.045):
		return
	var stream := _pick(id)
	if stream == null:
		return
	var p := placed[placed_i]
	placed_i = (placed_i + 1) % placed.size()
	p.stream = stream
	p.global_position = at
	p.volume_db = float(LEVEL.get(id, -6.0)) + volume + 3.0
	p.pitch_scale = _tune(id, pitch)
	p.play()

## A footfall on whatever this room's floor is.
func step(kind: String = "") -> void:
	play("step_" + (kind if kind != "" else floor_kind))

## Holds a looping sound open (the lantern's hum, the Chorister's song) or lets it go.
func hold(id: String, on: bool, level: float = -20.0) -> void:
	if not held.has(id):
		if not on:
			return
		var p := _stream_player("Sfx")
		p.stream = _loop_stream("%s%s.ogg" % [AIR_DIR, id])
		held[id] = {"player": p, "on": false, "level": level}
	held[id]["on"] = on
	held[id]["level"] = level

func set_room(id: String) -> void:
	room_id = id
	stillness = 0.0
	floor_kind = ROOM_FLOOR.get(id, "soil")
	var e: Array = ROOM_ECHO.get(id, [0.4, 0.1])
	if echo:
		echo.room_size = e[0]
		echo.wet = e[1]
	music(room_music(id))
	air(ROOM_AIR.get(id, "air_orchard"))
	gull_wait = randf_range(5.0, 10.0)

## The orchard sounds different on the walk home, with someone following.
func room_music(id: String) -> String:
	var flags: Dictionary = Game.flags
	if id in ORCHARD and bool(flags.get("cinder_following", false)) and not bool(flags.get("maren_witnessed", false)):
		return "hands"
	if id == "choir" and bool(flags.get("aviary_sung", false)):
		return "rest"
	return ROOM_MUSIC.get(id, "penumbra")

## Crossfades to a piece of music. It remembers where each piece was, and takes it up there again.
func music(track: String, fresh: bool = false) -> void:
	if track == music_name:
		return
	if music_now.playing and music_name != "":
		music_place[music_name] = music_now.get_playback_position()
	var swap := music_old
	music_old = music_now
	music_now = swap
	music_name = track
	music_gain = 0.0
	music_now.stop()
	if track == "":
		return
	var stream := _loop_stream("%s%s.ogg" % [MUSIC_DIR, track])
	if stream == null:
		return
	music_now.stream = stream
	music_now.volume_db = -60.0
	music_now.play(0.0 if fresh else float(music_place.get(track, 0.0)))

func air(bed_name: String) -> void:
	if bed_name == air_name:
		return
	# Capture the gain actually reached if the player doubles back mid-fade.
	air_departure = sin(air_gain * PI * 0.5) if air_now.playing else 0.0
	var swap := air_old
	air_old = air_now
	air_now = swap
	air_name = bed_name
	air_gain = 0.0
	air_now.stop()
	var stream := _loop_stream("%s%s.ogg" % [AIR_DIR, bed_name])
	if stream == null:
		return
	air_now.stream = stream
	air_now.volume_db = -60.0
	air_now.play(randf() * 20.0)

## Lets the music fall away for a moment (a death, a held breath in a scene).
func hush(seconds: float) -> void:
	quiet = maxf(quiet, seconds)

func apply_music() -> void:
	# The listener's level and the director's ducking are independent gains.
	for channel: String in ["Music", "Air", "Sfx", "Ui"]:
		var level := int(Game.levels["Sfx" if channel == "Ui" else channel])
		var bus := AudioServer.get_bus_index(channel)
		var dip := 0.0
		if channel == "Music":
			dip = -62.0 * mix_depth * mix_depth
		elif channel == "Air":
			dip = -64.0 * pow(mix_depth, 4.0)
		AudioServer.set_bus_mute(bus, level <= 0 or (channel == "Music" and not Game.music_enabled))
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.001, level * 0.01)) + dip)

func _process(delta: float) -> void:
	var paused := get_tree().paused
	var depth := stillness
	if Game.director and Game.director.mode == "reveal":
		depth = 0.3
	if mix_depth != depth:
		mix_depth = move_toward(mix_depth, depth, delta * (1.12 if depth > mix_depth else 0.58))
		# Apply to both halves of a crossfade. Keep isolated Foley and UI audible.
		apply_music()
	quiet = maxf(0.0, quiet - delta)
	var duck := 0.0
	if Game.talking:
		duck -= 4.0
	if quiet > 0.0:
		duck -= 14.0
	if paused:
		duck -= 5.0
	music_gain = move_toward(music_gain, 1.0, delta / 3.2)
	_fade(music_now, MUSIC_DB + duck + linear_to_db(maxf(music_gain, 0.0005)), delta, 9.0)
	_fade(music_old, -60.0, delta, 16.0)
	if music_old.playing and music_old.volume_db < -55.0:
		music_old.stop()
	# Equal-power handoff. Two independent dB ramps used to leave a hole
	# in the ambience just as the camera opened onto the next room.
	air_gain = move_toward(air_gain, 1.0, delta / 2.4)
	var duck_target := (-7.0 if paused else 0.0) + (-2.0 if Game.talking else 0.0)
	air_duck = move_toward(air_duck, duck_target, delta * 14.0)
	var angle := air_gain * PI * 0.5
	air_now.volume_db = AIR_DB + air_duck + linear_to_db(maxf(sin(angle), 0.0005))
	if air_old.playing:
		air_old.volume_db = AIR_DB + air_duck + linear_to_db(maxf(air_departure * cos(angle), 0.0005))
		if air_gain == 1.0:
			air_old.stop()
	if muffle:
		muffle.cutoff_hz = lerpf(muffle.cutoff_hz, 650.0 if paused else 20000.0, 1.0 - exp(-7.0 * delta))
	for id: String in held.keys():
		var h: Dictionary = held[id]
		var p: AudioStreamPlayer = h["player"]
		var want: float = float(h["level"]) if bool(h["on"]) and not paused else -60.0
		if bool(h["on"]) and not p.playing and p.stream != null:
			p.volume_db = -50.0
			p.play()
		_fade(p, want, delta, 26.0 if bool(h["on"]) else 40.0)
		if not bool(h["on"]) and p.playing and p.volume_db < -55.0:
			p.stop()
	_heart(delta, paused)
	_far_birds(delta, paused)

func _fade(p: AudioStreamPlayer, want: float, delta: float, rate: float) -> void:
	p.volume_db = move_toward(p.volume_db, want, rate * delta * (2.2 if p.volume_db < -30.0 else 1.0))

# A slow pulse under everything while something with teeth is close, or the mask is nearly broken.
func _heart(delta: float, paused: bool) -> void:
	tension_check -= delta
	if tension_check <= 0.0:
		tension_check = 0.3
		tension_want = _danger()
	tension = move_toward(tension, tension_want, delta * (0.7 if tension_want > tension else 0.3))
	var low := Game.health <= 1 and Game.health_max > 1 and not Game.revising
	var level := maxf(tension, 0.75 if low else 0.0)
	if level > 0.02 and not paused:
		if not heart.playing and heart.stream != null:
			heart.play()
		heart.volume_db = move_toward(heart.volume_db, lerpf(-34.0, -13.0, level), 30.0 * delta)
		heart.pitch_scale = lerpf(heart.pitch_scale, 1.3 if low else 1.0, 1.0 - exp(-2.0 * delta))
	else:
		heart.volume_db = move_toward(heart.volume_db, -60.0, 24.0 * delta)
		if heart.playing and heart.volume_db < -55.0:
			heart.stop()

func _danger() -> float:
	var keeper := get_tree().get_first_node_in_group("player") as Node2D
	if keeper == null or Game.talking:
		return 0.0
	var worst := 0.0
	for node in get_tree().get_nodes_in_group("foe"):
		var foe := node as Node2D
		if foe == null or not foe.visible or not foe.is_inside_tree():
			continue
		if _is(foe, "calmed") or _is(foe, "asleep") or _is(foe, "folded"):
			continue
		var d := foe.global_position.distance_to(keeper.global_position)
		var reach: float = 1500.0 if _is(foe, "looms") else 640.0
		worst = maxf(worst, clampf(1.0 - d / reach, 0.0, 1.0) * 1.6)
	return clampf(worst, 0.0, 1.0)

# Whether a thing has a property of this name and it is true.
func _is(thing: Object, what: String) -> bool:
	var value: Variant = thing.get(what)
	return value is bool and value

# The Aviary's gulls, heard from somewhere up in the dark.
func _far_birds(delta: float, paused: bool) -> void:
	if paused or Game.staged or not (room_id in AVIARY):
		return
	gull_wait -= delta
	if gull_wait <= 0.0:
		gull_wait = randf_range(9.0, 21.0)
		play("gull_far", randf_range(-4.0, 0.0), randf_range(0.9, 1.08))

## What the credits screen prints: every recording in the game, read from the same file the cutter writes.
func credits() -> Dictionary:
	if not FileAccess.file_exists(CREDITS):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CREDITS))
	return parsed if parsed is Dictionary else {}
