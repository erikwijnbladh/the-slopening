## Exercise the actual main scene and disk-backed save slots, including
## switching beaches and continuing after a completed game. Never use live files.
extends SceneTree

const Game := preload("res://src/main.gd")
const Storage := preload("res://src/play/storage.gd")
var failures := 0
var folder := ""
var game: Game


func _initialize() -> void:
	call_deferred("go")


func verify(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func open_game() -> void:
	if change_scene_to_file("res://main.tscn")!=OK:
		push_error("Cannot load main scene")
		quit(1)
		return
	await scene_changed
	game = current_scene
	verify(game.mode==Game.Mode.MENU and game.menu.page=="title","Open title on launch")


func choose(label: String) -> void:
	game.menu.selection = game.menu.rows.find(label)
	verify(game.menu.selection>=0,"Available menu item "+label)
	game.menu._use(1)


func load_slot(i: int) -> void:
	choose("slots")
	choose("load%d"%i)
	await scene_changed
	game = current_scene
	verify(game.prefs.slot==i and game.storage.path==Storage.file_for(i),"Settings and slot agree")


func go() -> void:
	folder = "user://qa-relaunch-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(folder)!=OK:
		quit(1)
		return
	Storage.directory = folder
	await open_game()
	verify(game.prefs.path.get_base_dir()==folder and not game.storage.exists(),"Empty private folder")
	choose("new")
	game._adjust_setting(0,-1)
	var music := game.prefs.values[0]
	await physics_frame
	# Vacuum, autosave mid-shift, then go to the shack.
	Input.action_press("vacuum")
	for i in 235:
		game.player.warp(game.player.SPAWN,-42.5+sin(i*.005)*47.5,-10.0-i*.019)
		await physics_frame
		game.terrain.flush()
	Input.action_release("vacuum")
	game.auto_save = 22.0
	await physics_frame
	await physics_frame
	var during := game.storage.read()
	verify(during and during.career.sand_units>0 and during.volume==game.terrain.field.density,"Timed save includes an unsold bin and exact excavation")
	verify(game.book.finds.has(0),"First excavation picks up the duck")
	game._fit_mascot(0)
	game.go_home(true)
	game.enter_shop()
	game.purchase(0)
	var balance := game.book.cash
	verify(game.storage.read().career.levels[0]==1,"Purchase writes immediately")
	game.shop.selected = Game.Career.Part.BOOTS
	game.shop._activate()
	verify(game.storage.read().career.target==Game.Career.Part.BOOTS,"Track an upgrade on disk")
	game.resume()
	game.pause_game()
	choose("title")
	var first := game.storage.read()
	verify(game.menu.slot_used==[true,false,false],"One occupied slot")
	# A missing or unwritable settings folder must block slot changes
	# before any live game data can be retired or overwritten.
	var options := game.prefs.path
	game.prefs.path = folder.path_join("missing/options.cfg")
	game._adjust_setting(0,-1)
	verify(game.menu.settings_failed,"Report unsaved options")
	choose("slots")
	choose("load1")
	verify(game.menu.page=="title" and game.prefs.slot==0,"Failed selection keeps original beach")
	choose("slots")
	choose("clear0")
	choose("reset")
	verify(game.storage.exists() and not FileAccess.file_exists(game.storage.path+".previous"),"Failed reset keeps original file")
	game.prefs.path = options
	game._adjust_setting(0,1)
	verify(not game.menu.settings_failed,"Options recover on next successful write")
	await load_slot(1)
	verify(game.mode==Game.Mode.BEACH and game.book.cash==0 and game.terrain.field.cleared()==0,"Second slot starts fresh")
	verify(game.prefs.values[0]==music,"Options carry across slots")
	verify(game.book.target==-1,"Each beach has its own upgrade target")
	# Skip the sweep animation and close the scene immediately after settlement.
	var f := game.terrain.field
	game.book.add_sand(f.scoop(Vector3(0,4,.1),25.3),2)
	game.go_home()
	game.enter_shop()
	game.confirm_finish()
	game._final_action("launch")
	game._final_action("skip")
	var earnings := game.book.cash
	verify(game.storage.read().career.finished,"Final receipt writes before exit")
	await open_game()
	verify(game.prefs.slot==1 and game.menu.slot_titles[1]=="Beach open","Boot the last selected slot")
	choose("continue")
	verify(game.book.finished and game.terrain.field.mass==0 and game.terrain.chunks.is_empty(),"A finished beach stays empty after reboot")
	verify(game.book.cash==earnings and game.finds.positions.size()==12,"Keep final balance and lost property")
	game.pause_game()
	choose("title")
	await load_slot(0)
	verify(game.book.cash==balance and game.book.levels[0]==1 and not game.book.finished,"Recover the earlier shift after finishing another")
	verify(game.terrain.field.density==first.volume and game.ticket==first.ticket,"Terrain and return destination preserved")
	verify(game.book.target==Game.Career.Part.BOOTS and game.book.shortfall()==95-balance,"Restore the shopping goal")
	verify(game.vacuum.mascot.visible and game.vacuum.mascot.current==0,"Restore the clip-on duck for this slot")
	verify(game.player.position.distance_to(first.position)<.03,"Restore player pose")
	game.pause_game()
	choose("title")
	var path := Storage.file_for(0)
	var last_good := FileAccess.get_file_as_bytes(path+".bak")
	var torn := FileAccess.open(path,FileAccess.WRITE)
	torn.store_string("power cut")
	torn.close()
	await open_game()
	verify(game.storage.keep_backup and not game.save_blocked,"Open fallback after interrupted save")
	choose("continue")
	verify(game.save_game() and FileAccess.get_file_as_bytes(path+".bak")==last_good,"Preserve last good backup after recovery")
	game.pause_game()
	choose("title")
	var damaged := FileAccess.open(Storage.file_for(2),FileAccess.WRITE)
	damaged.store_string("broken")
	damaged.close()
	await load_slot(2)
	verify(game.save_blocked and game.mode==Game.Mode.MENU,"Unreadable save cannot be overwritten by autosave")
	choose("continue")
	verify(game.menu.page=="slots" and FileAccess.get_file_as_string(Storage.file_for(2))=="broken","Continue redirects to slot picker with contents intact")
	choose("clear2")
	choose("stay")
	verify(game.menu.page=="slots","Default choice preserves the file")
	choose("clear2")
	choose("reset")
	await scene_changed
	game = current_scene
	verify(not game.save_blocked and game.mode==Game.Mode.BEACH and game.prefs.slot==2,"Fresh third beach")
	verify(FileAccess.get_file_as_string(Storage.file_for(2)+".previous")=="broken","Old data retained for recovery")
	current_scene.free()
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	Storage.directory = "user://"
	print("Save slots and relaunch: ",failures," failures.")
	quit(1 if failures else 0)
