extends Node3D
## Tiny places worth aiming for. The base of each toy is attached to one
## tile. Selling that tile also sells the building, tree, boat or satellite.
const Contract := preload("res://src/orbit/contract.gd")
const Grid := preload("res://src/orbit/grid.gd")
const Art := preload("res://src/world/art.gd")
const PORT := Vector2(24.5,-25.1)
const SITES := [
	["globe_cove",24.5,-25.1,.132,"Home sweet home"],
	["globe_pyramid",29.98,31.14,.136,"Giza"],
	["globe_arch",48.86,2.29,.116,"Paris"],
	["globe_city",40.71,-74.0,.141,"New York"],
	["globe_city",35.68,139.76,.126,"Tokyo"],
	["globe_city",-33.86,151.21,.107,"Sydney"],
	["globe_city",25.18,55.25,.134,"Dubai"],
	["globe_city",-23.55,-46.63,.092,"São Paulo"],
	["globe_city",-1.29,36.82,.094,"Nairobi"],
	["globe_city",1.3,103.82,.104,"Singapore"],
	["globe_city",19.43,-99.13,.089,"Mexico City"],
	["globe_city",59.32,18.06,.091,"Stockholm"],
	["globe_city",-33.92,18.42,.09,"Cape Town"],
	["globe_city",34.05,-118.24,.088,"Los Angeles"],
	["globe_city",31.23,121.47,.113,"Shanghai"],
	["globe_city",19.08,72.88,.097,"Mumbai"],
	["globe_city",6.52,3.38,.086,"Lagos"],
	["globe_city",51.5,-.1,.08,"London"],
	["globe_city",41.03,28.99,.081,"Istanbul"],
	["globe_city",37.56,126.97,.087,"Seoul"],
	["globe_city",55.76,37.62,.08,"Moscow"],
	["globe_range",29.2,86.6,.145,"Himalayas"],
	["globe_range",46.,10.4,.083,"Alps"],
	["globe_range",-14.5,-70.2,.111,"Andes"],
	["globe_range",-30.5,-70.2,.102,"Andes"],
	["globe_range",44.5,-112.2,.114,"Rockies"],
	["globe_range",63.,-150.,.107,"Alaska"],
	["globe_range",-43.5,170.3,.088,"Southern Alps"],
	["globe_range",41.,78.,.095,"Tian Shan"]
]

var job: Contract
var grid: Grid
var rgba := ShaderMaterial.new()
var toys: Dictionary[int,MeshInstance3D] = {}
var places: Dictionary[int,String] = {}
var _bounds: Dictionary[int,Vector4] = {}
var _models: Dictionary[String,Mesh] = {}
var _random := RandomNumberGenerator.new()
var _moving: Dictionary[int,float] = {}
var _offsets: Dictionary[int,Transform3D] = {}


func _ready() -> void:
	rgba.shader = preload("res://assets/shaders/vacuum.gdshader")
	rgba.set_shader_parameter("hand",false)
	rgba.set_shader_parameter("noise_tex",preload("res://assets/noise.png"))
	rgba.set_shader_parameter("daylight",1.05)


func populate(contract: Contract) -> void:
	for toy in toys.values():
		toy.free()
	toys.clear()
	places.clear()
	_bounds.clear()
	_offsets.clear()
	_moving.clear()
	grid = Grid.shared()
	job = contract
	_random.seed = 131348
	if job.body==Contract.Body.EARTH:
		for entry in SITES:
			var at := Grid.at_degrees(entry[1],entry[2])
			_spawn(entry[0],grid.nearest(at),entry[3],entry[4])
		for j in 290:
			var id := _random.randi_range(0,Grid.COUNT-1)
			var axis := grid.axes[id]
			if grid.land[id]==1 and absf(axis.y)<.882 and Grid.terrain(axis).b<.35:
				_spawn("globe_pines",id,_random.randf_range(.046,.089))
			elif grid.land[id]==0 and j%8==0:
				_spawn("sailboat",id,_random.randf_range(.050,.081),"Sailboat")
		for j in 34:
			var id := _random.randi_range(0,Grid.COUNT-1)
			_spawn("globe_cloud",id,_random.randf_range(.108,.177),"Rain cloud",.079)
		for loc in [[-2.0,-151.0],[34.0,-42.0],[-13.,77.]]:
			_spawn("tour_boat",grid.nearest(Grid.at_degrees(loc[0],loc[1])),.11,"Boat tour")
		_spawn("find_duck",grid.nearest(Grid.at_degrees(-16.6,-135.88)),.136,"World's biggest duck")
	if job.body!=Contract.Body.SUN:
		for loc in [[-6.,28.],[63.,-65.],[36.,95.],[-37.,159.],[-52.,-82.],[12.,-135.]]:
			var axis := Grid.at_degrees(loc[0],loc[1])
			_spawn("globe_sat",grid.nearest(axis),.127,"Satellite",.147)
	for id in toys:
		toys[id].visible = job.depth[id]==0


