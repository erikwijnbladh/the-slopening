extends RefCounted

const KEYS := {
	"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
	"jump": KEY_SPACE, "use": KEY_E, "sprint": KEY_SHIFT, "crouch": KEY_CTRL,
	"return": KEY_R, "light": KEY_F, "journal": KEY_TAB, "pause": KEY_ESCAPE
}
const PAD := {
	"jump": JOY_BUTTON_A, "use": JOY_BUTTON_X, "sprint": JOY_BUTTON_LEFT_STICK,
	"crouch": JOY_BUTTON_B, "return": JOY_BUTTON_Y, "light": JOY_BUTTON_DPAD_UP,
	"journal": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START
}


static func setup() -> void:
	for action in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.18)
		var k := InputEventKey.new()
		k.physical_keycode = KEYS[action]
		InputMap.action_add_event(action, k)
		if PAD.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = PAD[action]
			InputMap.action_add_event(action, button)
	for action in ["vacuum", "burst"]:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.24)
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT if action == "vacuum" else MOUSE_BUTTON_RIGHT
		InputMap.action_add_event(action, button)
		_axis(action, JOY_AXIS_TRIGGER_RIGHT if action == "vacuum" else JOY_AXIS_TRIGGER_LEFT, 1)
	_axis("forward", JOY_AXIS_LEFT_Y, -1)
	_axis("back", JOY_AXIS_LEFT_Y, 1)
	_axis("left", JOY_AXIS_LEFT_X, -1)
	_axis("right", JOY_AXIS_LEFT_X, 1)


static func _axis(action: String, axis: int, sign_value: int) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = sign_value
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


# Stick axes generate many events during one tilt. A small hysteresis band
# gives the same single step in a menu as tapping the directional pad.
var _axes := Vector2i.ZERO

func ui_axis(event: InputEventJoypadMotion) -> bool:
	var a := event.axis
	if a!=JOY_AXIS_LEFT_X and a!=JOY_AXIS_LEFT_Y:
		return false
	if absf(event.axis_value)<.35:
		_axes[a] = 0
	if absf(event.axis_value)<.67 or _axes[a]==signf(event.axis_value):
		return false
	_axes[a] = signf(event.axis_value) as int
	return true
