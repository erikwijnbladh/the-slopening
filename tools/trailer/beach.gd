## In-engine footage for the trailer. The take names select independent
## camera moves and real player actions. No player saves are read or written.
extends SceneTree

const Game := preload("res://src/main.gd")
const STEP := 1.0/60
var args := OS.get_cmdline_user_args()
var game := Game.new()
var p := game.player
var book := game.book
var field := game.terrain.field
var cam := Camera3D.new()
var proof := args.has("proof")
var audit := args.has("audit")
var fails := 0
var folder: String
var count := 0
var keys: Array
var log_events := false
var now := -1


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	args.erase("proof")
	if args.size()<3:
		push_error("Specify a destination or audit, a fixture folder and the take names.")
		quit(1)
		return
	folder = args[0]
	if not audit and DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_error("Cannot create "+folder)
		quit(1)
		return
	game.testing = true
	game.sound.silent = true
	root.add_child(game)
	game.prefs.values[8] = 2 if not proof else 1
	game.prefs.apply(game,true,false)
	game.set_physics_process(false)
	game.set_process(false)
	game.set_process_input(false)
	game.shop.set_process(false)
	game.stream.rng.seed = 1234
	game.sound.rng.seed = 45
	root.add_child(cam)
	cam.far = 435
	game.hud.hide()
	game.finds.picked_up.connect(found)
	await physics_frame
	sim(8)
	var takes := {
		"island":island,
		"sale":sale,
		"second":second,
		"tunnel":tunnel,
		"boat":boat,
		"glide":glide,
		"cone":cone,
		"returning":returning,
	}
	var selected := 0
	for key in takes:
		if args.has(key):
			print("Setting up ",key)
			selected+=1
			await takes[key].call()
			if fails:
				break
	if not selected:
		push_error("No known take selected")
		fails+=1
	print("Printed ",count," frames, ",fails," errors")
	quit(1 if fails else 0)


func found(kind:int, value:int) -> void:
	if log_events:
		print("  ",now," ",Game.Finds.NAMES[kind]," +$",value)


func sim(steps:int) -> void:
	for i in steps:
		game._physics_process(STEP)
		game.terrain.flush()


func pose(pos:Vector3, yaw:float, pitch:float) -> void:
	p.warp(pos,yaw,pitch)
	game.finds.update_nearby(pos,true)
	game.aim_and_cut(false,false)
	game._refresh_hud(.001)


func face(yaw:float, pitch:float) -> void:
	p.look(Vector2(p.rotation.y-deg_to_rad(yaw),p.camera.rotation.x-deg_to_rad(pitch)))


func camera(at:Vector3, target:Vector3, fov:float, bank:float=0) -> void:
	cam.make_current()
	game.vacuum.hide()
	cam.position = at
	cam.look_at(target)
	cam.rotate_object_local(Vector3.FORWARD,deg_to_rad(bank))
	cam.fov = fov


func player_view(fov:=69.0) -> void:
	game.hud.hide()
	game.vacuum.show()
	p.camera.make_current()
	p.camera.fov = fov


func snap(key:String, frame:int) -> void:
	if frame in keys:
		print(key," ",frame," player ",p.position.snapped(Vector3.ONE*.01),
			" focus ",game.hud.focus," $",book.appraise()," bin %.2f%% cleared %.3f%%"%[100*book.fullness(),field.cleared()*100])
	if audit or (proof and not frame in keys):
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var at := folder.path_join("%s-%04d.png"%[key,frame])
	var pic := root.get_texture().get_image()
	if pic.save_png(at)!=OK:
		push_error("Cannot save "+at)
		quit(1)
		return
	count+=1
	if proof or frame%25==0:
		print(at," ",pic.get_size())


func ensure(ok:bool, message:String) -> void:
	if not ok:
		push_error(message)
		fails+=1


func stage(n:int) -> bool:
	if not load_trip(n):
		return false
	game.hud.hide()
	game._fit_mascot(0)
	return true


func load_trip(n:int) -> bool:
	game.terrain.flush()
	var data := Game.Storage.new(args[1].path_join("trip-%03d.sav"%n)).read()
	if data.is_empty():
		ensure(false,"Missing fixture for trip %d"%n)
		return false
	field.generate()
	ensure(field.restore(data.volume),"Bad sand")
	for key in game.terrain.chunks:
		field.dirty[key] = true
	game.terrain.flush()
	game.finds.free()
	game.finds = Game.Finds.new()
	game.add_child(game.finds)
	ensure(book.load_dict(data.career),"Bad career")
	game.vacuum.equip(book.levels[0],false)
	game.finds.build(book,field,game.coast.short_wind)
	game.finds.picked_up.connect(game._on_find)
	game.finds.picked_up.connect(found)
	game.receipt.finds = game.finds
	game.journal.finds = game.finds
	for k in 6:
		game.resort._check(k,false)
	game.vacuum.swap = 0
	game.vacuum.kick = 0
	game.vacuum.sway = Vector2.ZERO
	game.charge = 1
	game.cooldown = 0
	game.stream.reset()
	print("Trip ",n," ",book.levels,"  cleared ",field.cleared(),"  ",book.stamps.keys())
	return fails==0


