extends Node

const Terrain := preload("res://src/world/terrain.gd")
const Finds := preload("res://src/world/finds.gd")
const Resort := preload("res://src/world/resort.gd")
const Places := preload("res://src/world/locations.gd")
const Island := preload("res://src/world/island.gd")
const Coast := preload("res://src/world/coast.gd")
const BeachBall := preload("res://src/world/beach_ball.gd")
const TradingPost := preload("res://src/world/trading_post.gd")
const Player := preload("res://src/play/player.gd")
const Controls := preload("res://src/play/controls.gd")
const Career := preload("res://src/play/career.gd")
const Storage := preload("res://src/play/storage.gd")
const Vacuum := preload("res://src/effects/vacuum.gd")
const Sound := preload("res://src/effects/soundscape.gd")
const Suction := preload("res://src/effects/suction.gd")
const Hud := preload("res://src/ui/hud.gd")
const Preferences := preload("res://src/play/preferences.gd")
const LastSweep := preload("res://src/effects/last_sweep.gd")
const Receipt := preload("res://src/ui/receipt.gd")
const Journal := preload("res://src/ui/journal.gd")
const Menu := preload("res://src/ui/menu.gd")
const Shop := preload("res://src/ui/shop.gd")
const Park := preload("res://src/play/park.gd")
const Flight := preload("res://src/orbit/flight.gd")

enum Mode { BEACH, SHOP, MENU, JOURNAL, FINALE, PARK, ORBIT }

var controls := Controls.new()
var island := Island.new()
var grounds := Node3D.new()
var park: Park
var flight: Flight
var terrain := Terrain.new()
var finds := Finds.new()
var resort := Resort.new()
var coast := Coast.new()
var balls: Array[BeachBall] = []
var held_ball: BeachBall
var post := TradingPost.new()
var vacuum := Vacuum.new()
var sound := Sound.new()
var stream := Suction.new()
var player := Player.new()
var hud := Hud.new()
var menu := Menu.new()
var journal := Journal.new()
var sweep := LastSweep.new()
var receipt := Receipt.new()
var finale_time := 0.0
var prefs := Preferences.new()
var title_cam := Camera3D.new()
var panorama := 0.0
var sticky := false
var toggling := false
var started := false
var shop := Shop.new()
var book := Career.new()
var storage := Storage.new()
var testing := false
var mode := Mode.BEACH
var cooldown := 0.0
var pickup_cooldown := 0.0
var charge := 1.0
var can_cut := false
var firing := false
var returning := 0.0
var ticket := {}
var travel_locked := false
var auto_save := 0.0
var save_blocked := false
var last_sale := 0
var _hold_off := false


