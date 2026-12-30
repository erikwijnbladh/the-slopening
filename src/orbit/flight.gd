extends Node3D
## First person in orbit. The nozzle is in the camera's near slice, the
## world rotates on two free axes, and every cut uses a real camera ray.
signal checkpoint
signal crossing(above_beach: bool)
signal closed(to_title: bool)

const Contract := preload("res://src/orbit/contract.gd")
const Drill := preload("res://src/orbit/drill.gd")
const Globe := preload("res://src/orbit/globe.gd")
const Whirl := preload("res://src/orbit/whirl.gd")
const Board := preload("res://src/orbit/console.gd")
const Page := Board.Page
const Controls := preload("res://src/play/controls.gd")
const Player := preload("res://src/play/player.gd")
const Sound := preload("res://src/effects/soundscape.gd")
const Vacuum := preload("res://src/effects/vacuum.gd")
const Career := preload("res://src/play/career.gd")
const Preferences := preload("res://src/play/preferences.gd")
const Grid := preload("res://src/orbit/grid.gd")
const Ascent := preload("res://src/orbit/ascent.gd")
const REVEAL := 4.8
const CLIMB := 2.98
const TOOLS := [1,2,3,4,5,6,6,7,7,8,8,8,9,9,9,9]

var home: Ascent.Island
var coast: Ascent.Coast
var departure: Ascent
var book: Career
var job: Contract
var prefs: Preferences
var drill: Drill
var sound: Sound
var pilot: Player
var globe := Globe.new()
var debris := Whirl.new()
var board := Board.new()
var camera := Camera3D.new()
var hand := Node3D.new()
var vacuum := Vacuum.new()
var testing := false
var cooldown := 0.0
var sticky := false
var holding := false
var hold_off := false
var drag := false
var firing := false
var _sound_delay := 0.0
var _zoom := 0.0
var _focus_time := 0.0
var _from := Quaternion.IDENTITY
var _to := Quaternion.IDENTITY
var _capture_size := Vector2.ZERO
var _spin := Vector2.ZERO
var _motion := 1.0
var _action := 0.0
var _after_shock := false
var _swallowed := false


func build(career: Career, settings: Preferences, player: Player, audio: Sound, pad: bool, test: bool) -> void:
	testing = test
	book = career
	job = book.orbit
	pilot = player
	sound = audio
	prefs = settings
	_motion = pilot.bob
	job.active = true
	drill = Drill.new(job)
	add_child(camera)
	camera.fov = 49
	camera.near = .011
	camera.far = 12.0
	camera.make_current()
	add_child(globe)
	globe.movement = _motion
	globe.build(job)
	camera.environment = globe.stars
	camera.add_child(hand)
	hand.add_child(vacuum)
	hand.scale = Vector3(.486,.486,.787)
	_equip(false)
	debris.camera = camera
	debris.motion = _motion
	add_child(debris)
	board.job = job
	board.pad = pad
	board.toggle = prefs.values[5]!=0
	board.feel = _motion
	add_child(board)
	board.chosen.connect(_choice)
	board.moved.connect(func(): sound.play("switch",.115,1.52))
	sound.orbit(true)
	_capture_size = get_viewport().get_visible_rect().size
	_center()
	_zoom = job.zoom
	_frame_camera()
	if job.finished:
		_report()
	elif not job.entered:
		job.entered = true
		_launch()
	else:
		_play()
		board.tip_time = 3.1
	checkpoint.emit()


func _equip(animate := true) -> void:
	vacuum.equip(TOOLS[job.ranks[0]],animate and _motion>0)
	vacuum.mascot.fit(book.mascot if book.mascot>=0 else 0,book.shades)


func _capture(on: bool) -> void:
	drag = false
	sticky = false
	holding = false
	hold_off = Input.is_action_pressed("vacuum") or Input.is_action_pressed("burst")
	firing = false
	if not on:
		sound.stop_tool()
		globe.focus(Vector3.ZERO,0.,0.)
	if not testing:
		Controls.capture(on)


