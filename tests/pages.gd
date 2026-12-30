## Keyboard, stick and pointer navigation, preference persistence, file rollover.
## All writes use isolated, disposable file names.
extends SceneTree

const Game := preload("res://src/main.gd")
const Prefs := preload("res://src/play/preferences.gd")
const Storage := preload("res://src/play/storage.gd")

var game
var failed := 0


func _initialize() -> void:
	call_deferred("go")


func verify(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed += 1


func key(code: Key) -> void:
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
	var menu = game.menu
	verify(menu.page=="title" and game.title_cam.current,"Title camera")
	key(KEY_DOWN)
	key(KEY_ENTER)
	verify(menu.page=="slots" and menu.rows.size()==4,"Three empty slots + Back")
	key(KEY_ESCAPE)
	click("options")
	verify(menu.page=="options","Open options with mouse")
	var before: int = game.prefs.values[0]
	key(KEY_LEFT)
	verify(game.prefs.values[0]==before-1,"Keyboard changes music")
	click("5")
	verify(game.prefs.values[5]==1,"Pointer changes toggle setting")
	var move := InputEventJoypadMotion.new()
	move.axis = JOY_AXIS_LEFT_Y
	move.axis_value = .85
	for i in 12:
		game._input(move)
	verify(menu.selection==6,"One gamepad tilt moves only one row")
	move.axis_value = 0
	game._input(move)
	move.axis_value = .97
	game._input(move)
	verify(menu.selection==7,"Releasing and tilting again moves another row")
	var file := "user://pages-test-%d"%Time.get_ticks_usec()
	var prefs := Prefs.new()
	prefs.path = file+".cfg"
	prefs.slot = 2
	for i in prefs.values.size():
		prefs.adjust(i,1)
	prefs.write()
	var loaded := Prefs.new()
	loaded.path = prefs.path
	loaded.read()
	verify(loaded.slot==prefs.slot and loaded.values==prefs.values,"Save all settings, including names with spaces")
	DirAccess.remove_absolute(prefs.path)
	click("restore")
	verify(game.prefs.values==Prefs.DEFAULTS,"Options restore")
	click("back")
	click("new")
	verify(game.mode==Game.Mode.BEACH and game.player.camera.current,"Enter first person")
	move.axis_value = 0
	game._input(move)
	key(KEY_ESCAPE)
	move.axis_value = .83
	game._input(move)
	verify(menu.selection==1,"A stick released on the beach can select the next menu row")
	key(KEY_ESCAPE)
	move.axis_value = -.92
	game._input(move)
	key(KEY_ESCAPE)
	game._input(move)
	verify(menu.selection==0,"A stick held while pausing does not move the cursor")
	move.axis_value = 0
	game._input(move)
	key(KEY_ESCAPE)
	key(KEY_TAB)
	verify(game.mode==Game.Mode.JOURNAL and game.journal.visible,"Open island guide")
	key(KEY_Q)
	key(KEY_RIGHT)
	key(KEY_DOWN)
	verify(game.journal.page==1 and game.journal.cursor[1]==5,"Navigate souvenir sheet")
	key(KEY_ENTER)
	game._refresh_hud(.01)
	verify(game.mode==Game.Mode.BEACH and game.hud.waypoint==11,"Pin missing souvenir")
	game.book.finds[5] = true
	game._refresh_hud(.01)
	verify(game.hud.waypoint==-1,"Collected pin clears")
	game._fit_mascot(0)
	verify(game.book.mascot==-1 and not game.vacuum.mascot.visible,"Only collected souvenirs can be clipped on")
	key(KEY_TAB)
	key(KEY_Q)
	key(KEY_ENTER)
	verify(game.mode==Game.Mode.BEACH and game.book.mascot==5 and game.vacuum.mascot.current==5,"Mount a souvenir from the guide")
	var data = game.book.to_dict()
	var book := Game.Career.new()
	verify(book.load_dict(data) and book.mascot==5,"Remember the item")
	data.mascot = 9
	verify(not book.load_dict(data),"Reject unknown souvenir ownership")
	data.erase("mascot")
	verify(book.load_dict(data) and book.mascot==-1,"Load a save from before the accessory was introduced")
	key(KEY_TAB)
	key(KEY_Q)
	key(KEY_ENTER)
	verify(game.book.mascot==-1 and not game.vacuum.mascot.visible,"Remove the accessory")
	game.book.finds[0] = true
	game.book.shades = true
	game._fit_mascot(0)
	verify(game.vacuum.mascot.glasses.visible,"New sunglasses fit the duck")
	verify(book.load_dict(game.book.to_dict()) and book.shades,"Keep the shades in the same slot")
	game._fit_mascot(5)
	verify(not game.vacuum.mascot.glasses.visible,"No sunglasses on the sunscreen")
	data.erase("shades")
	verify(book.load_dict(data) and not book.shades,"Older saves default to no shades")
	data.shades = 1
	verify(not book.load_dict(data),"Reject malformed accessory flags")
	game._fit_mascot(-1)
	key(KEY_ESCAPE)
	verify(menu.page=="pause","Pause with Escape")
	click("map")
	key(KEY_DOWN)
	key(KEY_ENTER)
	game._refresh_hud(.01)
	verify(game.mode==Game.Mode.BEACH and game.hud.waypoint==1,"Pin site from pause menu")
	key(KEY_ESCAPE)
	click("return")
	verify(game.mode==Game.Mode.BEACH and game.post.nearby(game.player.position),"Emergency return")
	key(KEY_E)
	verify(game.mode==Game.Mode.SHOP,"Keyboard opens shop")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	click("title")
	verify(game.mode==Game.Mode.MENU and game.menu.page=="title","Pause to title")
	var store := Storage.new(file+".sav")
	for i in 4:
		game.book.cash = i
		verify(store.write(game.book,game.terrain.field,Vector3.ZERO,0.0,0.0),"Write to unique file")
		verify(store.read().career.cash==i,"Most recent save loaded")
	verify(store.retire() and not store.exists(),"Retire both files")
	verify(Storage.new(store.path+".previous").read().career.cash==3,"Retired game recoverable")
	for suffix in [".previous",".previous.bak"]:
		DirAccess.remove_absolute(store.path+suffix)
	print("Menus and persistence: ",failed," failures.")
	quit(1 if failed>0 else 0)