func _ready() -> void:
	if not testing:
		prefs.read()
		storage.path = Storage.file_for(prefs.slot)
	Controls.setup(prefs.keys)
	add_child(island)
	island.build()
	add_child(terrain)
	var data := {} if testing else storage.read()
	if not data.is_empty():
		if not terrain.build(data.volume) or data.full != terrain.field.full or data.mass != terrain.field.mass:
			save_blocked = true
			data = {}
			terrain.field.generate()
			terrain.flush()
		else:
			book.load_dict(data.career)
	else:
		save_blocked = not testing and storage.exists()
		terrain.build()
	add_child(grounds)
	grounds.add_child(post)
	grounds.add_child(coast)
	grounds.add_child(resort)
	resort.build(book,terrain.field)
	resort.uncovered.connect(_on_open)
	resort.digging.connect(hud.local_progress)
	add_child(sound)
	for i in BeachBall.STARTS.size():
		var ball := BeachBall.new()
		grounds.add_child(ball)
		ball.build(i)
		ball.bounced.connect(_on_bounce.bind(ball))
		ball.dunked.connect(_on_dunk)
		balls.append(ball)
	grounds.add_child(player)
	player.stepped.connect(_step)
	player.landed.connect(func(_speed: float): _step(true))
	player.hand.add_child(vacuum)
	vacuum.equip(book.levels[0],false)
	vacuum.mascot.fit(book.mascot,book.shades)
	if data:
		player.restore_pose(data)
		ticket = data.get("ticket",{})
	add_child(stream)
	add_child(finds)
	finds.build(book,terrain.field,coast.short_wind)
	finds.update_nearby(player.position,true)
	finds.picked_up.connect(_on_find)
	hud.book = book
	shop.book = book
	add_child(hud)
	add_child(shop)
	shop.visible = false
	shop.leave.connect(resume)
	shop.purchase.connect(purchase)
	shop.track.connect(_track_purchase)
	shop.moved.connect(func(): sound.play("switch",.115,1.52))
	shop.requested_sweep.connect(confirm_finish)
	shop.requested_trip.connect(back_to_dig)
	shop.requested_orbit.connect(launch)
	add_child(sweep)
	receipt.book = book
	receipt.field = terrain.field
	receipt.finds = finds
	add_child(receipt)
	receipt.hide()
	receipt.chosen.connect(_final_action)
	add_child(title_cam)
	title_cam.fov = 62
	title_cam.far = 450
	menu.prefs = prefs
	menu.book = book
	add_child(menu)
	menu.hide()
	menu.chosen.connect(_menu_action)
	menu.adjusted.connect(_adjust_setting)
	menu.moved.connect(func(): sound.play("switch",.115,1.52))
	journal.book = book
	journal.resort = resort
	journal.finds = finds
	journal.player = player
	add_child(journal)
	journal.hide()
	journal.closed.connect(resume)
	journal.fit_mascot.connect(_fit_mascot)
	journal.moved.connect(func(): sound.play("switch",.115,1.52))
	prefs.apply(self,true,not testing)
	var direct := get_tree().root.has_meta("launch_beach")
	if direct:
		get_tree().root.remove_meta("launch_beach")
	if not testing and (not direct or save_blocked):
		title()
	else:
		started = true
		if book.orbit.active:
			launch()
		elif not testing:
			Controls.capture(true)
	if save_blocked:
		hud.alert("Could not read the save. Autosave disabled.",9)
	elif data.get("fallback", false):
		hud.alert("Restored your backup save",5)


func save_game() -> bool:
	if save_blocked or testing or not started:
		return false
	auto_save = 0.0
	var ok := storage.write(book,terrain.field,player.position,player.rotation_degrees.y,player.camera.rotation_degrees.x,player.crouched,ticket)
	if ok:
		menu.notice = ""
	else:
		menu.notice = "Could not write save"
		hud.alert("Could not save your game",6)
	return ok