func island() -> void:
	# Glide in with a gull, then match the vantage over the empty resort.
	keys = [0,8,19,32,46,54,63,70]
	var bird := Game.Coast.Gull.new()
	root.add_child(bird)
	bird.build(0,Game.Coast.FLIGHT[0])
	var start := Vector3(-29,17.4,57.82)
	var end := Vector3(-4.4,8.75,35.6)
	var sun := game.island.sun
	var fill := DirectionalLight3D.new()
	root.add_child(fill)
	fill.look_at(Vector3(-.43,-.45,-.66))
	fill.light_energy = .1
	fill.light_color = Color("fff3d4")
	sun.look_at(Vector3(-.72,-.38,.83))
	sun.light_energy = .313
	sun.light_color = Color("ffdfa9")
	game.island.environment.ambient_light_color = Color("c6e7ff")
	game.island.environment.fog_density = .00196
	game.island.environment.sky.sky_material.set_shader_parameter("sun",Vector3(.32,.23,-.88))
	for i in 71:
		var t:=i/70.0
		var point:=start.lerp(end,t)+Vector3(-1.3,-1.7,-.72)*sin(PI*t)
		camera(point,Vector3(1,5.64-t*2.7,4.23+t*10.44),42.4+5.25*t,6.6-9.6*t)
		bird.fly(i/30.0)
		bird.position = cam.to_global(Vector3(-.96+t*3.8,.31-.58*sin(PI*t)+1.36*pow(t,4),-2.52-t*3.91))
		bird.look_at(Vector3(29,9,13))
		bird.rotate_object_local(Vector3.FORWARD,.33*sin(PI*t)-.18)
		await snap("island",i)
	bird.free()
	fill.free()
	sun.look_at(-Game.Island.SUN_DIR)
	sun.light_energy=.214
	sun.light_color=Color("fff0df")
	game.island.environment.ambient_light_color=Color("accef6")
	game.island.environment.fog_density=.0031
	game.island.environment.sky.sky_material.set_shader_parameter("sun",Game.Island.SUN_DIR)


func sale() -> void:
	player_view(67.0)
	log_events = true
	keys = [0,8,13,17,26,34,41,54,73,91,99]
	for i in 102:
		now=i
		if i==10:
			Input.action_press("vacuum")
		var t:=smoothstep(8,99,i)
		face(-42.5+32*t,-10.0-6.1*t-3.1*sin(t*PI))
		p.camera.fov=67+2.5*t
		sim(2)
		if i<94:
			await snap("first",i)
	ensure(book.finds.has(0),"Missed duck")
	# Skip an uneventful part of the first fill, right up to the clack.
	for i in 255:
		if book.fullness()>=1.0:
			break
		var t:=i/30.0
		face(-10.5+14.4*sin(t*1.78),-16.1-9.4*sin(.61*t))
		p.camera.fov=67
		sim(2)
	Input.action_release("vacuum")
	ensure(book.fullness()>=1.0,"First bin still has room")
	ensure(book.appraise()>=15,"Cannot afford upgrade")
	print("First haul ",book.appraise(),"  fullness ",book.fullness())
	log_events=false
	keys=[0,12,24,36,47,58]
	for i in 59:
		var t:=i/58.0
		var loc:=Vector3(0,3.55,9.21).lerp(Vector3(-.04,1.81,4.16),t*t*.7+t*.3)
		var target:=Vector3(0,3.34-1.86*smoothstep(.31,.98,t),1.25)
		camera(game.post.to_global(loc),game.post.to_global(target),35+27*t*t*t,4.7*(1-t))
		if i<47:
			await snap("shack",i)
	game.go_home()
	player_view(68)
	sim(6)
	game.enter_shop()
	ensure(game.last_sale>=15,"No sale")
	keys=[0,14,30,31,34,40,59]
	for i in 60:
		if i==31:
			game.shop._activate()
		game.shop._process(1.0/30)
		await snap("buy",i)
	print("Upgrade ",book.levels,"  $",book.cash)
	ensure(book.levels[0]==1,"No first nozzle")
	game.resume()
	game.guide()
	game.journal._flip(1)
	game.journal._pick()
	ensure(book.mascot==0,"Clip on the souvenir")
	player_view(66)
	pose(Vector3(-1.23,.1,27.28),14,-8)
	sim(4)
	keys=[0,8,16,24,34,42,55,61]
	for i in 62:
		if i==3:
			Input.action_press("vacuum")
		var t:=i/61.0
		face(14+21*sin(t*PI*.97),-8.0-10.4*sin(t*3.11))
		sim(2)
		if i<50:
			await snap("sweeper",i)
	Input.action_release("vacuum")
	ensure(book.sand_units>0,"No second haul")


