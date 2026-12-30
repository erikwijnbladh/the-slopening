extends SceneTree
## Exercise projection and occlusion through the actual orbit camera. Do not
## move the pointer between the first cut and the first full bin.
const Game := preload("res://src/main.gd")
const Flight := Game.Flight
const Grid := Flight.Grid
const C := Flight.Contract

var failures := 0
var game := Game.new()
var f: Flight


func _initialize() -> void:
	go.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func advance(seconds: float) -> void:
	for i in roundi(60*seconds):
		f._physics_process(1./60.)


func test_satellite() -> void:
	var towns := f.globe.towns
	var job := f.job
	var axis := Grid.at_degrees(-6,28)
	var id := towns.grid.nearest(axis)
	var sat := towns.toys[id]
	var far_side := Quaternion(axis,Vector3.FORWARD)
	job.orientation = far_side
	f.globe.tick(0.)
	var center := sat.mesh.get_aabb().get_center()
	f.board.reticle = f.camera.unproject_position(sat.to_global(center))
	f.shoot(false,false)
	check(f.board.aimed and f.drill.target!=id,"Hidden satellite cannot be targeted through the planet")
	check(f.drill.point.dot(axis)<0,"Reticle on the near side")
	# Show a satellite beyond the silhouette. No point of the aiming ray
	# touches the planet, so the two picks can never coincide by accident.
	job.orientation = Quaternion(axis,Vector3(.951,0,.309).normalized())
	f.globe.tick(.3)
	f.board.reticle = f.camera.unproject_position(sat.to_global(center))
	var initial_ray := f.camera.project_ray_normal(f.board.reticle)
	check(Flight.Drill._entry(f.camera.position,initial_ray,1.)<0,"Aim clear of the globe")
	f.shoot(false,false)
	check(f.board.target=="Satellite" and f.drill.target==id,"Pick the floating model")
	var amount := f.shoot(true,false)
	check(job.depth[id]==1 and amount>0,"Take satellite and its tile")
	check(not towns.toys.has(id) and sat.get_parent()==f.debris,"Satellite moves towards the hose")
	f.shoot(false,false)
	check(not f.board.aimed,"Picked satellite leaves the sky")
	advance(2.)
	check(not is_instance_valid(sat),"Once inside, the satellite no longer exists")


func test_auto_sale() -> void:
	var job := f.job
	job.ranks.assign(C.TIER_LIMIT)
	var balance := job.cash
	var sales := job.sales
	f.board.reticle = f.get_viewport().get_visible_rect().size*.5
	Input.action_press("vacuum")
	advance(5.)
	check(job.sales>sales and job.cash>balance,"Full bins sell in the field with all parts fitted")
	check(f.firing and f.board.page==Flight.Page.PLAY,"An automatic sale leaves the motor running")
	Input.action_release("vacuum")
	advance(.25)
	check(not f.firing,"Release still works")


func go() -> void:
	game.testing = true
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process_input(false)
	game.book.levels[0] = 1
	game.launch()
	f = game.flight
	f.set_physics_process(false)
	advance(Flight.REVEAL+.21)
	check(f.board.page==Flight.Page.PLAY,"Normal launch hands back control")
	var job := f.job
	Input.action_press("vacuum")
	advance(12.)
	Input.action_release("vacuum")
	check(job.cargo==job.capacity() and job.pay>=job.price(0),"One uninterrupted hold finances a part")
	check(not f.firing,"Motor stops at capacity")
	var amount := job.pay
	f.shop()
	f._choice("play")
	advance(.25)
	check(job.cargo==0 and job.cash==amount,"Pause on sale and do not restart a held motor")
	test_satellite()
	test_auto_sale()
	game.free()
	print("Deep hold and direct landmark hits: ",failures," failures.")
	quit(1 if failures else 0)