func _spawn(key: String, id: int, width: float, title := "", lift := 0.0) -> void:
	var yaw := _random.randf_range(-PI,PI)
	if toys.has(id):
		return
	if not _models.has(key):
		_models[key] = Art.mesh(key)
	var model := MeshInstance3D.new()
	model.mesh = _models[key]
	model.material_override = rgba
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	var box := model.mesh.get_aabb()
	var scale_factor := width/box.size[box.size.max_axis_index()]
	var up := grid.axes[id]
	var right := up.cross(Vector3.FORWARD).normalized()
	var back := right.cross(up)
	var rotation := Basis(right,up,back).rotated(up,yaw)
	var field := Grid.terrain(up)
	var surface := 1.0+(.013+field.g*.036)*smoothstep(.495,.537,field.r)
	if lift:
		_moving[id] = id*.43
	if key=="globe_sat":
		rotation = rotation.rotated(right,-.77)
	if key=="globe_cove":
		rotation = Basis(right,up,back)
	var offset := box.get_center()
	offset.y = box.position.y
	model.basis = rotation.scaled(Vector3.ONE*scale_factor)
	model.position = up*(surface+lift-.002)-model.basis*offset
	if lift:
		_offsets[id] = model.transform
	toys[id] = model
	_bounds[id] = _bound(model)
	if title:
		places[id] = title


func _bound(model: MeshInstance3D) -> Vector4:
	var area := model.mesh.get_aabb()
	var center := model.transform*area.get_center()
	return Vector4(center.x,center.y,center.z,(model.basis*area.size).length_squared()*.25)


func pick(origin: Vector3, dir: Vector3, limit: float) -> int:
	# Rays are in planet coordinates. Query the actual floating object before
	# following the ray down to its tile. A far-side satellite behind a
	# mountain must not take precedence over a direct hit on the ground.
	var chosen := -1
	for id in _bounds:
		if job.depth[id]:
			continue
		var area := _bounds[id]
		var delta := Vector3(area.x,area.y,area.z)-origin
		var along := dir.dot(delta)
		if along<0 or (delta-dir*along).length_squared()>area.w:
			continue
		var model := toys[id]
		var inv := model.transform.affine_inverse()
		var hit = model.mesh.get_aabb().intersects_ray(inv*origin,inv.basis*dir)
		if hit==null:
			continue
		var distance := origin.distance_to(model.transform*hit)
		if distance<=limit:
			limit = distance
			chosen = id
	return chosen


func tick(t: float, movement: float) -> void:
	if movement==0.0:
		return
	for id in _moving:
		var obj := toys[id]
		if not obj.visible:
			continue
		var m := _offsets[id]
		var phase := t*1.35+_moving[id]
		var turn := Basis(grid.axes[id],.151*sin(phase)*movement)
		obj.transform = Transform3D(turn*m.basis,m.origin+grid.axes[id]*.011*cos(phase)*movement)
		_bounds[id] = _bound(obj)


func lift_toy(id: int) -> MeshInstance3D:
	if not toys.has(id) or not toys[id].visible:
		return null
	var piece := toys[id]
	toys.erase(id)
	_bounds.erase(id)
	_moving.erase(id)
	_offsets.erase(id)
	return piece
