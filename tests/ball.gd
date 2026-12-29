## The vacuum never charges for picking up a beach ball. Use a real
## ballistic toss after clearing the pool to verify the one-time bonus.
extends SceneTree

const Game := preload("res://src/main.gd")
const Places := preload("res://src/world/locations.gd")
const Career := preload("res://src/play/career.gd")
var game
var failed := 0


func _initialize() -> void:
	call_deferred("go")


func verify(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed += 1


func go() -> void:
	game = Game.new()
	game.testing = true
	root.add_child(game)
	var p = game.player
	var ball = game.balls[0]
	await physics_frame
	for i in 40:
		await physics_frame
	for each in game.balls:
		verify(absf(each.position.y-.28)<.04 and each.velocity.length()<.1,"Every ball starts on a stable surface")
	var home = ball.position
	p.warp(p.SPAWN,-105,-25.5)
	await physics_frame
	await physics_frame
	verify(game.hud.focus=="ball","Can target a beach ball")
	Input.action_press("vacuum")
	for i in 25:
		await physics_frame
	verify(game.held_ball==ball,"Grab a beach ball through the player ray")
	verify(absf(ball.position.distance_to(p.camera.global_position)-1.49)<.07,"The ball rests at the nozzle")
	verify(game.book.sand_units==0 and game.book.bonus==0,"A toy never counts as sand or treasure")
	game.pause_game()
	Input.action_release("vacuum")
	verify(game.held_ball==null and not ball.tossed,"Pause drops the ball without launching")
	game.resume()
	# The original player still has access to a trick shot after the credits.
	game._settle()
	var first := game.book.cash as int
	var origin: Vector3 = Places.POSITIONS[2]+Vector3(0,.01,8.6)
	for turn in 2:
		p.warp(origin,0,0)
		ball.position = p.camera.global_position + Vector3.FORWARD*2
		ball.velocity = Vector3.ZERO
		for i in 2:
			await physics_frame
		Input.action_press("vacuum")
		for i in 22:
			await physics_frame
		verify(game.held_ball==ball,"Can play after the resort opens")
		Input.action_release("vacuum")
		for i in 3:
			await physics_frame
		verify(game.held_ball==null and ball.tossed and ball.velocity.z<-9,"Release launches the ball")
		for i in 135:
			await physics_frame
		print("Shot ",turn+1," settles at ",ball.position)
		verify(ball.floating and absf(ball.position.y-1.10)<.085,"Water supports the ball")
		verify(game.book.pool_shot and game.book.cash==first+250,"One pool payment per island")
	var saved: Dictionary = game.book.to_dict()
	var book := Career.new()
	verify(book.load_dict(saved) and book.pool_shot,"Remember pool bonus on reload")
	saved.erase("pool_shot")
	verify(book.load_dict(saved) and not book.pool_shot,"Support saves from before the bonus")
	ball.position = Vector3(56,-1.47,56)
	await physics_frame
	await physics_frame
	verify(ball.position.distance_to(home)<.15,"The tide returns out-of-bounds balls")
	print("Beach ball: ",failed," failures.")
	quit(1 if failed>0 else 0)