func second() -> void:
	if not stage(15):
		return
	player_view()
	# Work down from the top of the dune to pay for a Leaf Eater.
	for i in 64:
		var col:=Vector3(7.84,0,-13.21+i/9*1.08)
		var y:=Game.Terrain.Sand.height(col.x,col.z)
		while field.value_at(col+Vector3.UP*y)<128 and y>0:
			y-=.15
		p.warp(col+Vector3.UP*(y+.72),180,-88)
		game.cooldown=0
		game.aim_and_cut(true,i==0)
		game.terrain.flush()
		if book.fullness()>=1 or book.appraise()>232:
			break
	print("Second sale ",book.cash," + ",book.appraise()," bin ",book.fullness())
	game.go_home()
	game.enter_shop()
	ensure(book.cash>=book.price(0),"Cannot afford the next model")
	keys=[0,5,11,14,21,28]
	for i in 29:
		if i==10:
			game.shop._activate()
		game.shop._process(1.0/30)
		await snap("second",i)
	ensure(book.levels[0]==4,"No Leaf Eater")
	game.resume()
	game.hud.hide()


func tunnel() -> void:
	# Cut a real tunnel through the darker sand east of the Drift Inn.
	if not stage(43):
		return
	player_view()
	var pos:=Vector3(.32,.08,4.1)
	pose(pos,-90,-1)
	await physics_frame
	p.light.visible=true
	for i in 12:
		var big:=game.charge==1.0 and i>1
		var m:=game.aim_and_cut(true,big)
		game.terrain.flush()
		sim(14)
		if book.fullness()>=1:
			game.go_home(true)
			game.enter_shop()
			game.back_to_dig()
			game.hud.hide()
			sim(15)
		var hit: Vector3=p.aim(32.0).get("position",Vector3.INF)
		print("Cut ",i," ",m," @ ",pos.x," next ",hit," $, m³ ",book.appraise()," ",book.amount())
		if i in [4,7,10]:
			pos.x+=2.6
			pose(pos,-90,0)
	sim(68)
	keys=[0,8,17,26,32,41,48,53,60,67,74,78]
	for i in 79:
		var t:=i/91.0
		var forward:=Vector3(6.84+17.6*t+.6*t*t,.042+.024*sin(t*25),4.09-.1*sin(t*4.2))
		var yaw:=-90+1.6*sin(t*6)
		var tilt:=.2+1.3*sin(t*8.6)+5.9*smoothstep(.43,.99,t)
		p.warp(forward,yaw,tilt)
		if i==4:
			Input.action_press("vacuum")
		if i==58:
			p.light.hide()
		sim(2)
		# Keep the dolly steady past the lip of the tunnel.
		p.warp(forward,yaw,tilt)
		await snap("tunnel",i)
	Input.action_release("vacuum")
	p.light.hide()


func boat() -> void:
	if not stage(68):
		return
	player_view()
	pose(Vector3(4.34,.31,-23.4),-171,6)
	sim(4)
	keys=[0,9,10,17,28,37,51,60,67,72]
	for i in 73:
		var t:=i/30.0
		var push:=smoothstep(0,30,i)
		var rise:=smoothstep(22,102,i)
		var at:=Vector3(4.34+5.1*rise,.31+.36*push+8.5*rise,-25.1+1.91*push-.48*rise)
		p.warp(at,-164-34.6*rise,5+3*sin(t*2.7)-56*rise)
		if i==10:
			var change:=game.aim_and_cut(true,true)
			print("Excavated ",change*Game.Terrain.Sand.PER_UNIT," m³")
			ensure(change>0,"Missed blast")
		var yaw:=p.rotation_degrees.y
		var tilt:=p.camera.rotation_degrees.x
		sim(2)
		p.warp(at,yaw,tilt)
		await snap("boat",i)


