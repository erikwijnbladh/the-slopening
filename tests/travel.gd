## Hold return, buy boots, travel back to a crouched dig site, and save
## the round trip in progress. Use only a temporary file.
extends SceneTree

const Game := preload("res://src/main.gd")
const Storage := preload("res://src/play/storage.gd")
var game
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


func go() -> void:
	game = Game.new()
	game.testing = true
	root.add_child(game)
	var player = game.player
	player.warp(Vector3(-2,0.12,28.01),-33.7,-9.6)
	Input.action_press("crouch")
	for i in 30:
		await physics_frame
	var site = player.pose()
	Input.action_press("return")
	for i in 49:
		await physics_frame
	Input.action_release("crouch")
	Input.action_release("return")
	await physics_frame
	await physics_frame
	verify(game.post.nearby(player.position) and not player.crouched,"Return from a crouched dig")
	verify(game.ticket.position.distance_to(site.position)<.02,"Ticket retains previous position")
	tap("use")
	tap("return")
	verify(game.mode==Game.Mode.SHOP and not game.shop.round_trip(),"Need boots for a round trip")
	game.book.cash = game.book.price(3)
	game.purchase(3)
	verify(game.shop.round_trip(),"Activate immediately after purchase")
	var store := Storage.new("user://ticket-test-%d.sav"%Time.get_ticks_usec())
	var write := store.write(game.book,game.terrain.field,player.position,0.0,0.0,player.crouched,game.ticket)
	verify(write and store.read().get("ticket")==game.ticket,"Ticket persists in a save")
	DirAccess.remove_absolute(store.path)
	Input.action_press("return")
	tap("return")
	verify(game.mode==Game.Mode.BEACH and game.ticket.is_empty(),"Only use a ticket once")
	verify(player.crouched and absf(player.camera.position.y-1)<.01,"Crouched stance restored before standing")
	verify(player.position.distance_to(site.position)<.02 and absf(player.rotation_degrees.y-site.yaw)<.01 and absf(player.camera.rotation_degrees.x-site.pitch)<.01,"Precise working position and angle")
	for i in 63:
		await physics_frame
	verify(not game.post.nearby(player.position),"Holding R after a return cannot bounce the player back")
	Input.action_release("return")
	for i in 3:
		await physics_frame
	game.go_home()
	tap("use")
	verify(not game.shop.round_trip(),"No stale ticket after a normal visit")
	game.resume()
	# The final sweep is optional. Its button must coexist with the return
	# ticket even after opening the confirmation and cancelling it.
	var field = game.terrain.field
	game.book.add_sand(field.scoop(Vector3(0,4,.1),25.3),2)
	for method in ["shortcut","pad","click"]:
		player.restore_pose(site)
		game.go_home(true)
		tap("use")
		var shop = game.shop
		verify(shop.final_available and shop.round_trip(),"Late trip has both actions")
		verify(not shop._sweep().intersects(shop._trip()) and not shop._trip().intersects(shop._back()),"Buttons have separate click targets")
		tap("ui_accept")
		tap("ui_cancel")
		verify(game.mode==Game.Mode.SHOP and shop.round_trip(),"Cancelling the sweep retains the ticket")
		match method:
			"shortcut":
				tap("return")
			"pad":
				tap("ui_down")
				tap("ui_accept")
			"click":
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				click.position = shop.origin()+shop._trip().get_center()
				game._input(click)
		verify(game.mode==Game.Mode.BEACH and player.position.distance_to(site.position)<.02 and not game.book.finished,"Return after declining sweep via "+method)
	print("Beach boots: ",failed," failures.")
	quit(1 if failed>0 else 0)
