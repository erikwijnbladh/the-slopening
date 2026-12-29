extends Node

const Terrain := preload("res://src/world/terrain.gd")
const Finds := preload("res://src/world/finds.gd")
const Resort := preload("res://src/world/resort.gd")
const Places := preload("res://src/world/locations.gd")
const Island := preload("res://src/world/island.gd")
const Coast := preload("res://src/world/coast.gd")
const TradingPost := preload("res://src/world/trading_post.gd")
const Player := preload("res://src/play/player.gd")
const Controls := preload("res://src/play/controls.gd")
const Career := preload("res://src/play/career.gd")
const Storage := preload("res://src/play/storage.gd")
const Vacuum := preload("res://src/effects/vacuum.gd")
const Sound := preload("res://src/effects/soundscape.gd")
const Suction := preload("res://src/effects/suction.gd")
const Hud := preload("res://src/ui/hud.gd")
const Shop := preload("res://src/ui/shop.gd")

enum Mode { BEACH, SHOP, PAUSE }

var island := Island.new()
var terrain := Terrain.new()
var finds := Finds.new()
var resort := Resort.new()
var coast := Coast.new()
var post := TradingPost.new()
var vacuum := Vacuum.new()
var sound := Sound.new()
var stream := Suction.new()
var player := Player.new()
var hud := Hud.new()
var shop := Shop.new()
var book := Career.new()
var storage := Storage.new()
var testing := false
var mode := Mode.BEACH
var cooldown := 0.0
var charge := 1.0
var can_cut := false
var firing := false
var returning := 0.0
var auto_save := 0.0
var save_blocked := false
var last_sale := 0
var _hold_off := false


func _ready() -> void:
	Controls.setup()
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
	add_child(post)
	add_child(coast)
	add_child(resort)
	resort.build(book,terrain.field)
	resort.uncovered.connect(_on_open)
	add_child(sound)
	add_child(player)
	player.stepped.connect(_step)
	player.landed.connect(func(_speed: float): _step(true))
	player.camera.add_child(vacuum)
	vacuum.equip(book.levels[0],false)
	if data:
		player.warp(data.position,data.yaw,data.pitch)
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
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if save_blocked:
		hud.alert("Could not read the save. Autosave disabled.",9)
	elif data.get("fallback", false):
		hud.alert("Restored your backup save",5)


func save_game() -> bool:
	if save_blocked or testing:
		return false
	auto_save = 0.0
	var ok := storage.write(book,terrain.field,player.position,player.rotation_degrees.y,player.camera.rotation_degrees.x)
	if not ok:
		hud.alert("Could not save your game",6)
	return ok


