extends Node

var last := "key"
var touch_seen := false
## The player turned the runes off. A later click must not switch them back on.
var runes_held_off := false
var _pointer_frame := -1

func _ready() -> void:
	_action("move_left")
	_action("move_right")
	_action("jump")
	_action("lantern")
	_action("strike")
	_action("burst")
	_action("interact")
	_action("pause")
	_action("guard")
	_action("throw")
	_key("move_left", KEY_A)
	_key("move_left", KEY_LEFT)
	_key("move_right", KEY_D)
	_key("move_right", KEY_RIGHT)
	_key("jump", KEY_Z)
	_key("jump", KEY_SPACE)
	_key("lantern", KEY_X)
	_key("strike", KEY_J)
	_key("strike", KEY_K)
	_key("burst", KEY_C)
	_key("interact", KEY_E)
	_key("interact", KEY_UP)
	_key("pause", KEY_ESCAPE)
	_key("guard", KEY_SHIFT)
	_key("throw", KEY_F)
	_button("jump", JOY_BUTTON_A)
	_button("lantern", JOY_BUTTON_X)
	_button("strike", JOY_BUTTON_B)
	_button("burst", JOY_BUTTON_Y)
	_button("interact", JOY_BUTTON_RIGHT_SHOULDER)
	_button("pause", JOY_BUTTON_START)
	_button("guard", JOY_BUTTON_LEFT_SHOULDER)
	_axis("throw", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0)

func _action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)

func _key(action: String, key: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)

func _button(action: String, button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)

func _axis(action: String, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)

## One physical press. A finger is also delivered as a mouse, and a mouse as a finger while the runes are on.
func accept_pointer(event: InputEvent) -> bool:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	var frame := Engine.get_process_frames()
	if frame == _pointer_frame:
		return false
	_pointer_frame = frame
	return true

func runes_on() -> bool:
	return (Game.force_touch or touch_seen) and not runes_held_off

func set_runes(on: bool) -> void:
	runes_held_off = not on
	Game.force_touch = on
	Input.emulate_touch_from_mouse = on
	if on:
		return
	touch_seen = false
	if last == "touch":
		last = "key"

func _input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		last = "touch"
		if not runes_held_off:
			touch_seen = true
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) < 0.3:
			return
		last = "pad"
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		last = "key"

func set_move(x: float) -> void:
	if x < -0.15:
		Input.action_press("move_left", clampf(-x, 0.0, 1.0))
		Input.action_release("move_right")
	elif x > 0.15:
		Input.action_press("move_right", clampf(x, 0.0, 1.0))
		Input.action_release("move_left")
	else:
		Input.action_release("move_left")
		Input.action_release("move_right")

func jump_word() -> String:
	match last:
		"pad":
			return "the south button"
		"touch":
			return "the leap rune"
		_:
			return "Z"

func strike_word() -> String:
	match last:
		"pad":
			return "the east button"
		"touch":
			return "the strike rune"
		_:
			return "J"

func lantern_word() -> String:
	match last:
		"pad":
			return "the west button"
		"touch":
			return "the lantern rune"
		_:
			return "X"

func listen_word() -> String:
	match last:
		"pad":
			return "the right shoulder"
		"touch":
			return "a touch"
		_:
			return "E"

func listen_prompt() -> String:
	return "Tap to listen." if last == "touch" else "Press %s to listen." % listen_word()

func guard_word() -> String:
	match last:
		"pad":
			return "the left shoulder"
		"touch":
			return "the cloak rune"
		_:
			return "Shift"

func throw_word() -> String:
	match last:
		"pad":
			return "the right trigger"
		"touch":
			return "the shard rune"
		_:
			return "F"

func burst_word() -> String:
	match last:
		"pad":
			return "the north button"
		"touch":
			return "the moth rune"
		_:
			return "C"

func pause_word() -> String:
	match last:
		"pad":
			return "Start"
		"touch":
			return "the mask"
		_:
			return "Esc"
