## Camera rehearsal for the sculpture shots. Run with --headless to check
## that the last hit will actually knock out the final support.
extends SceneTree

const Game := preload("res://src/main.gd")
const Park := preload("res://src/play/park.gd")
const Sand := preload("res://src/world/sand.gd")
const Island := preload("res://src/world/island.gd")
var args := OS.get_cmdline_user_args()
var park := Park.new()
var field: Sand
var board := park.board
var lens := Camera3D.new()
var island := Island.new()
var player := park.player
var slot := 2
var name := "duck"
var failed := false
var folder: String
var proof := args.has("proof")
var keyframes: Array
var count := 0


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	if args.is_empty():
		push_error("Provide an output directory or use -- audit")
		quit(1)
		return
	if args.has("sundae"):
		slot = 1
		name = "sundae"
	var prefs := Game.Preferences.new()
	Game.Controls.setup(prefs.keys)
	var book := Game.Career.new()
	var sound := Game.Sound.new()
	sound.silent = true
	root.add_child(sound)
	root.add_child(island)
	island.build()
	root.add_child(park)
	book.mascot = 0
	prefs.values[8] = 2
	park.build(book,12,prefs,sound,false,true)
	park.set_physics_process(false)
	park.stream.rng.seed = 6049
	if slot:
		park.board.select(slot)
	park.start()
	field = park.terrain.field
	board.hide()
	lens.far = 400
	root.add_child(lens)
	lens.make_current()
	park.vacuum.hide()
	park.terrain.flush()
	await physics_frame
	print(name,"  ",roundi(field.full*Sand.PER_UNIT)," m³")
	if not args.has("audit"):
		folder = args[0]
		if DirAccess.make_dir_recursive_absolute(folder)!=OK:
			push_error("Cannot create "+folder)
			quit(1)
			return
		root.msaa_3d = Viewport.MSAA_4X
		root.mesh_lod_threshold = .75
		# Soft fill keeps the eyes legible against the sun on the reverse.
		island.sun.look_at(Vector3(-.6,-.61,.14))
		island.sun.light_color = Color("ffdfa6")
		island.sun.light_energy = .313
		island.environment.ambient_light_color = Color("b9e8ff")
		island.environment.ambient_light_energy = .49
		island.environment.fog_density = .0018
		var sky: ShaderMaterial = island.environment.sky.sky_material
		sky.set_shader_parameter("sun", Vector3(-.72,.45,-.77))
		var edge := DirectionalLight3D.new()
		root.add_child(edge)
		edge.look_at(Vector3(-.03,-.21,-.85))
		edge.light_color=Color("ffd4aa")
		edge.light_energy=.127
		if slot==2:
			await reveal()
			if args.has("reveal"):
				quit()
				return
	set_up()
	print("Standing ",field.mass*Sand.PER_UNIT,"  left ",supports(),"  cuts ",board.scoops)
	if args.has("audit"):
		if fire(true)==0:
			failed = true
		quit(1 if failed else 0)
		return
	await finish()
	print("Printed ",name," ",count," frames")
	quit(1 if failed else 0)


func snap(key:String, frame:int) -> void:
	if proof and not frame in keyframes:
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
	if proof or frame%12==0:
		print(at," ",pic.get_size())


func track(at:Vector3, target:Vector3, fov:float, bank:float=0) -> void:
	lens.position=at
	lens.look_at(target)
	lens.rotate_object_local(Vector3.FORWARD,deg_to_rad(bank))
	lens.fov=fov


func reveal() -> void:
	keyframes=[0,12,24,36,49,61]
	for i in 62:
		var t:=i/61.0
		var eased:=1.0-pow(1-t,2.4)
		var a:=deg_to_rad(30+5*t)
		var d:=lerpf(23.8,34.4,eased)
		var h:=lerpf(7.2,5.25,t)
		var target:=Vector3(0,lerpf(14.94,11.12,eased),6)
		track(Vector3(sin(a)*d,h,cos(a)*d),target,lerpf(34.0,45.0,eased),-4.8+3.1*t)
		await snap("giant",i)