func _notification(what: int) -> void:
	if not is_node_ready() or testing:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.BEACH:
		pause_game()


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value)>0.36):
		hud.is_pad = true
	elif e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventKey:
		hud.is_pad = false
	shop.is_pad = hud.is_pad
	if mode == Mode.SHOP:
		shop.handle(e)
		return
	if e.is_action_pressed("pause"):
		if mode == Mode.BEACH:
			pause_game()
		else:
			resume()
		return
	if mode != Mode.BEACH:
		return
	if e is InputEventMouseMotion and (testing or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		player.look(e.screen_relative * player.sensitivity * 0.0021)
		vacuum.sway = (vacuum.sway + e.screen_relative * 0.001).limit_length(0.14)
	if e.is_action_pressed("use") and post.nearby(player.position):
		enter_shop()


func _physics_process(dt: float) -> void:
	if mode != Mode.BEACH:
		return
	book.elapsed += dt
	auto_save += dt
	if auto_save>=22.0 and not testing:
		save_game()
	player.boots = book.levels[Career.Part.BOOTS]
	player.move_player(dt)
	if Input.is_action_pressed("return") and not post.nearby(player.position):
		returning += dt / 0.76
		if returning >= 1:
			go_home()
	else:
		returning = 0.0
	if _hold_off and not Input.is_action_pressed("vacuum"):
		_hold_off = false
	var press := Input.is_action_pressed("vacuum") and not _hold_off
	var surge := Input.is_action_just_pressed("burst") and charge>=1.0 and book.pulse_radius()>0
	firing = (press or surge) and book.fullness()<1.0 and returning<=0.0 and not book.finished
	charge = minf(1.0,charge+dt/(10.0-book.levels[Career.Part.PULSE]))
	cooldown = maxf(0.0,cooldown-dt)
	var previously_full := book.fullness()>=1.0
	aim_and_cut(firing, surge)
	if not previously_full and book.fullness()>=1.0:
		sound.play("clack",.47,.85)
		sound.play("bell",.32,1.15,.09)
	sound.drive(firing,book.levels[0],book.levels[2],book.fullness(),player.position,player.flying)
	vacuum.tick(dt,player,firing,book.fullness())
	stream.tick(dt,vacuum.mouth())
	finds.tick(dt,player.camera.global_position,vacuum.mouth())
	_refresh_hud(dt)


func aim_and_cut(pressed: bool, big: bool) -> int:
	var hit := player.aim(book.reach()+8.0)
	can_cut = false
	hud.focus = ""
	if hit.is_empty():
		return 0
	var point: Vector3 = hit.position
	var direction := -player.camera.global_basis.z
	if hit.collider != post and hit.collider.collision_layer != Terrain.SAND_LAYER:
		hud.focus = "stone"
		return 0
	if point.distance_to(player.camera.global_position) > book.reach():
		hud.focus = "far"
		return 0
	if hit.collider == post:
		hud.focus = "shop"
		return 0
	can_cut = true
	if not pressed or (cooldown>0.0 and not big):
		return 0
	var radius := book.pulse_radius() if big else book.radius()
	var depth := terrain.field.initial_height(point)-point.y
	var center := point + direction * radius * (0.32 if big else 0.13)
	var amount := terrain.field.scoop(center,radius)
	if amount > 0:
		if big:
			charge = 0.0
			book.bursts += 1
		book.add_sand(amount,depth)
		finds.sweep(center,radius)
		if not terrain.field.fallen.is_empty():
			finds.collapsed()
			resort.after_cut(center,90.0)
			var cave_in := terrain.field.fallen_units * Terrain.Sand.PER_UNIT
			if cave_in >= 1.0:
				hud.pickup("Cave-in   +%.1f m³" % cave_in,true)
		else:
			resort.after_cut(center,radius)
		stream.burst(point,hit.normal,radius,depth,big)
		sound.cut(big,terrain.field.fallen_units*Terrain.Sand.PER_UNIT)
		vacuum.kick = 1.4 if big else 0.56
		hud.flash = 1.0
		cooldown = book.interval()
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
	hud.tick(dt)


func go_home() -> void:
	sound.play("whistle",.65)
	returning = 0.0
	player.warp(post.to_global(Vector3(0,0.045,4.14)),-64.0,-3.0)


func enter_shop() -> void:
	mode = Mode.SHOP
	last_sale = book.sell()
	sound.sale(last_sale)
	firing = false
	hud.hide()
	shop.open(last_sale)
	save_game()
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func purchase(part: int) -> void:
	if book.buy(part):
		sound.upgrade()
		if part == Career.Part.NOZZLE:
			vacuum.equip(book.levels[0])
		shop.feedback(Shop.NAMES[part]+" fitted",part)
		save_game()
	else:
		sound.play("pop",.28,.6)
		var price := book.price(part)
		shop.feedback("Already fully upgraded" if price<0 else "Earn %s more" % Career.dollars(price-book.cash),-1)


func pause_game() -> void:
	mode = Mode.PAUSE
	sound.stop_tool()
	firing = false
	save_game()
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func resume() -> void:
	sound.play("zip",.42,1.18)
	mode = Mode.BEACH
	_hold_off = true
	shop.hide()
	hud.show()
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_find(kind: int, value: int) -> void:
	sound.pickup(kind)
	var rare := kind < Finds.SPECIAL_COUNT
	hud.pickup("%s   +%s" % [Finds.NAMES[kind],Career.dollars(value)],rare or kind==18)
	if rare:
		hud.alert("Souvenir found   ·   %d of %d" % [finds.count_special(),Finds.SPECIAL_COUNT],3.2)


func _on_open(index: int, value: int) -> void:
	sound.play("bell",.57)
	hud.alert("%s uncovered   ·   +%s" % [Places.NAMES[index],Career.dollars(value)],4.4)


func _step(landing := false) -> void:
	var p := player.position
	var wood := post.nearby(p) and p.y>.09
	sound.step(wood,landing)