func _center() -> void:
	board.reticle = _capture_size*.5


func _frame_camera() -> void:
	var away := 3.22 if job.body==Contract.Body.SATURN else 3.08
	var fill := maxf(1.0,1.52*_capture_size.y/maxf(1.,_capture_size.x))
	camera.position = Vector3(0,0,lerpf(away*fill,1.73,_zoom))
	# Keep the gauge inside narrower windows. Reproject the end of the
	# hose each frame so the flight path stays attached while swapping.
	var squeeze := minf(1.,_capture_size.x/maxf(1.,1.64*_capture_size.y))
	hand.position = Vector3(.093*squeeze-.165*(1.-squeeze),-.008,0)


func _launch() -> void:
	vacuum.hide()
	_capture(false)
	board.open(Page.LAUNCH)
	var port := Globe.Landmarks.PORT
	var axis := Grid.at_degrees(port.x,port.y)
	_from = Quaternion(job.orientation*axis,Vector3.BACK)*job.orientation
	_to = job.orientation
	_zoom = job.zoom
	if _motion>0.0:
		if _motion>=.9 and home:
			departure = Ascent.new()
			departure.build(home)
			crossing.emit(true)
			globe.hide()
			departure.start(camera,coast)
			sound.play("ignition",.53,1.344)
		else:
			sound.play("ignition",.42,1.28)
		_depart()
	else:
		_play()


func _leave_shore() -> void:
	if not departure:
		return
	departure.close()
	departure = null
	crossing.emit(false)
	camera.environment = globe.stars
	camera.fov = 49
	camera.rotation = Vector3.ZERO
	camera.near = .011
	camera.far = 12.
	globe.show()


func _depart() -> void:
	if departure:
		if board.elapsed<CLIMB:
			departure.frame(camera,board.elapsed*Ascent.TIME/CLIMB)
			return
		_leave_shore()
	var t := minf(board.elapsed/REVEAL,1.)
	if _motion>=.9 and home:
		t = clampf((board.elapsed-CLIMB)/(REVEAL-CLIMB),0.,1.)
	var s := smoothstep(.06,.918,t)
	var move := _motion*smoothstep(.04,.998,t)
	var q := _from.slerp(_to,s)
	globe.ball.quaternion = _to.slerp(q,_motion)
	_frame_camera()
	var z := camera.position.z
	var loft := 1.158+pow(s,1.83)*(z-1.158)
	camera.position.z = lerpf(z,loft,_motion)
	globe.drift = Vector2(.137,-.097)*(move-_motion)
	hand.visible = true
	if t>.795 and not vacuum.visible:
		vacuum.show()
		_equip()
	if vacuum.visible:
		vacuum.tick(1./60.,pilot,false,0.)
	if t>=1.:
		_play()


func _play() -> void:
	_leave_shore()
	board.open(Page.PLAY)
	_capture(true)
	_zoom = job.zoom
	_frame_camera()
	vacuum.show()
	globe.ball.quaternion = job.orientation
	globe.drift = Vector2.ZERO
	_spin = Vector2.ZERO
	_focus_time = 0.0
	shoot(false,false)


func _report() -> void:
	_capture(false)
	vacuum.hide()
	board.open(Page.REPORT)


func pause() -> void:
	if board.page==Page.LAUNCH:
		_play()
	if board.page!=Page.PLAY:
		return
	_capture(false)
	board.open(Page.PAUSE)
	checkpoint.emit()


func shop() -> void:
	_capture(false)
	var gain := job.sell()
	board.sale = "Sold   +"+Contract.money(gain) if gain else "No cargo"
	sound.sale(gain)
	board.open(Page.SHOP)
	checkpoint.emit()


