extends Node3D
## A short, repeatable demolition challenge. The campaign keeps its own empty
## field, player and save. Only a personal best crosses back to that beach.
signal closed
signal best_changed

const Career := preload("res://src/play/career.gd")
const Controls := preload("res://src/play/controls.gd")
const Coast := preload("res://src/world/coast.gd")
const Terrain := preload("res://src/world/terrain.gd")
const Player := preload("res://src/play/player.gd")
const Preferences := preload("res://src/play/preferences.gd")
const Vacuum := preload("res://src/effects/vacuum.gd")
const Sound := preload("res://src/effects/soundscape.gd")
const Suction := preload("res://src/effects/suction.gd")
const Board := preload("res://src/ui/park_board.gd")
const CASTS := [preload("res://assets/sculptures/castle.res"),
		preload("res://assets/sculptures/sundae.res"),preload("res://assets/sculptures/duck.res")]
const SPAWN := [Vector3(-6.48,.06,18.05),Vector3(-1.22,.06,15.28),Vector3(-2.39,.06,24.09)]

var terrain := Terrain.new()
var player := Player.new()
var vacuum := Vacuum.new()
var stream := Suction.new()
var board := Board.new()
var camera := Camera3D.new()
var sound: Sound
var controls := Controls.new()
var gear := Career.new()
var testing := false
var piece := -1
var preview_delay := 0.0
var cooldown := 0.0
var sticky := false
var hold_off := false
var toggling := false
var celebration := 0.0


func build(book: Career, count: int, prefs: Preferences, audio: Sound, pad: bool, test: bool) -> void:
	testing = test
	sound = audio
	var coast := Coast.new()
	coast.outer_only = true
	add_child(coast)
	add_child(terrain)
	add_child(player)
	for i in gear.levels.size():
		gear.levels[i] = Career.COSTS[i].size()
	player.boots = gear.levels[Career.Part.BOOTS]
	player.hand.add_child(vacuum)
	vacuum.equip(gear.levels[0],false)
	vacuum.mascot.fit(book.mascot)
	prefs.apply_player(player)
	player.stepped.connect(func(): sound.step(false))
	player.landed.connect(func(_speed: float): sound.step(false,true))
	add_child(stream)
	add_child(camera)
	camera.far = 440
	camera.fov = 43
	camera.h_offset = -11.2
	board.toggle = prefs.values[5]!=0
	board.book = book
	board.souvenirs = count
	board.is_pad = pad
	add_child(board)
	board.chosen.connect(_action)
	board.preview.connect(_preview)
	gallery()


func _preview(_index: int) -> void:
	# Defer pouring the next sculpture while the cursor is travelling
	# across several buttons in one motion.
	preview_delay = .09
	sound.play("switch",.19,1.3)


func _pour() -> void:
	preview_delay = 0.0
	if piece==board.slot and terrain.field.mass==terrain.field.full:
		return
	if piece>=0:
		terrain.finish()
	piece = board.slot
	terrain.field = CASTS[piece].pour()
	terrain.prepare(piece+1)
	stream.sculpture = piece+1
	var angle := deg_to_rad([24,-6,32][piece])
	var distance: float = [46,52,47][piece]
	camera.position = Vector3(sin(angle)*distance,17,cos(angle)*distance)
	camera.look_at(Vector3(0,8.0,0))


func _capture(on: bool) -> void:
	sticky = false
	toggling = false
	hold_off = Input.is_action_pressed("vacuum")
	if not on:
		sound.stop_tool()
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func gallery() -> void:
	_capture(false)
	camera.h_offset = -11.2
	camera.make_current()
	vacuum.hide()
	player.light.hide()
	stream.hide()
	board.open(Board.Page.GALLERY)
	_pour()


func start() -> void:
	if board.souvenirs<Board.NEED[board.slot]:
		return
	_pour()
	terrain.flush()
	stream.reset()
	stream.show()
	vacuum.show()
	vacuum.kick = 0.0
	vacuum.swap = 0.0
	player.camera.make_current()
	player.light.hide()
	_recenter()
	cooldown = 0.0
	celebration = 0.0
	board.reset()
	board.open(Board.Page.PLAY)
	_capture(true)
	sound.play("whistle",.39,1.17)


func _recenter() -> void:
	player.warp(SPAWN[piece],[-2.0,-3.0,-4.0][piece],[8.0,20.0,12.0][piece])


func pause() -> void:
	if board.page!=Board.Page.PLAY:
		return
	if board.won:
		_results()
		return
	_capture(false)
	board.open(Board.Page.PAUSED)


func _action(key: String) -> void:
	match key:
		"start","again":
			start()
		"resume":
			board.open(Board.Page.PLAY)
			_capture(true)
		"gallery":
			gallery()
		"locked":
			sound.play("pop",.32,.68)
		"back":
			_capture(false)
			closed.emit()


