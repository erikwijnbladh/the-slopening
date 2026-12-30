extends SceneTree
## Start on the default dune and use the exact same shop buttons, camera,
## save files and menu actions as a player. Keep test slots in a new folder.
const Game := preload("res://src/main.gd")
const Controls := Game.Controls
const Storage := Game.Storage
const Flight := Game.Flight
const Grid := Flight.Grid
const C := Flight.Contract
const Page := Flight.Page

var failures := 0
var folder := ""
var game: Game


func _initialize() -> void:
	go.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func open_game() -> void:
	if change_scene_to_file("res://main.tscn")!=OK:
		push_error("No game scene")
		quit(1)
		return
	await scene_changed
	game = current_scene
	check(game.menu.page=="title","Title on relaunch")


func act(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)


func click(pos: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.pressed = true
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	game._input(e)
	e.pressed = false
	game._input(e)


func go() -> void:
	folder = "user://qa-orbit-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(folder)!=OK:
		quit(1)
		return
	Storage.directory = folder
	await open_game()
	act("ui_accept")
	await physics_frame
	var old := game.book.to_dict()
	old.erase("orbit")
	var restored := Game.Career.new()
	check(restored.load_dict(old) and not restored.orbit.entered,"Open a pre-orbit save")
	check(not game.book.has_hose(),"Unmodified tool stays on the island")
	game.launch()
	check(not game.flight and game.mode==Game.Mode.BEACH,"Earn an upgrade before launch")
	Input.action_press("vacuum")
	for i in 235:
		game.player.warp(game.player.SPAWN,-42.5+sin(i*.005)*47.5,-10.0-i*.019)
		await physics_frame
		game.terrain.flush()
	Input.action_release("vacuum")
	var units := game.book.sand_units
	check(units>0 and game.book.appraise()>=15,"Earliest load can purchase a part")
	game.go_home(true)
	game.enter_shop()
	act("ui_accept")
	var cash := game.book.cash
	var density := game.terrain.field.density.duplicate()
	var beach_position := game.player.position
	var ticket := game.ticket.duplicate()
	check(game.book.has_hose() and game.book.levels[0]==1,"First part unlocks the hose")
	click(game.shop.origin()+game.shop._launch_button().get_center())
	check(game.mode==Game.Mode.ORBIT and game.island.visible,"Launch over the cash shack")
	var f := game.flight
	var job := game.book.orbit
	check(f.board.page==Page.LAUNCH,"Zoom out from home on first visit")
	check(f.camera.current and not game.player.visible,"Switch camera")
	act("ui_accept")
	check(f.board.page==Page.PLAY and not game.island.visible and not game.grounds.visible,"Skip intro")
	check(game.player.visible and f.camera.environment==f.globe.stars,"Release the island camera")
	await physics_frame
	check(f.board.aimed and f.drill.target>=0,"Point at the planet")
	var id := f.drill.target
	Input.action_press("vacuum")
	for i in 65:
		await physics_frame
	Input.action_release("vacuum")
	check(job.depth[id]==3 and job.removed>=3 and job.pay>=7,"Dig down through three layers")
	check(f.debris.debris.size()>0,"Debris in flight")
	act("jump")
	await physics_frame
	check(job.zoom==1.0,"Zoom on the hole")
	act("return")
	for i in 31:
		await physics_frame
	check(f.drill.target>=0 and job.depth[f.drill.target]<3,"Locate the nearest rim")
	var yaw := job.orientation
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(32,-48)
	Controls._changed_on = -2
	game._input(motion)
	check(f.board.reticle!=f.board.size*.5,"Mouse steers the brush")
	Input.action_press("left")
	for i in 10:
		await physics_frame
	Input.action_release("left")
	check(job.orientation!=yaw,"Movement spins the globe")
	act("journal")
	check(f.board.page==Page.TIPS,"Open orbital controls")
	act("pause")
	check(f.board.page==Page.PLAY,"Back to work")
	act("pause")
	var before := job.elapsed
	await physics_frame
	check(job.elapsed==before,"Pause protects the timer")
	var snapshot := job.snapshot()
	var data := game.storage.read()
	check(data.career.orbit==snapshot,"Save exact tilt, damage and unsold cargo")
	click(f.board.hitbox(4).get_center())
	check(not game.flight and game.menu.visible,"Save orbit and exit")
	await open_game()
	check(game.book.orbit.active and "beach" in game.menu.rows,"Return directly or choose a beach")
	act("ui_accept")
	f = game.flight
	job = game.book.orbit
	check(f and f.board.page==Page.PLAY,"Continue in orbit")
	check(job.snapshot()==snapshot,"Reopen hole in the same orientation")
	check(game.book.sold==units and game.book.cash==cash,"Unchanged island sales")
	check(game.ticket==ticket and game.player.position.is_equal_approx(beach_position),"Keep beach pose and ticket")
	check(game.terrain.field.density==density,"Keep exact beach excavation")
	await physics_frame
	# Sweep across the surface through the camera. Stop on a full bin.
	Input.action_press("right")
	Input.action_press("vacuum")
	for i in 1200:
		await physics_frame
		if job.fullness()>=1.:
			break
	Input.action_release("vacuum")
	Input.action_release("right")
	check(job.fullness()>=1. and job.pay>=job.price(0),"First full bin pays for wider nozzle")
	var value := job.pay
	act("use")
	check(f.board.page==Page.SHOP and job.pay==0 and job.cash==value,"Sell orbit cargo")
	click(f.board.hitbox(0).get_center())
	check(job.ranks[0]==1 and job.diameter()>264,"Fit a wider nozzle")
	check(game.storage.read().career.orbit.ranks[0]==1,"Save purchases immediately")
	act("pause")
	act("pause")
	click(f.board.hitbox(3).get_center())
	await physics_frame
	check(game.mode==Game.Mode.BEACH and game.player.camera.current and game.grounds.visible,"Back on the beach")
	check(game.book.cash==cash and game.ticket==ticket,"Independent accounts")
	game.pause_game()
	click(game.menu._rect("orbit").get_center())
	f = game.flight
	check(f and job.depth[id]==3,"Pause menu returns to the same hole")
	f.pause()
	f._choice("beach")
	check(not game.book.orbit.active and not game.sound._space,"Return to beach music")
	main_cleanup()


func main_cleanup() -> void:
	current_scene.free()
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	Storage.directory = "user://"
	print("Orbital flight: ",failures," failures.")
	quit(1 if failures else 0)