func finish() -> void:
	var is_duck:=slot==2
	if is_duck:
		park.vacuum.show()
		player.camera.make_current()
		keyframes=[0,12,24,31]
		for i in 32:
			var t:=smoothstep(3,30,i)
			player.warp(Vector3(0,.01,21.5-t*2.8),0,lerpf(25.0,-10.65,t))
			park.vacuum.tick(1.0/30,player,false,board.cleared)
			await snap("aim",i)
	if is_duck:
		station(0)
	if fire(true)==0:
		failed = true
		return
	keyframes=[0,4,8,11,15,20,25,30,34,41,49,57,62,69,76,83]
	for i in 84:
		var t := i/83.0
		var u := clampf((i-12)/67.0,0,1.0)
		var elapsed := .33*t+1.23*pow(t,1.05)
		var after := .33*(t+1.0/83.0)+1.23*pow(t+1.0/83.0,1.05)
		park._physics_process(after-elapsed)
		if is_duck and i<12:
			player.camera.make_current()
			park.vacuum.show()
			player.warp(Vector3(0,.01,18.7),0,-10.65+42*smoothstep(0,16,i))
		else:
			lens.make_current()
			park.vacuum.hide()
			var a := deg_to_rad((42.3-33.8*u) if is_duck else (-15+31*t))
			var d := (38.84-8.1*u) if is_duck else (41.65-4.9*t)
			var h := (10.52+9.4*u) if is_duck else (16.9-10.0*t)
			var target := Vector3(0,11.02-9.21*smoothstep(.26,.86,t),1.81+14.91*smoothstep(.3,.87,t)) if is_duck else Vector3(0,8-5.3*smoothstep(.31,.91,t),3.0*t)
			var shake := sin(t*PI)*.21
			var jiggle := Vector3(.73*sin(23*t),cos(t*82),.3*cos(51*t))*shake
			track(Vector3(sin(a)*d,h,cos(a)*d)+jiggle,target,45.2-9*smoothstep(.42,.85,t) if is_duck else 41.3+1.4*t,lerpf(-2.5,2.0,t))
		await snap(name+"-fall",i)


func supports() -> int:
	var n := 0
	for c in field.columns:
		if c & 1:
			n+=1
	return n


func fire(final := false, surge := true) -> int:
	var ray := player.aim(park.gear.reach())
	var amount := park.cut(not surge,surge)
	if not amount:
		return 0
	park.terrain.flush()
	# Jump cut over the recovery between setups. Only the last hit
	# needs to play through with debris and particles.
	if not final:
		park.cooldown = 0
		park.stream.reset()
		park.vacuum.kick = 0
	var drop := field.fallen_units*Sand.PER_UNIT
	if final or drop>10:
		print("Shot ",board.scoops," impact ",ray.get("position",Vector3.ZERO),
			" collapse %.1f m³  total %.1f%%  shards %d"%[drop,field.cleared()*100,park.stream.debris.pieces.size()])
	if (not final and board.won) or (final and (not board.won or drop<1200)):
		push_error("Unexpected cut on "+name)
		failed = true
	return amount


func station(yaw: float) -> void:
	var a := deg_to_rad(yaw)
	player.warp(Vector3(sin(a)*18.7,.01,cos(a)*18.7),yaw,-10.65)


func set_up() -> void:
	if slot==1:
		for x in [-10,10]:
			player.warp(Vector3(x,.025,7.88),0,0)
			fire()
		player.warp(Vector3(0,.025,7.88),0,0)
		return
	for angle in range(12,349,5):
		station(angle)
		for j in 4:
			if not fire(false,false):
				break
		if angle%60==12:
			print(angle, "°   ",supports()," ground contacts left")
	# Finish any narrow bridges left between adjacent swaths of the ring.
	# Shoot inwards from the ground, leaving just the front for one surge.
	for k in field.columns.size():
		if not field.columns[k]&1:
			continue
		var point := Sand.ORIGIN + Vector3(k%Sand.ROW-1,0,k/Sand.ROW-1)*Sand.STEP
		var yaw := rad_to_deg(atan2(point.x,point.z))
		if absf(yaw)<13.0:
			continue
		for h in [.22,.07,.45]:
			if not field.columns[k]&1:
				break
			var distance := 18.7-point.length()
			player.warp(point.normalized()*18.7+Vector3.UP*.02,yaw,rad_to_deg(atan2(h-1.67,distance)))
			fire(false,false)
	station(0)
