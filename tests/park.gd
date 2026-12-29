## Navigate into and out of overtime, clear a whole sculpture with real
## player rays and make sure only the score changes in the campaign.
extends SceneTree

const Game := preload("res://src/main.gd")
const Board := preload("res://src/ui/park_board.gd")
const Park := preload("res://src/play/park.gd")
var game: Game
var failed := 0


func _initialize() -> void:
	call_deferred("go")


func verify(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed += 1


func tap(key: String) -> void:
	var event := InputEventAction.new()
	event.action = key
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)


func click(rect: Rect2) -> void:
	var event := InputEventMouseButton.new()
	event.position = rect.get_center()
	event.pressed = true
	event.button_index = MOUSE_BUTTON_LEFT
	game._input(event)
	event.pressed = false
	game._input(event)


func open_park() -> Park:
	tap("ui_down")
	tap("ui_accept")
	verify(game.mode==Game.Mode.PARK and game.park.board.page==Board.Page.GALLERY,"Open the sculpture park from the receipt")
	return game.park


func go() -> void:
	game = Game.new()
	game.testing = true
	root.add_child(game)
	await physics_frame
	game._visit_park()
	verify(not game.park,"Overtime is unlocked by finishing")
	var book := game.book
	book.add_sand(game.terrain.finish(),.0)
	game.go_home()
	game.enter_shop()
	game.confirm_finish()
	game._final_action("launch")
	game._final_action("skip")
	var cash := book.cash
	var pose := game.player.pose()
	var first := open_park()
	tap("ui_down")
	tap("ui_accept")
	verify(first.board.page==Board.Page.GALLERY,"Second challenge needs six souvenirs")
	tap("ui_cancel")
	await process_frame
	verify(game.mode==Game.Mode.FINALE and not game.park and game.grounds.visible,"Return to report")
	for i in 12:
		book.finds[i] = true
	game._fit_mascot(0)
	var park := open_park()
	tap("ui_accept")
	await physics_frame
	var board := park.board
	verify(park.player.boots==4 and park.vacuum.mascot.current==0 and board.surges==3,"Borrowed gear and chosen accessory")
	verify(park.player.camera.current and not game.grounds.can_process(),"Campaign paused")
	Input.action_press("vacuum")
	for i in 5:
		await physics_frame
	Input.action_release("vacuum")
	verify(board.scoops==1 and board.cleared>0.0,"First shot carves the castle")
	tap("pause")
	var mass := park.terrain.field.mass
	for i in 8:
		await physics_frame
	verify(board.page==Board.Page.PAUSED and park.terrain.field.mass==mass,"Pause holds the round")
	tap("ui_down")
	tap("ui_accept")
	verify(board.scoops==0 and board.cleared==0 and park.terrain.field.mass>mass,"Reset pours fresh sand")
	tap("pause")
	click(board.button(2))
	verify(board.page==Board.Page.GALLERY,"Pause to gallery")
	click(board.button(2))
	verify(park.piece==2 and board.page==Board.Page.PLAY,"Duck unlocked at 12")
	park.player.warp(Vector3(0,23,0),0,88)
	verify(park.cut(false,true)==0 and board.surges==3,"Misses are free")
	tap("pause")
	click(board.button(2))
	click(board.button(1))
	verify(park.piece==1 and board.page==Board.Page.PLAY,"Start Triple Scoop")
	# Let the physics server register this fresh set of colliders.
	await physics_frame
	# Aim across each foot of the dish at standing eye height.
	for x in [-10,10,0]:
		park.player.warp(Vector3(x,.025,7.88),0,0)
		var amount := park.cut(false,true)
		park.terrain.flush()
		print("Surge at x=",x," removed ",amount," grains, now %.2f%% cleared."%(board.cleared*100))
		verify(amount>0,"Aimed surge reaches a support")
		await physics_frame
	verify(board.surges==0 and board.won and board.scoops==3 and board.largest>2000,"The dish collapses after three surges")
	verify(book.records==[0,3,0] and book.cash==cash,"Only the best score is banked")
	verify(park.stream.debris.pieces.size()>18 and park.camera.current,"The last shot catches the whole collapsing sundae in view")
	verify(park.terrain.chunks.is_empty(),"Falling pieces leave no stale colliders")
	if not board.won:
		quit(1)
		return
	park._physics_process(2.1)
	verify(board.page==Board.Page.RESULT and board.record,"New best screen")
	verify(park.stream.debris.pieces.is_empty(),"Every piece reaches the intake")
	tap("ui_accept")
	verify(park.terrain.field.cleared()==0 and board.surges==3 and not board.won,"Play again")
	tap("pause")
	click(board.button(3))
	await process_frame
	verify(game.mode==Game.Mode.FINALE and game.grounds.can_process() and game.title_cam.current,"Reopen the resort")
	verify(game.terrain.field.mass==0 and game.player.pose()==pose and book.sold==game.terrain.field.full,"Save pose and terrain never enter the park")
	var store := Game.Storage.new("user://park-test-%d.sav"%Time.get_ticks_usec())
	verify(store.write(book,game.terrain.field,pose.position,pose.yaw,pose.pitch),"Write campaign after park")
	var loaded := store.read()
	verify(loaded and loaded.career.records==[0,3,0] and loaded.mass==0,"Persist only the score")
	DirAccess.remove_absolute(store.path)
	var data := book.to_dict()
	data.records = [-1,0,0]
	var copy := Game.Career.new()
	verify(not copy.load_dict(data),"Reject negative scores")
	data.erase("records")
	verify(copy.load_dict(data) and copy.records==[0,0,0],"A campaign from before the park still loads")
	tap("ui_accept")
	game.go_home()
	await physics_frame
	verify(game.player.aim(8.0).get("collider")==game.post,"Normal collisions restored")
	print("Sculpture park: ",failed," failures.")
	quit(1 if failed>0 else 0)
