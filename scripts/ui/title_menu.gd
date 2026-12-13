extends CanvasLayer

## One book for the title and pause. The two covers have different actions;
## their settings, controls, audio and navigation are the same pages.
signal start_game(fresh: bool)
signal show_names
signal resume
signal leave

const Leaf := preload("res://scripts/ui/menu_leaf.gd")
const Stage := preload("res://scripts/ui/title_stage.gd")
const SOUNDS := {"Music": "Music", "Air": "Ambience", "Sfx": "Effects"}
const CRAFT := ["Influence", "Ward", "Moths", "Shards"]
const USE := ["Quieted fears stay with you longer.", "The cloak holds longer and loses less on impact.",
	"The moths carry you higher and farther.", "Carry one more shard of light."]
var in_game := false
var stage: Stage
var leaf: Leaf
var closed := false
var return_index := 0
var paper := 0
var last_device := ""

func _ready() -> void:
	layer = 30
	if not in_game:
		stage = Stage.new()
		add_child(stage)
	leaf = Leaf.new()
	add_child(leaf)
	leaf.chosen.connect(_activate)
	leaf.back.connect(retreat)
	leaf.focused.connect(_focus)
	open()

func open(selected := 0) -> void:
	leaf.stick = 0
	if in_game:
		leaf.show_page("pause", "The breath holds.", [
			["resume", "Resume"], ["cloak", "The cloak"], ["pages", "The pages    %d / 7" % Pages.count()],
			["options", "Settings"], ["help", "Controls"], ["names", "The names"], ["leave", "Return to title"]
		], [], selected)
		return
	var items := []
	var saved := SaveGame.has_save()
	if saved:
		items.append(["continue", "Continue"])
	items.append(["begin", "Begin again" if saved else "Begin"])
	items.append_array([["options", "Settings"], ["help", "Controls"], ["names", "The names"]])
	leaf.show_page("root", "", items, [], selected)

func _process(_delta: float) -> void:
	if visible and leaf.page == "help" and InputDevice.last != last_device:
		_controls()

func _controls() -> void:
	last_device = InputDevice.last
	var pad := last_device == "pad"
	var hand := not pad and (last_device == "touch" or Handset.on)
	var actions := ["Move", "Leap / release vine", "Hold lantern", "Strike / combo", "Hold cloak", "Throw shard", "Listen", "Moth burst", "Pause"]
	var keys := ["A / D   or   arrows", "Z   or   Space", "X", "J   or   K", "Shift", "F", "E   or   Up", "C", "Esc"]
	if hand:
		keys = ["Left stick", "Leap rune", "Lantern rune", "Strike rune", "Cloak rune", "Shard rune", "Tap nearby", "Moth rune", "Tap the mask"]
	elif pad:
		keys = ["Stick / D-pad", "A   ·   South", "X   ·   West", "B   ·   East", "Left shoulder", "Right trigger", "Right shoulder", "Y   ·   North", "Start"]
	var lines := []
	for i in actions.size():
		lines.append([actions[i], keys[i]])
	leaf.show_page("help", "Controls", [["guide", "How to play"], ["back", "Back"]], lines)

func _guide() -> void:
	leaf.show_page("guide", "How to play", [["back", "Controls"]], [
		["Hold Leap", "Jump higher"],
		["Leap into a vine", "Leap again to let go"],
		["Leap again in the air", "Burst with the moths"],
		["Hold light on a fear", "Turn it against the others"],
		["Light a reflection", "Walk on it briefly"],
		["Strike three times", "Chain the blows"],
		["Strike down in the air", "Bounce off a foe"],
		["Face an incoming blow", "Hold the cloak to block"],
		["Against armour", "Strike from behind or above"],
	])

func _options(selected := 0) -> void:
	var items := []
	for channel: String in SOUNDS:
		var value := int(Game.levels[channel])
		if channel == "Music" and not Game.music_enabled:
			value = 0
		items.append([channel, "‹    %s     %s    ›" % [SOUNDS[channel], "Off" if value == 0 else "%d%%" % value]])
	items.append(["shake", "Screen tremble     " + ("On" if Game.shake_enabled else "Off")])
	items.append(["touch", "Touch runes     " + ("On" if InputDevice.runes_on() else "Off")])
	items.append(["back", "Back"])
	leaf.show_page("options", "Settings", items, [], selected)

func _cloak(selected := 0) -> void:
	var ranks := [Game.rank_influence, Game.rank_ward, Game.rank_moth, Game.rank_shard]
	var items := []
	for i in CRAFT.size():
		items.append([CRAFT[i], "%s     %d / 3" % [CRAFT[i], ranks[i]]])
	items.append(["back", "Back"])
	leaf.show_page("cloak", "The cloak", items, [], selected)

