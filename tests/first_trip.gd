## Run with godot --headless --fixed-fps 60 -s tests/first_trip.gd.
## Walk a real player on the generated collision mesh. Use the same input,
## pricing and save paths as a normal first trip, with an isolated test slot.
extends SceneTree

const Game := preload("res://src/main.gd")
const Career := preload("res://src/play/career.gd")
const Sand := preload("res://src/world/sand.gd")
const Storage := preload("res://src/play/storage.gd")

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
	var book = game.book
	var field = game.terrain.field
	for i in 45:
		await physics_frame
	var first = p.aim(book.reach())
	print("Spawn ",p.position,". Initial hit ",first.get("position","Miss"))
	verify(not first.is_empty() and first.collider.collision_layer==2,"Fresh save is aiming at reachable sand")
	var start = p.position
	Input.action_press("vacuum")
	var last = field.mass
	var cuts := 0
	var ticks := 0
	for i in 1800:
		ticks += 1
		p.warp(start, -40+sin(i*0.005)*47, -10.5-min(i*0.018,39.0))
		await physics_frame
		if last != field.mass:
			last=field.mass
			cuts+=1
			game.terrain.flush()
		if book.fullness() >= 1.0:
			break
	Input.action_release("vacuum")
	print(cuts," cuts in ",ticks/60.0," seconds. ",book.amount()," m³, ",book.appraise()," dollars.")
	verify(book.fullness()>=1.0,"A bin fills in under 30 seconds during a simple sweep")
	verify(book.appraise()>=book.price(0),"First full bin buys a nozzle")
	verify(field.full-field.mass==book.sand_units,"Removed sand is accounted for")
	p.warp(start,-68,0)
	Input.action_press("forward")
	for i in 84:
		await physics_frame
	Input.action_release("forward")
	print("After walking ",p.position," near counter ",game.post.nearby(p.position))
	verify(game.post.nearby(p.position),"Can reach counter on foot")
	var e := InputEventAction.new()
	e.action = "use"
	e.pressed = true
	game._input(e)
	verify(game.mode == Game.Mode.SHOP,"Use opens shop")
	var before = book.cash
	game.purchase(0)
	verify(book.levels[0]==1 and book.cash==before-15,"Nozzle fitted and paid for")
	verify(book.radius() > .31,"Nozzle grows")
	verify(book.sell()==0 and book.sales==1,"No duplicate sales")
	game.resume()
	var slot:=Storage.new("user://trip-test-"+str(Time.get_ticks_usec())+".sav")
	verify(slot.write(book,field,p.position,p.rotation_degrees.y,p.camera.rotation_degrees.x),"Save transaction")
	var saved:=slot.read()
	verify(not saved.is_empty(),"Load transaction")
	if saved:
		var duplicate:=Sand.new()
		duplicate.generate()
		verify(duplicate.restore(saved.volume),"Restored field")
		verify(duplicate.mass==field.mass and duplicate.density==field.density,"Exact terrain survives save")
		var stats:=Career.new()
		verify(stats.load_dict(saved.career) and stats.to_dict()==book.to_dict(),"Economy survives save")
		verify(slot.write(book,field,p.position,0.0,0.0),"Back up previous save")
		var tmp:=FileAccess.open(slot.path,FileAccess.WRITE)
		tmp.store_string("An interrupted write")
		tmp.close()
		verify(slot.read().get("fallback", false),"Recovery from interrupted write")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot.path+suffix):
			DirAccess.remove_absolute(slot.path+suffix)
	# Bare ground should still allow direct pickup, with walls occluding it.
	game.go_home()
	var origin: Vector3 = p.camera.global_position
	var ray: Vector3 = -p.camera.global_basis.z
	var barrier = p.aim(8.0)
	verify(barrier.get("collider")==game.post,"Return faces trading post")
	var front: int = game.finds.positions.size()
	game.finds._place(origin+ray*.9,14,true,Vector3.ZERO)
	game.finds._place(origin+ray*3.4,14,true,Vector3.ZERO)
	game.finds.update_nearby(p.position,true)
	verify(game.aim_and_cut(true,false)==0 and book.finds.has(front),"Collect an exposed coin over bare ground")
	verify(book.bonus==4 and book.sand_units==0,"Credit just the coin")
	game.pickup_cooldown = 0.0
	game.aim_and_cut(true,false)
	verify(not book.finds.has(front+1) and book.bonus==4,"Cannot pull a coin through the shop")
	print("First trip: ",failed," failures.")
	game.set_physics_process(false)
	game.sound.silence()
	for i in 12:
		await process_frame
	quit(1 if failed>0 else 0)