func _choice(key: String) -> void:
	if key.is_valid_int() and board.page==Page.SHOP:
		var id := int(key)
		if job.buy(id):
			board.sale = "Fitted   ·   "+str(Contract.PARTS[id])
			sound.upgrade()
			if id==Contract.Part.NOZZLE:
				_equip()
			if id==Contract.Part.SURGE:
				job.charge = 1.0
			checkpoint.emit()
		else:
			var price := job.price(id)
			board.sale = "Fully fitted" if price<0 else "Need "+Contract.money(price-job.cash)
			sound.play("pop",.29,.62)
		board.queue_redraw()
		return
	match key:
		"play","resume":
			sound.play("zip",.42,1.19)
			_play()
		"tips":
			board.open(Page.TIPS)
		"shop":
			shop()
		"beach","title":
			_capture(false)
			closed.emit(key=="title")
		"again":
			board.open(Page.AGAIN)
		"cancel":
			_report()
		"reset":
			job = Contract.new()
			book.orbit = job
			job.entered = true
			job.active = true
			board.job = job
			drill = Drill.new(job)
			globe.job = job
			globe.load_job()
			debris.reset()
			_center()
			_equip(false)
			_launch()
			checkpoint.emit()
		"next":
			_new_target()


func _new_target() -> void:
	globe.load_job()
	_center()
	_equip()
	_play()
	board.alert("Hose extended to %s km"%Contract.commas(job.diameter()),3.5)
	sound.play("spark",.42,1.11)


func _bounded(p: Vector2) -> Vector2:
	return p.clamp(Vector2.ONE*12,_capture_size-Vector2.ONE*12)


func _rotate(delta: Vector2) -> void:
	if delta==Vector2.ZERO:
		return
	_focus_time = 0.
	var yaw := Quaternion(Vector3.UP,delta.x)
	var tilt := Quaternion(Vector3.RIGHT,delta.y)
	job.orientation = (tilt*yaw*job.orientation).normalized()
	globe.drift = (globe.drift+delta*Vector2(.044,-.044)).limit_length(.28)


func locate() -> void:
	if job.final_pull():
		_center()
		return
	var face := (job.orientation.inverse()*Vector3.BACK).normalized()
	var index := drill.next_target(face)
	if index<0:
		return
	var axis := job.orientation*drill.grid.axes[index]
	_from = job.orientation
	_to = (Quaternion(axis.normalized(),Vector3.BACK)*job.orientation).normalized()
	_focus_time = .445*_motion
	if _focus_time<=0:
		job.orientation = _to
	_center()
	_spin = Vector2.ZERO
	sound.play("switch",.23,1.14)


func handle(e: InputEvent, pad: bool) -> void:
	if board.pad!=pad:
		board.pad = pad
		board.queue_redraw()
	if board.page==Page.LAUNCH:
		if e.is_action_pressed("ui_accept") or e.is_action_pressed("vacuum"):
			_play()
		elif e.is_action_pressed("pause"):
			pause()
		return
	if board.page==Page.SWALLOW:
		if e.is_action_pressed("ui_accept") or e.is_action_pressed("pause"):
			_complete()
		return
	if board.page!=Page.PLAY:
		board.handle(e)
		return
	if e.is_action_pressed("pause"):
		pause()
	elif e.is_action_pressed("use"):
		shop()
	elif e.is_action_pressed("journal"):
		_capture(false)
		board.open(Page.TIPS)
	elif e.is_action_pressed("jump"):
		job.zoom = 1.0 if job.zoom<.55 else 0.
		_center()
	elif e.is_action_pressed("return"):
		locate()
	elif e is InputEventMouseMotion:
		var delta: Vector2 = e.relative*pilot.sensitivity
		delta.y *= -1. if pilot.invert_y else 1.
		if drag:
			_rotate(delta*.003*(1.-.6*_zoom))
		else:
			board.reticle = _bounded(board.reticle+delta)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_MIDDLE:
		drag = e.pressed
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		job.zoom = clampf(job.zoom+(.22 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -.22),0.,1.)
	if e.is_action_pressed("vacuum") and not hold_off and not holding and board.toggle:
		holding = true
		sticky = not sticky
	if e.is_action_released("vacuum"):
		holding = false


