## The store's 33-second gameplay cut. Let the game advance normally at
## 60 physics ticks per second. Movie Maker records every two ticks.
extends "res://tools/trailer/beach.gd"


class Card extends "res://src/ui/drawing.gd":
	var phase := 0.0

	func _draw() -> void:
		var s := 1.48*(1+.05*sin(phase*6)*exp(-phase*3))
		draw_rect(Rect2(Vector2.ZERO,size),Color("05304531"))
		draw_set_transform(size*.5+Vector2(-253,-120)*s,deg_to_rad(-6),Vector2.ONE*s)
		logo()


func go() -> void:
	# Stay on the player camera for every shot. Release the extra camera
	# used by the cinematic before starting the game.
	cam.free()
	if args.size()<2 or not (audit or OS.has_feature("movie")):
		push_error("Use gameplay.py to record or check the gameplay cut.")
		quit(1)
		return
	game.testing = true
	game.sound.silent = audit
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.stream.rng.seed = 1234
	game.sound.rng.seed = 115
	game.sound.music = .64
	game.sound.effects = .83
	game.sound.ambience = .88
	sim(12)
	await first_visit()
	if not fails:
		await later_trips()
	if not fails:
		await card()
	game.sound.silence()
	ensure(count==993,"Expected exactly 993 frames")
	print("Gameplay cut ",count," frames, ",fails," errors")
	quit(1 if fails else 0)


func advance() -> void:
	await process_frame
	game.terrain.flush()
	count += 1


func first_visit() -> void:
	print("First scoop   ",count)
	for i in 180:
		var t := maxf(0,(i-9)/30.0)
		if i==9:
			Input.action_press("vacuum")
		face(-42.5+sin(t*.30)*47.5,-10.0-t*1.14)
		await advance()
	Input.action_release("vacuum")
	ensure(book.finds.has(0),"Missed the first duck")
	print("Cash shack   ",count)
	Input.action_press("return")
	for i in 114:
		if i<23:
			var a := smoothstep(0,25,i)
			face(lerpf(4.5,-63.5,a),lerpf(-16.5,4.0,a))
		if i==24:
			Input.action_release("return")
		if i==42:
			ensure(game.post.nearby(p.position),"Out of reach of the counter")
			game.enter_shop()
			ensure(game.mode==Game.Mode.SHOP and game.last_sale==20,"Expected a $20 sale")
		if i==78:
			game.shop._activate()
			ensure(book.levels[0]==1 and book.cash==5 and book.has_hose(),"Missed first upgrade")
			print("Sold $",game.last_sale,", fitted Seat Sweeper, $",book.cash," left   ",count)
		await advance()
	game.resume()
	print("Wider cut   ",count)
	for i in 111:
		var a := smoothstep(0.0,28.0,i)
		var b := maxf(0,(i-32)/30.0)
		face(lerpf(-64,47,a)-sin(b*1.46)*17,lerpf(-3,-16,a)-b*3.4)
		if i==31:
			Input.action_press("vacuum")
		await advance()
	Input.action_release("vacuum")
	ensure(book.sand_units>0,"Fitted tool did not collect sand")


func pickup(n:int, where:Vector3, yaw:float, pitch:float) -> bool:
	print("Cut to trip ",n,"   ",count)
	if not load_trip(n):
		return false
	# Clear notifications left by the preceding take. Leave the game HUD on.
	var hud := game.hud
	hud.lifetime = 0
	hud.site_lifetime = 0
	hud.souvenir_time = 0
	hud.pickups.clear()
	hud.grade_time = 0
	hud.flash = 0
	hud.reticle = 0
	hud.fill = 0
	game.vacuum.mascot.fit(book.mascot,book.shades)
	pose(where,yaw,pitch)
	return true


func later_trips() -> void:
	if not pickup(25,Vector3(.23,.18,12.24),-46,-5):
		return
	for i in 108:
		var t := i/30.0
		face(-46.0-65*smoothstep(0,106,i),6-12.5*sin(t*2.15))
		if i==6:
			Input.action_press("vacuum")
		if i==72:
			game.aim_and_cut(true,true)
		await advance()
	Input.action_release("vacuum")
	if not pickup(58,Vector3(-12.8,.26,11.02),19,21):
		return
	for i in 138:
		var t := i/30.0
		var b := smoothstep(0,76,i)
		face(19-43*smoothstep(0,115,i),21.0-48*b+7*sin(t*2.18))
		if i==4 or i==69:
			Input.action_press("jump")
		if i==16:
			Input.action_press("vacuum")
		if i==48:
			Input.action_release("jump")
		if i==65 and game.charge>=1:
			game.aim_and_cut(true,true)
		if i==95:
			Input.action_release("vacuum")
		await advance()
	Input.action_release("jump")
	if not pickup(68,Vector3(11.62,.26,-6.79),16,10):
		return
	for i in 120:
		var t := i/30.0
		face(16+12*smoothstep(4,92,i),10+5.9*sin(t*1.77)-63*smoothstep(38,105,i))
		if i==10:
			game.aim_and_cut(true,true)
		if i==44:
			Input.action_press("jump")
		if i==82:
			Input.action_press("vacuum")
		if i==100:
			Input.action_release("jump")
		if i==115:
			Input.action_release("vacuum")
		await advance()
	if not pickup(70,Vector3(-6.7,.12,10.75),-19,18):
		return
	Input.action_press("jump")
	for i in 150:
		var b := smoothstep(0,148,i)
		if i==7:
			Input.action_press("right")
		if i==57:
			Input.action_release("right")
		face(-19+28*smoothstep(6,88,i),18-67*b)
		await advance()
	Input.action_release("jump")
	ensure(p.position.y>20 and field.cleared()>.9,"Missed the wide view of the hotel")


func card() -> void:
	print("Title   ",count)
	game.title()
	game.menu.hide()
	game.sound.play("duck",.36,1.05,.11)
	var logo := Card.new()
	root.add_child(logo)
	for i in 72:
		logo.phase = i/30.0
		logo.queue_redraw()
		game.panorama = logo.phase
		game._pan_camera()
		await advance()
