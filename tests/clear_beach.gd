## Longer integration run. Aim from above with the real camera ray, solid
## props and rebuilt collision meshes. Repositioning and shopping are scripted.
## This checks accessibility and accounting, not how long someone will play.
extends SceneTree

const Game := preload("res://src/main.gd")
const Career := preload("res://src/play/career.gd")
const Sand := preload("res://src/world/sand.gd")
const Store := preload("res://src/play/storage.gd")
var game
var book: Career
var field: Sand
var started: int
var count := 0
var occluded := 0
var clears := 0
var biggest := 0
var trade := 0
var peak := 0
var targets: Array[int] = []
var rng := RandomNumberGenerator.new()
var record := false
var folder := ""
var next_surge := 0.0


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	started = Time.get_ticks_msec()
	rng.seed = 738321
	game = Game.new()
	game.testing = true
	root.add_child(game)
	game.set_physics_process(false)
	book = game.book
	field = game.terrain.field
	record = OS.get_cmdline_user_args().has("capture")
	if record:
		folder = "user://qa-shots-%d/" % Time.get_ticks_usec()
		DirAccess.make_dir_recursive_absolute(folder)
		print("Saving staged camera fixtures in ",ProjectSettings.globalize_path(folder))
	await physics_frame
	# Sweep strips across the island. Prioritize the central lanes first.
	# Each new tool gets tested both near the surface and deep in a shaft.
	for row in range(Sand.NZ,0,-1):
		for j in 17:
			targets.append(Sand.ROW*row+85+(j/2+1)*(1 if j%2==0 else -1))
	for row in range(Sand.NZ,0,-1):
		for x in range(1,Sand.NX+1):
			targets.append(Sand.ROW*row+(x if row%2==0 else Sand.NX+1-x))
	var attempts := 0
	for col in targets:
		var stalls := 0
		while field.columns[col] and stalls<3 and attempts<30000 and field.cleared()<Career.FINAL_AT:
			attempts += 1
			var ix := col%Sand.ROW-1
			var iz := col/Sand.ROW-1
			var level := 0
			var bits := field.columns[col]
			while bits>1:
				bits >>= 1
				level += 1
			var p := Sand.ORIGIN+Vector3(ix,level,iz)*Sand.STEP
			var dir := rng.randf()*TAU
			var lateral := Vector3(sin(dir),0,cos(dir))
			var angle := 88.0-stalls*23.0
			var eye := p+Vector3.UP*2.2+lateral*(2.2/tan(deg_to_rad(angle)))
			game.player.warp(eye-Vector3.UP*1.65,rad_to_deg(dir),-angle)
			game.cooldown = 0.0
			game.pickup_cooldown = 0.0
			var use_surge := book.elapsed>=next_surge and book.pulse_radius()>0 and book.fullness()<.75
			var removed: int = game.aim_and_cut(true,use_surge)
			if not removed:
				occluded += 1
				stalls += 1
				continue
			if use_surge:
				next_surge = book.elapsed+10-book.levels[4]
			count += 1
			game.terrain.flush()
			if field.fallen_units>0:
				clears += 1
				biggest = maxi(biggest,field.fallen_units)
			book.elapsed += book.interval()
			game.finds.tick(book.interval(),eye,game.vacuum.mouth())
			game.stream.tick(book.interval(),game.vacuum.mouth())
			if book.fullness()>=1:
				sell()
			if count%500==0:
				print("  ",count," cuts, %.2f%% cleared in %ds."%[100.0*field.cleared(),(Time.get_ticks_msec()-started)/1000])
			if book.sold+book.sand_units!=field.full-field.mass:
				push_error("Missing or duplicated sand on cut %d"%count)
				quit(1)
				return
			await physics_frame
		if field.cleared()>=Career.FINAL_AT or attempts>=30000:
			break
	sell()
	var achieved := field.cleared()>=Career.FINAL_AT and book.stamps.size()>=4 and book.levels[0]>=8 and peak<=6
	print("Camera sweep: %.2f%%, %d cuts, %d blocked rays, %d cave-ins (biggest %.2f m³), %d shops, %d sites, %d souvenirs, %d surges, levels %s, peak gap %d sales. Runtime %dms."%[
		100*field.cleared(),count,occluded,clears,biggest*Sand.PER_UNIT,book.sales,book.stamps.size(),
		game.finds.count_special(),book.bursts,str(book.levels),peak,Time.get_ticks_msec()-started])
	if achieved:
		game.go_home()
		game.enter_shop()
		game.confirm_finish()
		game._final_action("launch")
		game._final_action("skip")
		achieved = book.finished and book.sold==field.full and book.stamps.size()==6
	if achieved:
		print("Finished the camera sweep and paid the last haul")
	quit(0 if achieved else 1)


func sell() -> void:
	game.go_home(true)
	game.enter_shop()
	var old := book.levels[0]
	var choices := 0
	while true:
		var pick := -1
		var best := -1.0
		for i in 5:
			var price := book.price(i)
			if price<0 or price>book.cash:
				continue
			var bias: float = [2.4,1.35,1.2,.78,.9][i]
			if bias/price>best:
				best = bias/price
				pick = i
		if pick<0:
			break
		game.purchase(pick)
		choices += 1
	if choices:
		peak = maxi(peak,book.sales-trade)
		trade = book.sales
	if old!=book.levels[0] or book.sales%20==0 or game.shop.final_available:
		print("%d trips, %.2f%% cleared, %s, balance %s"%[book.sales,field.cleared()*100,book.levels,book.cash])
	book.elapsed += 4.0
	if record:
		var slot := Store.new(folder+"trip-%03d.sav"%book.sales)
		slot.write(book,field,game.player.position,-64.0,-3.0)
	if game.shop.round_trip():
		game.back_to_dig()
	else:
		game.resume()