func _drive(dt: float) -> void:
	var move := Input.get_vector("left","right","forward","back")
	var speed := 1.58 if not Input.is_action_pressed("sprint") else 2.55
	var factor := .415 if firing else 1.
	_spin = _spin.lerp(move*speed*factor,1.-exp(-19.*dt))
	if move.is_zero_approx() and _spin.length_squared()<.0001:
		_spin = Vector2.ZERO
	if _focus_time>0.:
		_focus_time = maxf(0.,_focus_time-dt)
		var u := 1.-_focus_time/(.445*_motion)
		job.orientation = _from.slerp(_to,smoothstep(0.,1.,u)).normalized()
	elif not drag:
		_rotate(-_spin*dt*(1.-.69*_zoom))
	if board.pad and not Input.get_connected_joypads().is_empty():
		var id := Input.get_connected_joypads()[0]
		var right := Vector2(Input.get_joy_axis(id,JOY_AXIS_RIGHT_X),Input.get_joy_axis(id,JOY_AXIS_RIGHT_Y))
		if right.length()>.16:
			var scale_input := pow(minf(1.,(right.length()-.16)/.84),1.6)
			if pilot.invert_y:
				right.y *= -1.
			board.reticle = _bounded(board.reticle+right.normalized()*scale_input*dt*764.*pilot.sensitivity)
	_zoom = lerpf(_zoom,job.zoom,1.-exp(-11.*dt)) if _motion>0 else job.zoom
	_frame_camera()


func _physics_process(dt: float) -> void:
	if not job:
		return
	var current := get_viewport().get_visible_rect().size
	if current!=_capture_size:
		_capture_size = current
		_center()
		_frame_camera()
	board.tick(dt)
	if board.page==Page.SWALLOW:
		_finish_frame(dt)
		return
	if board.page==Page.LAUNCH:
		globe.tick(dt)
		_depart()
		return
	if board.page!=Page.PLAY:
		return
	job.elapsed += dt
	job.stage_time += dt
	_drive(dt)
	globe.tick(dt)
	cooldown = maxf(0.,cooldown-dt)
	_sound_delay = maxf(0.,_sound_delay-dt)
	job.charge = minf(1.,job.charge+dt/job.recharge())
	if not Input.is_action_pressed("vacuum") and not Input.is_action_pressed("burst"):
		hold_off = false
		holding = false
	var press := (sticky if board.toggle else Input.is_action_pressed("vacuum")) and not hold_off
	var burst := Input.is_action_just_pressed("burst") and not hold_off and job.pulse()>0. and job.charge>=1.
	if job.final_pull() and (press or burst):
		_start_finish()
		return
	if job.fullness()>=1.0:
		press = false
		burst = false
		sticky = false
	firing = (press or burst) and not drag
	shoot(firing,burst)
	sound.drive(firing,TOOLS[job.ranks[0]],mini(6,job.ranks[2]),job.fullness(),Vector3.ZERO,false)
	vacuum.tick(dt,pilot,firing,job.fullness())
	debris.tick(dt,vacuum.mouth())


