extends RefCounted

const KEYS := {
	"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
	"jump": KEY_SPACE, "use": KEY_E, "sprint": KEY_SHIFT, "crouch": KEY_CTRL,
	"return": KEY_R, "light": KEY_F, "journal": KEY_TAB,
	"vacuum": 0, "burst": 0
}
const LABELS := {
	"forward":"Move forward","back":"Move back","left":"Move left","right":"Move right",
	"jump":"Jump / boost","sprint":"Sprint","crouch":"Crouch","use":"Sell & upgrade",
	"return":"Return to the shack","light":"Torch","journal":"Island guide",
	"vacuum":"Vacuum   ·   also left click","burst":"Power surge   ·   also right click"
}
const ARROWS := {KEY_UP:"forward",KEY_DOWN:"back",KEY_LEFT:"left",KEY_RIGHT:"right"}
const PAD := {
	"jump": JOY_BUTTON_A, "use": JOY_BUTTON_X, "sprint": JOY_BUTTON_LEFT_STICK,
	"crouch": JOY_BUTTON_B, "return": JOY_BUTTON_Y, "light": JOY_BUTTON_DPAD_UP,
	"journal": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START
}


# A mouse mode change can deliver the last cursor movement as camera
# input, or move the highlight to the row under the recentered pointer.
# Ignore only motion during the transition. Buttons still work immediately.
static var _changed_on := -2


static func capture(captured: bool) -> void:
	var mode := Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode!=mode:
		_changed_on = Engine.get_process_frames()
		Input.mouse_mode = mode


static func changing_mode() -> bool:
	return Engine.get_process_frames()<=_changed_on+1


static func setup(bindings: Dictionary = KEYS) -> void:
	for action in KEYS.keys()+["pause"]:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, .24 if action in ["vacuum","burst"] else .18)
		if action=="pause":
			var escape := InputEventKey.new()
			escape.physical_keycode = KEY_ESCAPE
			InputMap.action_add_event(action,escape)
		if PAD.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = PAD[action]
			InputMap.action_add_event(action, button)
	for action in ["vacuum", "burst"]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT if action == "vacuum" else MOUSE_BUTTON_RIGHT
		if not InputMap.action_has_event(action,button):
			InputMap.action_add_event(action,button)
		_axis(action, JOY_AXIS_TRIGGER_RIGHT if action == "vacuum" else JOY_AXIS_TRIGGER_LEFT, 1)
	_axis("forward", JOY_AXIS_LEFT_Y, -1)
	_axis("back", JOY_AXIS_LEFT_Y, 1)
	_axis("left", JOY_AXIS_LEFT_X, -1)
	_axis("right", JOY_AXIS_LEFT_X, 1)
	apply_keys(bindings)


static func apply_keys(bindings: Dictionary) -> void:
	for action in KEYS:
		var current := 0
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				current = event.physical_keycode
				if current!=bindings[action]:
					if Input.is_physical_key_pressed(current):
						Input.action_release(action)
					InputMap.action_erase_event(action,event)
		if current!=bindings[action] and bindings[action]:
			var key := InputEventKey.new()
			key.physical_keycode = bindings[action]
			InputMap.action_add_event(action,key)


static func allowed(action: String, code: int) -> bool:
	if not KEYS.has(action):
		return false
	if code==0:
		return action in ["vacuum","burst"]
	if ARROWS.has(code):
		return ARROWS[code]==action
	if code==KEY_SPACE:
		# Space doubles as Confirm on menus.
		return action not in ["forward","back","use","return","journal"]
	return (code>=KEY_EXCLAM and code<=KEY_ASCIITILDE) or code in [
		KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_TAB,KEY_INSERT,KEY_DELETE,
		KEY_HOME,KEY_END,KEY_PAGEUP,KEY_PAGEDOWN] or (
		code>=KEY_F1 and code<=KEY_F12 and code!=KEY_F11) or (
		code>=KEY_KP_0 and code<=KEY_KP_9)


static func valid(bindings: Dictionary) -> bool:
	var seen := {}
	for action in KEYS:
		var code = bindings.get(action)
		if not code is int or not allowed(action,code) or seen.has(code):
			return false
		if code:
			seen[code] = true
	return true


static func key_name(physical: int) -> String:
	if not physical:
		return "Unassigned"
	var translated := physical if DisplayServer.get_name()=="headless" else DisplayServer.keyboard_get_keycode_from_physical(physical)
	var code := translated if translated else physical
	if code==KEY_CTRL:
		return "Ctrl"
	if code==KEY_ESCAPE:
		return "Esc"
	if code>KEY_SPACE and code<=KEY_ASCIITILDE:
		return String.chr(code)
	return OS.get_keycode_string(code).replace("Kp ","Num ").replace("Page","Pg")


static func shortcut(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return key_name(event.physical_keycode)
	return "LMB" if action=="vacuum" else "RMB"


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