func _pages() -> void:
	var id := Pages.ORDER[paper]
	var known := Pages.found(id)
	var lines := []
	if known:
		lines.assign(Pages.LINES[id])
	else:
		lines.append("This page is missing.")
	if Pages.count() == Pages.ORDER.size():
		lines.append(Pages.WHOLE)
	leaf.show_page("pages", Pages.PLACE[id] if known else "The pages", [
		["leaf", "‹     %s     /     VII     ›" % Pages.NUMERAL[id]], ["back", "Back"]
	])
	leaf.verse(lines)

func _focus(id: String) -> void:
	if stage:
		stage.response = 1.0
	var line := ""
	match leaf.page:
		"root":
			if id == "continue":
				var region: String = Pages.REGION.get(Game.checkpoint_room, "")
				line = "Last checkpoint   ·   %s" % Pages.PLACE.get(region, "The Conservatory")
			elif not SaveGame.endings.is_empty():
				var seen := PackedStringArray()
				for ending in SaveGame.endings:
					seen.append(ending.capitalize())
				line = "Endings   %d / 3      %s" % [seen.size(), "   ·   ".join(seen)]
		"pause":
			var region: String = Pages.REGION.get(Game.room, "")
			line = Pages.PLACE.get(region, "The Conservatory")
			if id == "cloak":
				line = "Threads   %d      ·      Next thread   %d / %d" % [Game.craft_points, Game.craft_xp, Game.craft_next]
		"cloak":
			line = "Threads   %d      ·      " % Game.craft_points
			line += USE[CRAFT.find(id)] if id in CRAFT else "Next thread   %d / %d" % [Game.craft_xp, Game.craft_next]
		"pages":
			var learned := Pages.verbs()
			line = "   ·   ".join(learned) if not learned.is_empty() and id == "back" else "Syllables   %d      ·      Kept   %d      ·      Felled   %d" % [Game.syllables, Game.calmed, Game.shattered]
		"confirm":
			line = "Endings stay recorded."
		"help":
			line = "Hold Leap for height. Leap again to release a vine."
		"guide":
			line = "Spend threads in The cloak while the game is paused."
	leaf.annotate(line)

func retreat() -> bool:
	if leaf.page in ["pause", "root"]:
		if in_game:
			resume.emit()
		return in_game
	AudioBed.play("ui_back")
	if leaf.page == "guide":
		_controls()
	else:
		open(return_index)
	return true

func _activate(id: String, direction: int) -> void:
	if closed:
		return
	if leaf.page in ["pause", "root"]:
		return_index = leaf.index
	if id == "back":
		retreat()
		return
	if id in CRAFT:
		AudioBed.play("ui_ok" if Game.spend(CRAFT.find(id)) else "ui_back")
		_cloak(leaf.index)
		return
	if id != "resume":
		AudioBed.play("ui_ok")
	match id:
		"resume": resume.emit()
		"leave": leave.emit()
		"names": show_names.emit()
		"continue": _go(false)
		"begin":
			if SaveGame.has_save():
				leaf.show_page("confirm", "Begin again?", [["replace", "Begin again"], ["back", "Back"]], [], 1)
				leaf.verse(["This will replace your checkpoint", "and start the story from the beginning."])
			else:
				_go(true)
		"replace": _go(true)
		"options": _options()
		"help": _controls()
		"guide": _guide()
		"cloak": _cloak()
		"pages":
			paper = 0
			for i in Pages.ORDER.size():
				if Pages.found(Pages.ORDER[i]):
					paper = i
					break
			_pages()
		"leaf":
			paper = posmod(paper + (-1 if direction < 0 else 1), Pages.ORDER.size())
			_pages()
		"Music", "Air", "Sfx", "shake", "touch", "mute":
			if id == "shake":
				Game.shake_enabled = not Game.shake_enabled
			elif id == "touch":
				InputDevice.set_runes(not InputDevice.runes_on())
			elif id == "mute":
				Game.music_enabled = not Game.music_enabled
				if Game.music_enabled and Game.levels.Music == 0:
					Game.levels.Music = 100
			else:
				var level := int(Game.levels[id])
				if id == "Music" and not Game.music_enabled:
					level = 0
				if direction == 0:
					Game.levels[id] = 0 if level == 100 else mini(level + 10, 100)
				else:
					Game.levels[id] = clampi(level + direction * 10, 0, 100)
				if id == "Music":
					Game.music_enabled = Game.levels.Music > 0
			SaveGame.save_settings()
			if leaf.page == "options":
				_options(leaf.index)
			else:
				var state: bool = {"shake": Game.shake_enabled, "touch": InputDevice.runes_on(), "mute": Game.music_enabled}[id]
				var setting: String = {"shake": "Screen tremble", "touch": "Touch runes", "mute": "Music"}[id]
				leaf.annotate(setting + (" on" if state else " off"))

func _go(fresh: bool) -> void:
	closed = true
	leaf.set_process_unhandled_input(false)
	start_game.emit(fresh)