func glide() -> void:
	if not stage(58):
		return
	player_view(69)
	pose(Vector3(-12.8,.26,11.02),19,21)
	sim(5)
	keys=[0,11,24,33,40,47,54,64,69,77,86,98,110,121]
	for i in 122:
		var t:=i/30.0
		var b:=smoothstep(0,76,i)
		face(19-43*smoothstep(0,115,i),21.0-48*b+7*sin(t*2.18))
		var height:=minf(9.8,maxf(0,(i-4)*.215))-2.3*smoothstep(56,73,i)+8.7*smoothstep(74,120,i)
		p.warp(Vector3(-12.8,height+.054,11.02),p.rotation_degrees.y,p.camera.rotation_degrees.x)
		if i==16:
			Input.action_press("vacuum")
		if i==65:
			ensure(game.charge>=1 and game.aim_and_cut(true,true)>0,"Poolside surge")
		if i==95:
			Input.action_release("vacuum")
		sim(2)
		await snap("glide",i)
	ensure(book.appraise()>100,"Missing the poolside dune")


func returning() -> void:
	# Return along the reverse arc. The sand comes from the actual
	# sequence of clear_beach saves. Hold on the reopened island.
	var bird:=Game.Coast.Gull.new()
	root.add_child(bird)
	bird.build(0,Game.Coast.FLIGHT[0])
	var exposure:=game.island.environment
	exposure.ambient_light_color=Color("c7eaff")
	exposure.fog_density=.00148
	var sun:=game.island.sun
	sun.look_at(Vector3(-.84,-.92,-.34))
	sun.light_energy=.317
	sun.light_color=Color("ffe5b8")
	exposure.sky.sky_material.set_shader_parameter("sun",Vector3(.34,.48,-.77))
	keys=[0,5,10,16,24,33,42,49,53,60,67,75,82,90,99,106]
	var last:=-1
	var settled:=false
	game.finds.hide()
	game.hud.hide()
	p.light.hide()
	game.stream.reset()
	field.generate()
	for key in game.terrain.chunks:
		field.dirty[key] = true
	game.terrain.flush()
	for i in 107:
		var t:=i/106.0
		var point:=minf(1.0,maxf(0,(i-1)/67.0))
		var next:=int(71*pow(point,.42))
		if next!=last and next>0 and (not (proof or audit) or i in keys or next==71):
			var data:=Game.Storage.new(args[1].path_join("trip-%03d.sav"%next)).read()
			if data.is_empty():
				ensure(false,"Missing time lapse trip %d"%next)
				return
			ensure(field.restore(data.volume),"Bad time lapse")
			ensure(book.load_dict(data.career),"Missing time lapse trip")
			for key in game.terrain.chunks:
				field.dirty[key] = true
			game.terrain.flush()
			if next==71:
				game.sweep.begin(game.title_cam,field,game.terrain.material,1)
			last=next
		if i>=68:
			var at:=smoothstep(68,79,i)*Game.LastSweep.SETTLE_AT+maxf(0,i-79)*.061
			game.sweep.frame(at)
			if not settled and i>=79:
				game._settle()
				settled=true
		var u:=1-(1-t)*(1-t)
		var distance:=34.1+27.1*u
		var a:=.536-1.11*u
		var pos:=Vector3(sin(a)*distance,12.8+10.2*u,cos(a)*distance)
		camera(pos,Vector3(0,4.27,2+1.6*t),43.0-2.7*t,3.8-7.9*t)
		bird.fly(i/30.0)
		bird.position=cam.to_global(Vector3(2.46-5.31*smoothstep(.57,1.12,t),.12+.27*cos(12*t),-1.73-.93*sin(10*t)))
		bird.look_at(cam.to_global(Vector3(-16,3.14,-8.4)))
		bird.rotate_object_local(Vector3.FORWARD,-.29+.48*sin(t*9.5))
		bird.visible=i>=61
		await snap("returning",i)
	ensure(settled and book.finished,"Did not uncover the resort")
	bird.free()


func cone() -> void:
	if not stage(25):
		return
	var place:Vector3=Game.Places.POSITIONS[0]
	var cone_center:=place+Vector3(.774,3.54,.112).rotated(Vector3.UP,deg_to_rad(-14))
	var key_light:=DirectionalLight3D.new()
	root.add_child(key_light)
	key_light.look_at(Vector3(-.84,-.43,-.69))
	key_light.light_color=Color("ffde9e")
	key_light.light_energy=.317
	keys=[0,5,11,16,19,23,27,30]
	for i in 31:
		var t:=i/30.0
		var point:=cone_center+Vector3(1.48-1.11*t,-1.13+.95*t,3.54-1.89*t)
		camera(point,cone_center+Vector3(0,-.271+.459*t,0),47.0-6*t,6.7-8*t)
		await snap("cone",i)
	key_light.free()
