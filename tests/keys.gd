## Exercise the same keyboard, mouse and trigger events as the live menu.
extends SceneTree

const Game := preload("res://src/main.gd")
const Controls := preload("res://src/play/controls.gd")
const Preferences := preload("res://src/play/preferences.gd")
var game: Game
var failed := 0


func _initialize() -> void:
	call_deferred("go")


func verify(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed += 1


func tap(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)


func click(name: String) -> void:
	var e := InputEventMouseButton.new()
	e.pressed = true
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = game.menu._rect(name).get_center()
	game._input(e)
	e.pressed = false
	game._input(e)


func go() -> void:
	game = Game.new()
	game.testing = true
	root.add_child(game)
	await process_frame
	game.title()
	var menu := game.menu
	var prefs := game.prefs
	verify(Controls.valid(prefs.keys),"Defaults accepted")
	click("options")
	click("keys")
	verify(menu.page=="keys" and menu.selection==0,"Open keyboard settings from options")
	tap(KEY_ENTER)
	tap(KEY_UP)
	verify(Controls.shortcut("forward")=="Up","Arrow keys bind to movement")
	click("bind.journal")
	tap(KEY_E)
	verify(Controls.shortcut("journal")=="E" and Controls.shortcut("use")=="Tab","Matching keys swap")
	click("bind.vacuum")
	tap(KEY_R)
	verify(menu.listening=="vacuum" and prefs.keys["return"]==KEY_R,"Optional binding cannot displace Return")
	tap(KEY_H)
	verify(Controls.shortcut("vacuum")=="H","Optional keyboard suction trigger")
	click("bind.jump")
	var window := prefs.values[9]
	tap(KEY_F11)
	verify(not menu.key_error.is_empty() and prefs.values[9]==window,"Reserved key cannot change display while binding")
	tap(KEY_ESCAPE)
	verify(menu.listening.is_empty() and prefs.keys.jump==KEY_SPACE and menu.page=="keys","Escape cancels capture")
	click("bind.burst")
	tap(KEY_U)
	click("bind.burst")
	tap(KEY_BACKSPACE)
	verify(Controls.shortcut("burst")=="RMB","Clear a secondary key")
	click("back")
	verify(menu.page=="options" and menu.rows[menu.selection]=="keys","Return to the parent button")
	click("back")
	click("new")
	tap(KEY_E)
	verify(game.mode==Game.Mode.JOURNAL,"Remapped guide opens immediately")
	tap(KEY_E)
	game.prefs.values[5] = 1
	tap(KEY_H)
	verify(game.sticky,"New keyboard key toggles suction")
	var mouse := InputEventMouseButton.new()
	mouse.pressed = true
	mouse.button_index = MOUSE_BUTTON_LEFT
	game._input(mouse)
	verify(not game.sticky,"Mouse remains available")
	mouse.pressed = false
	game._input(mouse)
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = .85
	game._input(trigger)
	verify(game.sticky,"Controller trigger remains available")
	trigger.axis_value = 0
	game._input(trigger)
	game.go_home()
	tap(KEY_TAB)
	verify(game.mode==Game.Mode.SHOP,"Remapped sell action works")

	prefs.path = "user://bindings-%d.cfg"%Time.get_ticks_usec()
	verify(prefs.write(),"Save keyboard settings")
	var restored := Preferences.new()
	restored.path = prefs.path
	restored.read()
	verify(restored.keys==prefs.keys,"Restore bindings with preferences")
	var config := ConfigFile.new()
	config.load(prefs.path)
	config.set_value("keys","light",KEY_R)
	config.save(prefs.path)
	restored.read()
	verify(restored.keys==Controls.KEYS and restored.values==prefs.values,"Invalid bindings fall back without losing other options")
	DirAccess.remove_absolute(prefs.path)
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	click("controls")
	click("keys")
	click("reset_keys")
	click("back")
	verify(menu.page=="controls" and Controls.shortcut("use")=="E" and Controls.shortcut("vacuum")=="LMB","Reset from How to play")
	for i in 3:
		Controls.setup()
	verify(InputMap.action_get_events("vacuum").size()==2,"Reload does not duplicate bindings")
	# The pointer can report a last movement as it is recentered on
	# desktop. Reproduce the sequence without moving a real cursor.
	game.resume()
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(-6,446)
	motion.relative = motion.screen_relative
	var view := game.player.camera.rotation.x
	Controls._changed_on = Engine.get_process_frames()
	game._input(motion)
	verify(is_equal_approx(game.player.camera.rotation.x,view),"Ignore old menu motion on capture")
	for i in 3:
		await process_frame
	motion.screen_relative = Vector2(0,20)
	game._input(motion)
	verify(game.player.camera.rotation.x<view,"Real motion resumes after capture")
	game.enter_shop()
	game.shop.selected = 0
	Controls._changed_on = Engine.get_process_frames()
	motion.position = game.shop.origin()+game.shop._row(2).get_center()
	game._input(motion)
	verify(game.shop.selected==0,"Recentering cannot change the highlighted upgrade")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = game.shop.origin()+game.shop._back().get_center()
	game._input(press)
	verify(game.mode==Game.Mode.BEACH,"Clicks still work during the handoff")
	print("Keyboard controls: ",failed," failures.")
	quit(1 if failed>0 else 0)