func handle(e: InputEvent, is_pad: bool) -> void:
	if board.is_pad!=is_pad:
		board.is_pad = is_pad
		board.queue_redraw()
	if board.page!=Board.Page.PLAY:
		if e is InputEventJoypadMotion and not controls.ui_axis(e):
			return
		board.handle(e)
		return
	if e.is_action_pressed("pause"):
		pause()
		return
	if board.won:
		return
	if e is InputEventMouseMotion and (testing or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED):
		player.look(e.screen_relative*player.sensitivity*.0021)
		vacuum.sway = (vacuum.sway+e.screen_relative*.00071).limit_length(.06)
	if e.is_action_pressed("vacuum") and board.toggle and not toggling and not hold_off:
		sticky = not sticky
		toggling = true
	if e.is_action_released("vacuum"):
		toggling = false
	if e.is_action_pressed("return"):
		_recenter()
		sound.play("whistle",.38)


func _physics_process(dt: float) -> void:
	if board.page==Board.Page.GALLERY and preview_delay>0.0:
		preview_delay -= dt
		if preview_delay<=0:
			_pour()
	if board.page!=Board.Page.PLAY:
		return
	board.fall_time = maxf(0,board.fall_time-dt)
	board.warning_time = maxf(0,board.warning_time-dt)
	board.flash = maxf(0,board.flash-6.0*dt)
	cooldown = maxf(0,cooldown-dt)
	if board.won:
		celebration -= dt
		vacuum.tick(dt,player,false,1)
		stream.tick(dt,vacuum.mouth())
		board.queue_redraw()
		if celebration<=0.0:
			_results()
		return
	player.move_player(dt)
	if not Input.is_action_pressed("vacuum"):
		hold_off = false
		toggling = false
	var press := (sticky if board.toggle else Input.is_action_pressed("vacuum")) and not hold_off
	var surge := Input.is_action_just_pressed("burst")
	if surge and board.surges<=0:
		board.warning_time = 1.15
		sound.play("pop",.24,.67)
		surge = false
	var firing := press or surge
	cut(press,surge)
	board.blocked = board.blocked+dt if firing and not board.aiming else 0.0
	if not board.won:
		sound.drive(firing,gear.levels[0],gear.levels[2],board.cleared,player.position,player.flying)
	vacuum.tick(dt,player,firing,board.cleared)
	stream.tick(dt,vacuum.mouth())
	board.queue_redraw()


func cut(press: bool, surge: bool) -> int:
	if board.won or board.page!=Board.Page.PLAY:
		return 0
	var hit := player.aim(gear.reach()+16.0)
	board.out_of_reach = not hit.is_empty() and player.camera.global_position.distance_to(hit.position)>gear.reach()
	board.aiming = not hit.is_empty() and hit.collider.collision_layer==Terrain.SAND_LAYER and not board.out_of_reach
	if not board.aiming or (surge and board.surges==0) or (not surge and (not press or cooldown>0)):
		return 0
	var size := gear.pulse_radius() if surge else gear.radius()
	var center: Vector3 = hit.position-player.camera.global_basis.z*size*(.32 if surge else .13)
	var field := terrain.field
	var amount := field.scoop(center,size)
	if not amount:
		return 0
	if surge:
		board.surges -= 1
	var drop := field.fallen_units*Terrain.Sand.PER_UNIT
	if drop>.16:
		stream.cave_in(field,terrain)
	if drop>1.0:
		board.fall = drop
		board.fall_time = 1.9
	board.largest = maxf(board.largest,drop)
	stream.burst(hit.position,hit.normal,size,0,surge)
	sound.cut(surge,drop)
	vacuum.kick = 1.4 if surge else .56
	board.flash = 1.0
	board.scoops += 1
	board.cleared = field.cleared()
	cooldown = gear.interval()
	if board.cleared>=Career.FINAL_AT:
		_win()
	return amount


func _win() -> void:
	board.won = true
	celebration = 1.95
	if stream.debris.pieces.size()>18 and player.bob>=1.0:
		# Let the player see the whole prize fall after the winning cut.
		camera.h_offset = 0
		camera.make_current()
		vacuum.hide()
		player.light.hide()
	sound.stop_tool()
	sound.play("bell",.63,1.12,.09)
	sound.play("bonus",.53,1.08,.42)
	if piece==2:
		sound.play("duck",.49,.62,.75)
	var best := board.book.records[piece]
	board.record = best==0 or board.scoops<best
	if board.record:
		board.book.records[piece] = board.scoops
		best_changed.emit()


func _results() -> void:
	_capture(false)
	board.open(Board.Page.RESULT)
