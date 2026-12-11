extends Node

const PATH := "user://somna_save.json"
const TEST_PATH := "user://somna_test_save.json"
const SETTINGS := "user://somna_settings.json"

# The file in use. The self-checks (--simulate, --tour, --play) write and
# wipe constantly, so they are given their own file and never see the
# player's.
var path := PATH

func has_save() -> bool:
	return FileAccess.file_exists(path)

func testing() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg == "--simulate" or arg == "--tour" or arg == "--play":
			return true
	return false

func _ready() -> void:
	if testing():
		path = TEST_PATH
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return
	if has_save():
		load_game()
	load_settings()

func load_game() -> void:
	if not has_save():
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	Game.checkpoint_room = str(data.get("room", "conservatory"))
	Game.room = Game.checkpoint_room
	Game.checkpoint_pos = Vector2(float(data.get("x", 420)), float(data.get("y", 980)))
	Game.health = int(data.get("health", 4))
	Game.moth_burst = bool(data.get("moth_burst", false))
	Game.syllables = int(data.get("syllables", 0))
	Game.calmed = int(data.get("calmed", 0))
	Game.shattered = int(data.get("shattered", 0))
	Game.deaths = int(data.get("deaths", 0))
	Game.glints = int(data.get("glints", 0))
	Game.shake_enabled = bool(data.get("shake", true))
	Game.music_enabled = bool(data.get("music", true))
	Game.force_touch = bool(data.get("touch", false))
	var saved_flags: Variant = data.get("flags", {})
	if typeof(saved_flags) == TYPE_DICTIONARY:
		for key in saved_flags.keys():
			Game.flags[str(key)] = bool(saved_flags[key])
	Game.flags["moth_burst"] = Game.moth_burst

func write_save() -> void:
	var data := {
		"room": Game.checkpoint_room,
		"x": Game.checkpoint_pos.x,
		"y": Game.checkpoint_pos.y,
		"health": Game.health,
		"moth_burst": Game.moth_burst,
		"syllables": Game.syllables,
		"calmed": Game.calmed,
		"shattered": Game.shattered,
		"deaths": Game.deaths,
		"glints": Game.glints,
		"shake": Game.shake_enabled,
		"music": Game.music_enabled,
		"touch": Game.force_touch,
		"flags": Game.flags,
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func load_settings() -> void:
	if testing() or not FileAccess.file_exists(SETTINGS):
		return
	var file := FileAccess.open(SETTINGS, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	Game.shake_enabled = bool(data.get("shake", Game.shake_enabled))
	Game.music_enabled = bool(data.get("music", Game.music_enabled))
	Game.force_touch = bool(data.get("touch", Game.force_touch))

func save_settings() -> void:
	if testing():
		return
	var data := {
		"shake": Game.shake_enabled,
		"music": Game.music_enabled,
		"touch": Game.force_touch,
	}
	var file := FileAccess.open(SETTINGS, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
	AudioBed.apply_music()

func wipe() -> void:
	Game.health = Game.health_max
	Game.soot = 1.0
	Game.moth_burst = false
	Game.syllables = 0
	Game.calmed = 0
	Game.shattered = 0
	Game.deaths = 0
	Game.glints = 0
	Game.room = "conservatory"
	Game.checkpoint_room = "conservatory"
	Game.checkpoint_pos = Vector2(420, 980)
	for key in Game.flags.keys():
		Game.flags[key] = false
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