func shoot(pressed: bool, big: bool) -> int:
	var point := board.reticle
	var ray := camera.project_ray_normal(point)
	var inverse := job.orientation.inverse()
	var origin := camera.global_position-globe.global_position
	var eye := inverse*origin
	var dir := (inverse*ray).normalized()
	board.aimed = drill.aim(eye,dir)
	var picked := globe.towns.pick(eye,dir,drill.pick_limit(eye,dir))
	if picked>=0:
		drill.tag(picked)
		board.aimed = true
	board.active = pressed
	board.on_belt = drill.ring>=0
	var actual := job.orientation*drill.point
	var dist := maxf(.36,origin.distance_to(actual))
	var lens := _capture_size.y/(2.*tan(deg_to_rad(camera.fov*.5)))
	board.aperture = clampf(lens*job.radius()/dist,11.,169.) if board.aimed else 12.
	board.target = ""
	var force := 0.
	if board.aimed:
		if drill.ring>=0:
			board.target = "Saturn's rings"
		elif drill.target>=0:
			var idx := drill.target
			var label: String = Contract.LAYERS[job.body][drill.material(idx)]
			if not job.depth[idx]:
				label = globe.towns.places.get(idx,label)
			board.target = label
		force = .92 if pressed else .29
	globe.focus(drill.point.normalized(),force,job.radius())
	if not board.aimed or not pressed or (not big and cooldown>0):
		return 0
	var gain := drill.pull(big)
	if gain<=0:
		return 0
	var place := debris.gather(globe,drill,big)
	var count := drill.rake.size()+drill.belts.size()
	board.collect(count,gain,place,point,big)
	cooldown = job.interval()
	vacuum.kick = 1.0 if big else .64
	globe.refresh()
	if big:
		job.charge = 0.
	if job.body==Contract.Body.SUN:
		for id in drill.rake:
			if job.depth[id]==1 and Drill.is_flare(id):
				job.charge = minf(1.,job.charge+.19)
	sound.cut(big,0.)
	if place:
		sound.play("coin",.39,1.24)
	if _sound_delay<=0 or big:
		_sound_delay = .47
		if drill.ring>=0:
			sound.play("ice",.46,1.16)
		elif job.body==Contract.Body.EARTH and drill.target>=0 and job.depth[drill.target]==1 and not drill.grid.land[drill.target]:
			sound.play("gloop" if job.pulls%2 else "plip",.33,1.19)
		elif drill.target>=0 and job.depth[drill.target]==2:
			sound.play("magma",.28,1.45)
		elif big:
			sound.play("impact",.38,1.33)
	if job.final_pull():
		hold_off = true
		sticky = false
		sound.play("bonus",.55,1.23)
	elif job.fullness()>=1.0:
		sound.play("clack",.41,.84)
		sound.play("bell",.32,1.17,.071)
	return gain


func _start_finish() -> void:
	if not job.final_pull():
		return
	_capture(false)
	checkpoint.emit()
	sound.play("surge",.81,.61)
	sound.play("impact",.51,.91,.036)
	globe.towns.hide()
	_after_shock = false
	_action = 0.
	_swallowed = false
	board.open(Page.SWALLOW)
	if _motion==0:
		_complete()


func _finish_frame(dt: float) -> void:
	_action += dt
	var t := _action
	var shrink := smoothstep(.0,1.46,t)
	globe.dissolve = shrink
	globe.tick(dt)
	camera.position.z = lerpf(camera.position.z,2.94,1.-exp(-dt*5.2))
	if t<1.27:
		debris.collapse(globe,10)
	if t>1.36 and not _after_shock:
		_after_shock = true
		sound.play(["ball","plug","duck"][job.body],.78,.93)
	if t>=2.62 and not _swallowed:
		_swallowed = true
		sound.play("plug",.55,.91)
		sound.play("shutdown",.56,1.37,.17)
	var intake := smoothstep(2.64,3.257,t)
	var pop := 1.+.65*smoothstep(.83,1.61,t)+.089*sin(6.7*t)
	var scale_by := maxf(.001,(1.-intake)*pop)
	globe.token.scale = Vector3.ONE*scale_by
	globe.token.position = vacuum.mouth()*intake+Vector3.UP*(.121*sin(PI*intake))
	vacuum.tick(dt,pilot,t<1.522 or t>2.42,1.-intake)
	debris.tick(dt,vacuum.mouth())
	if t>3.64:
		_complete()


func _complete() -> void:
	debris.reset()
	if not job.settle():
		_play()
		return
	globe.towns.show()
	globe.hide()
	_report()
	checkpoint.emit()