func _notification(what: int) -> void:
	if not is_node_ready() or testing:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if mode==Mode.BEACH:
			pause_game()
		elif mode==Mode.PARK:
			park.pause()
		elif mode==Mode.ORBIT:
			flight.pause()


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Controls.changing_mode():
		return
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value)>0.36):
		hud.is_pad = true
	elif e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length_squared()>0.0) or e is InputEventKey:
		hud.is_pad = false
	if e is InputEventJoypadMotion:
		# Track tilts even during play. A release there should rearm menu
		# navigation, while a held stick should never choose a new row.
		var step := controls.ui_axis(e)
		var playing := mode==Mode.BEACH or (mode==Mode.PARK and park.board.page==Park.Board.Page.PLAY) or (
				mode==Mode.ORBIT and flight.board.page==Flight.Page.PLAY)
		if not playing and not step:
			return
	shop.is_pad = hud.is_pad
	menu.is_pad = hud.is_pad
	journal.is_pad = hud.is_pad
	receipt.is_pad = hud.is_pad
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11 and menu.listening.is_empty():
		_adjust_setting(9,1)
		return
	if mode==Mode.ORBIT:
		flight.handle(e,hud.is_pad)
		return
	if mode == Mode.PARK:
		park.handle(e,hud.is_pad)
		return
	if mode == Mode.FINALE:
		receipt.handle(e)
		return
	if mode == Mode.JOURNAL:
		journal.handle(e)
		return
	if mode == Mode.MENU:
		menu.handle(e)
		return
	if mode == Mode.SHOP:
		shop.handle(e)
		return
	if e.is_action_pressed("pause"):
		if mode == Mode.BEACH:
			pause_game()
		return
	if mode != Mode.BEACH:
		return
	if e.is_action_pressed("journal"):
		guide()
		return
	if e is InputEventMouseMotion and (testing or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		player.look(e.screen_relative * player.sensitivity * 0.0021)
		vacuum.sway = (vacuum.sway + e.screen_relative * 0.00071).limit_length(0.06)
	if e.is_action_pressed("vacuum") and prefs.values[5] and not _hold_off and not toggling:
		sticky = not sticky
		toggling = true
	if e.is_action_released("vacuum"):
		toggling = false
	if e.is_action_pressed("use") and post.nearby(player.position):
		enter_shop()


func _physics_process(dt: float) -> void:
	if mode==Mode.ORBIT:
		auto_save += dt
		if auto_save>=22.0 and not testing:
			_orbit_save()
		return
	if mode != Mode.BEACH:
		return
	if not book.finished:
		book.elapsed += dt
	auto_save += dt
	if auto_save>=22.0 and not testing:
		save_game()
	player.boots = 4 if book.finished else book.levels[Career.Part.BOOTS]
	player.move_player(dt)
	if not Input.is_action_pressed("return"):
		travel_locked = false
	if not ticket.is_empty() and player.position.distance_squared_to(post.position)>64.0:
		ticket.clear()
	if not travel_locked and Input.is_action_pressed("return") and not post.nearby(player.position):
		returning += dt / 0.76
		if returning >= 1:
			go_home(true)
	else:
		returning = 0.0
	if not Input.is_action_pressed("vacuum"):
		_hold_off = false
		toggling = false
	if book.fullness()>=1.0 or returning>0.0:
		sticky = false
	var press := (sticky if prefs.values[5] else Input.is_action_pressed("vacuum")) and not _hold_off
	var surge := Input.is_action_just_pressed("burst") and charge>=1.0 and book.pulse_radius()>0 and not book.finished
	firing = (press or surge) and book.fullness()<1.0 and returning<=0.0
	charge = minf(1.0,charge+dt/book.recharge())
	cooldown = maxf(0.0,cooldown-dt)
	pickup_cooldown = maxf(0.0,pickup_cooldown-dt)
	var saving := book.shortfall()>0
	var previously_full := book.fullness()>=1.0
	aim_and_cut(firing, surge)
	for ball in balls:
		if ball==held_ball:
			var target := player.camera.global_position-player.camera.global_basis.z*1.49
			ball.tick(dt,player,target)
			if ball.position.distance_squared_to(target)>121.0:
				held_ball = null
		else:
			ball.tick(dt,player)
	if saving and book.shortfall()==0:
		sound.play("bonus",.4,1.15)
	if not previously_full and book.fullness()>=1.0:
		sound.play("clack",.47,.85)
		sound.play("bell",.32,1.15,.09)
	sound.drive(firing,book.levels[0],book.levels[2],book.fullness(),player.position,player.flying)
	vacuum.tick(dt,player,firing,book.fullness())
	stream.tick(dt,vacuum.mouth())
	finds.tick(dt,player.camera.global_position,vacuum.mouth())
	_refresh_hud(dt)


func aim_and_cut(pressed: bool, big: bool) -> int:
	var eye := player.camera.global_position
	var direction := -player.camera.global_basis.z
	if held_ball:
		can_cut = false
		hud.focus = "held"
		if not pressed or returning>0:
			if returning<=0:
				held_ball.launch(direction,book.levels[Career.Part.NOZZLE])
				sound.play("ball",.56,1.05)
				vacuum.kick = 1.0
				hud.flash = 1.0
			held_ball = null
			hud.focus = ""
		return 0
	var hit := player.aim(book.reach()+8.0,3 | BeachBall.LAYER)
	var distance := INF if hit.is_empty() else eye.distance_to(hit.position)
	if distance<=book.reach() and hit.collider is BeachBall:
		can_cut = false
		hud.focus = "ball"
		if pressed and not big:
			held_ball = hit.collider
			hud.focus = "held"
			sound.play("bump",.31,1.35)
		return 0
	var item := finds.target(eye,direction,minf(book.reach(),distance+.16),book.radius())
	can_cut = not hit.is_empty() and hit.collider.collision_layer==Terrain.SAND_LAYER and distance<=book.reach()
	hud.focus = ""
	if item>=0:
		hud.focus = "sand" if can_cut else "item"
		if pressed and pickup_cooldown<=0:
			finds.take_visible(item)
			pickup_cooldown = .08
			hud.flash = 1.0
	elif not hit.is_empty():
		if hit.collider==post:
			hud.focus = "shop"
		elif hit.collider.collision_layer!=Terrain.SAND_LAYER:
			hud.focus = "stone"
		elif not can_cut:
			hud.focus = "far"
	if not can_cut:
		return 0
	var point: Vector3 = hit.position
	if not pressed or (cooldown>0.0 and not big):
		return 0
	var radius := book.pulse_radius() if big else book.radius()
	var depth := terrain.field.initial_height(point)-point.y
	var center := point + direction * radius * (0.32 if big else 0.13)
	var before := terrain.field.cleared()
	var amount := terrain.field.scoop(center,radius)
	if amount > 0:
		if big:
			charge = 0.0
			book.bursts += 1
		book.add_sand(amount,depth)
		hud.set_grade(Career.grade(depth))
		finds.sweep(center,radius)
		if not terrain.field.fallen.is_empty():
			finds.collapsed()
			resort.after_cut(center,90.0)
			var cave_in := terrain.field.fallen_units * Terrain.Sand.PER_UNIT
			if cave_in >= .16:
				stream.cave_in(terrain.field,terrain)
			if cave_in >= .45:
				hud.pickup("Cave-in   +%.1f m³" % cave_in,true)
		else:
			resort.after_cut(center,radius)
		stream.burst(point,hit.normal,radius,depth,big)
		sound.cut(big,terrain.field.fallen_units*Terrain.Sand.PER_UNIT)
		vacuum.kick = 1.4 if big else 0.56
		hud.flash = 1.0
		cooldown = book.interval()
		if before<Career.FINAL_AT and terrain.field.cleared()>=Career.FINAL_AT:
			sound.play("bell",.57,1.08)
			hud.alert("Final sweep unlocked   ·   Return to the shack",6.0)
	return amount


func _refresh_hud(dt: float) -> void:
	hud.progress = terrain.field.cleared()
	hud.near_counter = post.nearby(player.position)
	hud.active = firing
	hud.returning = returning
	hud.surge = charge
	hud.thrust = player.thrust
	var target := post.to_global(Vector3(-0.88,2.1,1.63))
	if player.camera.is_position_behind(target):
		var right := (target-player.camera.global_position).dot(player.camera.global_basis.x)>0
		hud.home = hud.size * Vector2(2.0 if right else -1.0,0.52)
	else:
		hud.home = player.camera.unproject_position(target)
	hud.toggle = prefs.values[5]!=0
	journal.update_waypoint(hud)
	hud.tick(dt)


func go_home(remember := false) -> void:
	stream.reset()
	held_ball = null
	if remember and not book.finished:
		ticket = player.pose()
	elif not remember:
		ticket.clear()
	sound.play("whistle",.65)
	returning = 0.0
	player.warp(post.to_global(Vector3(0,0.045,4.14)),-64.0,-3.0)


func back_to_dig() -> void:
	if mode!=Mode.SHOP or ticket.is_empty() or not shop.round_trip():
		return
	player.restore_pose(ticket)
	ticket.clear()
	travel_locked = true
	sound.play("whistle",.52,1.26)
	resume()
	save_game()


func enter_shop() -> void:
	sticky = false
	fire_stop()
	hud.hide()
	if not testing:
		Controls.capture(false)
	if book.finished:
		_show_receipt()
		return
	mode = Mode.SHOP
	last_sale = book.sell()
	sound.sale(last_sale)
	shop.open(last_sale,terrain.field.cleared()>=Career.FINAL_AT,not ticket.is_empty())
	save_game()


func _track_purchase(part: int) -> void:
	if mode!=Mode.SHOP or book.price(part)<=book.cash:
		return
	book.target = part if book.target!=part else -1
	var text := "Tracking off"
	if book.target>=0:
		text = "Saving for %s   ·   %s to go"%[Shop.Catalog.wanted(book),Career.dollars(book.shortfall())]
	shop.feedback(text,-1)
	sound.play("clack",.38,1.18 if book.target>=0 else .87)
	save_game()


func purchase(part: int) -> void:
	var first := not book.has_hose()
	if book.buy(part):
		sound.upgrade()
		if part == Career.Part.NOZZLE:
			vacuum.equip(book.levels[0])
		var fitted: String = Shop.Catalog.PRODUCTS[part][book.levels[part]]
		if first:
			fitted += "   ·   Free upgrade! Orbit hose unlocked"
		shop.feedback("Fitted   ·   "+fitted,part)
		save_game()
	else:
		sound.play("pop",.28,.6)
		var price := book.price(part)
		shop.feedback("Already fully upgraded" if price<0 else "Earn %s more" % Career.dollars(price-book.cash),-1)


func _fit_mascot(id: int) -> void:
	if id < -1 or id>=Finds.SPECIAL_COUNT or (id>=0 and not book.finds.has(id)):
		return
	book.mascot = id
	vacuum.mascot.fit(id,book.shades)
	sound.play("clack",.4,1.1)
	if id==0:
		sound.play("duck",.29,1.24,.14)
	save_game()


func guide() -> void:
	mode = Mode.JOURNAL
	sticky = false
	menu.hide()
	hud.hide()
	fire_stop()
	sound.play("zip",.42,1.04)
	journal.open()
	if not testing:
		Controls.capture(false)


func pause_game() -> void:
	mode = Mode.MENU
	sticky = false
	menu.open("pause")
	hud.hide()
	fire_stop()
	save_game()
	if not testing:
		Controls.capture(false)


func resume() -> void:
	sound.play("zip",.42,1.18)
	mode = Mode.BEACH
	started = true
	player.camera.make_current()
	vacuum.show()
	menu.hide()
	journal.hide()
	receipt.hide()
	sweep.stop()
	stream.show()
	finds.show()
	_hold_off = Input.is_action_pressed("vacuum")
	shop.hide()
	hud.show()
	if not testing:
		Controls.capture(true)


func confirm_finish() -> void:
	if mode!=Mode.SHOP or terrain.field.cleared()<Career.FINAL_AT or book.finished:
		return
	mode = Mode.FINALE
	sound.play("zip",.42,1.04)
	shop.hide()
	receipt.open(Receipt.Page.CONFIRM)


func _final_action(action: String) -> void:
	match action:
		"shop":
			receipt.hide()
			shop.show()
			mode = Mode.SHOP
		"launch":
			if receipt.page!=Receipt.Page.CONFIRM:
				return
			finale_time = 0.0
			vacuum.hide()
			stream.hide()
			finds.hide()
			player.light.hide()
			terrain.flush()
			sweep.begin(title_cam,terrain.field,terrain.material,prefs.values[6]*.5)
			receipt.open(Receipt.Page.SWEEP)
			if prefs.values[6]==0:
				_show_receipt()
				return
			sound.drive(true,9,5,0.0,player.position,false)
			sound.cut(true,4.0)
			sound.play("launch",.72,.88)
		"skip":
			_show_receipt()
		"park":
			_visit_park()
		"explore":
			go_home()
			player.warp(Vector3(1.52,0.2,24.1),9.0,6.0)
			resume()
			hud.alert("Unlimited flight    ·    Hold "+("A" if hud.is_pad else Controls.shortcut("jump"))+" to fly",4.4)
		"title":
			if save_game() or testing:
				sweep.stop()
				receipt.hide()
				finds.show()
				stream.show()
				title()
			else:
				receipt.can_save = false
				receipt.queue_redraw()


func launch() -> void:
	if not book.has_hose() or flight or mode not in [Mode.MENU,Mode.SHOP,Mode.BEACH]:
		return
	if save_blocked:
		menu.open("slots")
		return
	fire_stop()
	sticky = false
	started = true
	mode = Mode.ORBIT
	# Keep every beach object in place. The orbit camera uses its own
	# environment and hand, so neither the sun nor the sea can leak in.
	for node in [menu,shop,hud,grounds,terrain,island,stream,finds]:
		node.hide()
	grounds.process_mode = Node.PROCESS_MODE_DISABLED
	flight = Flight.new()
	flight.home = island
	flight.coast = coast
	flight.crossing.connect(_in_air)
	add_child(flight)
	flight.closed.connect(_land)
	flight.checkpoint.connect(_orbit_save)
	flight.build(book,prefs,player,sound,hud.is_pad,testing)


func _in_air(above_beach: bool) -> void:
	# The old camera was in the scene when the player left the shack.
	# Keep its nozzle from photobombing the departure.
	for node in [island,terrain,grounds]:
		node.visible = above_beach
	player.visible = not above_beach


func _orbit_save() -> void:
	flight.board.saved = testing or save_game()


func _land(to_title: bool) -> void:
	if not flight:
		return
	book.orbit.active = to_title
	vacuum.mascot.fit(book.mascot,book.shades)
	var saved := testing or save_game()
	if not saved and to_title:
		flight.board.saved = false
		return
	flight.hide()
	flight.process_mode = Node.PROCESS_MODE_DISABLED
	flight.queue_free()
	flight = null
	sound.orbit(false)
	grounds.process_mode = Node.PROCESS_MODE_INHERIT
	for node in [island,terrain,grounds,stream,finds]:
		node.show()
	if to_title:
		title()
	else:
		resume()


func _visit_park() -> void:
	if mode!=Mode.FINALE or not book.finished or receipt.page!=Receipt.Page.RECEIPT:
		return
	mode = Mode.PARK
	receipt.hide()
	# Leave the completed resort in memory. Hiding it alone would leave
	# collisions with the hotel in the middle of the sculpture park.
	grounds.hide()
	grounds.process_mode = Node.PROCESS_MODE_DISABLED
	park = Park.new()
	add_child(park)
	park.closed.connect(_leave_park)
	park.best_changed.connect(_record_score)
	park.build(book,finds.count_special(),prefs,sound,hud.is_pad,testing)
	sound.play("zip",.42,1.04)


func _record_score() -> void:
	park.board.saved = save_game() or testing
	receipt.can_save = park.board.saved


func _leave_park() -> void:
	park.hide()
	park.process_mode = Node.PROCESS_MODE_DISABLED
	park.queue_free()
	park = null
	grounds.process_mode = Node.PROCESS_MODE_INHERIT
	grounds.show()
	_show_receipt()


func _final_frame(dt: float) -> void:
	finale_time += dt
	sweep.frame(minf(finale_time,LastSweep.DURATION))
	if finale_time>=LastSweep.SETTLE_AT and not book.finished:
		_settle()
	if finale_time>=LastSweep.DURATION:
		_show_receipt()


func _settle() -> void:
	if book.finished:
		return
	var rest := terrain.finish()
	book.add_sand(rest,0)
	resort.after_cut(Vector3.ZERO,90.0)
	last_sale = book.sell()
	book.finished = true
	book.target = -1
	ticket.clear()
	sound.sale(last_sale)
	sound.play("bell",.53,1.04,.43)
	sound.play("duck",.34,.87,.7)
	finds.open_resort()
	journal.pin = -1
	hud.pickups.clear()
	hud.lifetime = 0.0
	hud.fill = 0.0
	receipt.can_save = save_game() or testing


func _show_receipt() -> void:
	mode = Mode.FINALE
	vacuum.hide()
	stream.hide()
	finds.hide()
	player.light.hide()
	_settle()
	title_cam.make_current()
	sweep.camera = title_cam
	sweep.paint = terrain.material
	sweep.frame(LastSweep.DURATION)
	sweep.stop()
	receipt.open(Receipt.Page.RECEIPT)


func _on_bounce(force: float, ball: BeachBall) -> void:
	var gain := clampf(1.0-player.position.distance_to(ball.position)/19.0,0.0,1.0)
	if gain>.01:
		sound.play("bump",.57*gain*force,1.25-force*.37)


func _on_dunk() -> void:
	sound.play("duck",.53,.81)
	if book.pool_shot:
		return
	book.pool_shot = true
	if book.finished:
		book.cash += 250
	else:
		book.bonus += 250
	hud.alert("Pool shot!   +$250",3.7)
	sound.play("bonus",.54,1.09,.21)
	save_game()


func _on_find(kind: int, value: int) -> void:
	sound.pickup(kind)
	var rare := kind < Finds.SPECIAL_COUNT
	if rare:
		hud.souvenir(kind,finds.count_special())
	else:
		hud.pickup("%s   +%s" % [Finds.NAMES[kind],Career.dollars(value)],kind==18)
	if book.finished:
		save_game()


func _on_open(index: int, value: int) -> void:
	sound.play("bell",.57)
	hud.site_lifetime = 0
	hud.alert("%s uncovered   ·   +%s" % [Places.NAMES[index],Career.dollars(value)],4.4)


func _step(landing := false) -> void:
	var p := player.position
	var wood := post.nearby(p) and p.y>.09
	sound.step(wood,landing)


func _process(dt: float) -> void:
	if mode==Mode.FINALE and receipt.page==Receipt.Page.SWEEP:
		_final_frame(dt)
	if mode==Mode.MENU and menu.home=="title":
		panorama += dt*prefs.values[6]*.5
		_pan_camera()


func _pan_camera() -> void:
	title_cam.position = Vector3(-3.9+1.23*sin(panorama*.135),3.16+.31*sin(panorama*.224),33.4)
	title_cam.look_at(Vector3(1.34,2.1,21.98))


func title() -> void:
	title_cam.fov = 62
	mode = Mode.MENU
	sticky = false
	fire_stop()
	hud.hide()
	shop.hide()
	vacuum.hide()
	title_cam.make_current()
	panorama = 0.0
	_pan_camera()
	_slots()
	menu.open("title")
	if not testing:
		Controls.capture(false)


func fire_stop() -> void:
	held_ball = null
	firing = false
	sound.stop_tool()


func _slots() -> void:
	for i in 3:
		var store := Storage.new(Storage.file_for(i))
		var data := {} if testing else store.read()
		menu.slot_used[i] = not testing and store.exists()
		if data:
			if data.career.has("orbit") and data.career.orbit.active:
				var contract := Career.Contract.new()
				if contract.restore(data.career.orbit):
					menu.slot_titles[i] = contract.save_label()
					continue
			var progress := 1.0-float(data.mass)/maxf(1.0,data.full)
			menu.slot_titles[i] = "Beach open" if data.career.finished else "%s cleared   ·   %s   ·   %d min" % [Career.progress_text(progress,2),Career.dollars(data.career.cash),int(data.career.elapsed/60.0)]
		elif menu.slot_used[i]:
			menu.slot_titles[i] = "Unreadable save"
		else:
			menu.slot_titles[i] = "New beach"
	if save_blocked:
		menu.notice = "Could not load this save. Choose a different file."


func _menu_action(key: String) -> void:
	match key:
		"orbit":
			launch()
		"continue","new","resume","beach":
			if not save_blocked:
				if key=="continue" and book.orbit.active:
					launch()
				else:
					book.orbit.active = false
					resume()
			else:
				menu.open("slots")
		"title":
			if save_game() or testing:
				title()
			else:
				menu.queue_redraw()
		"quit":
			sound.silence()
			get_tree().quit()
		"return":
			go_home()
			resume()
		"map":
			guide()
		"slots":
			_slots()
			menu.open("slots")
		"apply_keys":
			Controls.apply_keys(prefs.keys)
			menu.settings_failed = not testing and not prefs.write()
			sound.play("clack",.31,1.21)
			menu.queue_redraw()
		"restore":
			prefs.values.assign(Preferences.DEFAULTS)
			prefs.apply(self,true,not testing)
			menu.settings_failed = not testing and not prefs.write()
			menu.queue_redraw()
		"flip":
			sound.play("zip",.21,1.28)
		_:
			if key.begins_with("load") or key.begins_with("reset"):
				var id := int(key.right(1))
				var reset := key.begins_with("reset")
				if not reset and id==prefs.slot:
					_menu_action("continue")
					return
				if testing:
					return
				# Reload reads the selected slot from disk. Persist that choice
				# before touching a save or leaving the current scene.
				var old_slot := prefs.slot
				prefs.slot = id
				if not prefs.write():
					prefs.slot = old_slot
					title()
					menu.notice = "Could not select that save. Check your storage."
					return
				if reset and not Storage.new(Storage.file_for(id)).retire():
					prefs.slot = old_slot
					prefs.write()
					title()
					menu.notice = "Could not replace the file."
					return
				get_tree().root.set_meta("launch_beach",true)
				sound.silence()
				get_tree().reload_current_scene()


func _adjust_setting(index: int, step: int) -> void:
	prefs.adjust(index,step)
	prefs.apply(self,index==8,index==9 and not testing)
	menu.settings_failed = not testing and not prefs.write()
	if menu.settings_failed and mode==Mode.BEACH:
		hud.alert("Could not save options")
	sound.play("switch",.23,1.16)
	menu.queue_redraw()
