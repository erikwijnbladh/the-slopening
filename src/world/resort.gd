extends Node3D
## Six places on a single beach. A sampling volume around each site recognises
## progress in any order, including routes dug from below the original dune.
signal uncovered(index: int, amount: int)
signal digging(index: int, progress: float)

const Art := preload("res://src/world/art.gd")
const Places := preload("res://src/world/locations.gd")
const Sand := preload("res://src/world/sand.gd")
const Career := preload("res://src/play/career.gd")
const OPEN_AT := 0.70
var field: Sand
var book: Career
var progress := PackedFloat32Array()
var anchors: Array[PackedVector3Array] = []
var floats: Array[Node3D] = []
var time := 0.0
var flags: Material


func build(career: Career, volume: Sand) -> void:
	field = volume
	book = career
	flags = Art.material().duplicate()
	flags.set_shader_parameter("flag",true)
	progress.resize(Places.POSITIONS.size())
	for i in Places.POSITIONS.size():
		var root := StaticBody3D.new()
		root.name = Places.MODELS[i]
		root.position = Places.POSITIONS[i]
		root.rotation_degrees.y = Places.ROTATIONS[i]
		add_child(root)
		Art.add(root,Places.MODELS[i])
		_collision(i,root)
		anchors.append(_sample_points(i))
		_check(i,false)
	_decorate()
	_walkways()


func _sample_points(i: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var r: float = Places.RADII[i]
	var div := 6 if i<5 else 9
	var samples := 8 if i<5 else 11
	for dx in range(-div,div+1):
		for dz in range(-div,div+1):
			if dx*dx+dz*dz > div*div:
				continue
			var col: Vector3 = Places.POSITIONS[i]+Vector3(dx*r/div,0,dz*r/div)
			var top := Sand.height(col.x,col.z)
			for j in samples:
				var p := col+Vector3.UP*(j+.5)*float(Places.HEIGHTS[i])/samples
				if p.y<top-.16 and not Places.in_wall(p):
					pts.append(p)
	return pts


func after_cut(p: Vector3, radius: float) -> void:
	for i in anchors.size():
		var delta: Vector3 = p-Places.POSITIONS[i]
		if not book.stamps.has(i) and delta.y-radius <= Places.HEIGHTS[i] and Vector2(delta.x,delta.z).length() < radius+Places.RADII[i]+0.3:
			_check(i,true)


func _check(i: int,reward: bool) -> void:
	if book.stamps.has(i):
		progress[i] = 1.0
		return
	var buried := 0
	for p in anchors[i]:
		if field.value_at(p)>=128:
			buried += 1
	var ratio := 1.0-float(buried)/maxi(1,anchors[i].size())
	var last := progress[i]
	progress[i] = clampf(ratio/OPEN_AT,0.0,1.0)
	if reward and progress[i]>last and ratio<OPEN_AT:
		digging.emit(i,progress[i])
	if ratio>=OPEN_AT and reward:
		book.stamps[i] = true
		book.bonus += Places.AWARDS[i]
		uncovered.emit(i,Places.AWARDS[i])


func _collision(i: int, node: StaticBody3D) -> void:
	match i:
		0:
			Art.box(node,Vector3(0,.66,0),Vector3(2.22,1.30,1.082))
			Art.box(node,Vector3(-.47,3.46,-.196),Vector3(2.29,.19,2.28))
			Art.box(node,Vector3(.77,3.54,.06),Vector3(.58,1.58,.65))
		1:
			Art.box(node,Vector3(0,3.52,.44),Vector3(3.43,.27,3.26))
			Art.box(node,Vector3(0,4.77,-.064),Vector3(2.79,2.43,2.14))
			Art.box(node,Vector3(0,6.12,-.08),Vector3(3.58,.26,2.95),Vector3(-7,0,0))
			Art.box(node,Vector3(.07,1.66,2.98),Vector3(1.26,.21,3.95),Vector3(65,0,0))
			for x in [-1.18,1.18]:
				for z in [-.95,.95]:
					Art.box(node,Vector3(x,1.7,z),Vector3(.21,3.42,.21))
			var flag := Art.add(node,"pennant",Vector3(-.998,7.925,.08),12)
			flag.material_override = flags
		2:
			Art.box(node,Vector3(0,.335,0),Vector3(8.66,.68,6.144))
			for s in [-1,1]:
				Art.box(node,Vector3(4.32*s,.535,0),Vector3(.454,1.12,6.482))
				Art.box(node,Vector3(0,.535,3.07*s),Vector3(8.95,1.12,.468))
			Art.box(node,Vector3(-2.69,3.96,-1.95),Vector3(1.35,.174,4.22))
			_pool(node)
		3:
			Art.box(node,Vector3(0,.107,0),Vector3(6.78,.208,4.57))
			Art.box(node,Vector3(0,.69,1.105),Vector3(5.27,1.48,1.04))
			Art.box(node,Vector3(0,1.5,-1.417),Vector3(5.12,3,.447))
			Art.box(node,Vector3(0,3.572,0),Vector3(6.12,1.217,4.38))
			Art.box(node,Vector3(0,5.483,0),Vector3(2.43,3.872,2.42))
			for j in 4:
				Art.box(node,Vector3(j*1.23-1.855,.64,1.945),Vector3(.48,.868,.47))
		4:
			Art.box(node,Vector3(0,1.152,0),Vector3(8.82,2.47,2.56))
			Art.box(node,Vector3(-.83,3.31,0),Vector3(3.55,2.02,2.09))
			Art.box(node,Vector3(1.741,5.94,0),Vector3(.129,7.64,.129))
			var flag := Art.add(node,"pennant",Vector3(1.741,9.52,0),157)
			flag.material_override = flags
		5:
			for room: AABB in Places.ROOMS:
				Art.box(node,room.get_center(),room.size)
			for s in [-1,1]:
				for j in range(3):
					Art.box(node,Vector3(s*4.875,.11+j*3.144,2.864),Vector3(5.32,.194,1.04))
				for z in [4.79,2.63]:
					Art.box(node,Vector3(s*2.38,1.69,z),Vector3(.36,3.42,.36))
			Art.box(node,Vector3(0,3.696,1.218),Vector3(5.871,.68,8.421))
			Art.box(node,Vector3(0,1.67,-2.272),Vector3(4.78,3.4,.205))
			Art.box(node,Vector3(0,.652,-.941),Vector3(3.85,1.317,.939))
			Art.box(node,Vector3(0,.061,.237),Vector3(4.8,.119,5.296))
			Art.box(node,Vector3(0,15.256,.548),Vector3(7.46,1.71,.69))


func _pool(parent: Node3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.55,6.12)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/pool.gdshader")
	mat.set_shader_parameter("noise_tex",preload("res://assets/noise.png"))
	plane.material = mat
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.position.y = .956
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(water)
	floats.append(Art.add(parent,"flamingo",Vector3(1.63,.98,-.53),65,1.16))
	floats.append(Art.add(parent,"float",Vector3(-1.11,1.01,1.18)))


func _decorate() -> void:
	for p in [[-6.12,22.89,6],[-18.61,12.86,-36],[-17.85,2.35,82],[-6.28,3.41,-69],
			[13.61,16.33,149],[19.9,8.14,-123],[15.74,-11.23,153],[-8.26,-18.96,-123]]:
		var chairs := StaticBody3D.new()
		chairs.position = Vector3(p[0],0,p[1])
		chairs.rotation_degrees.y = p[2]
		add_child(chairs)
		Art.add(chairs,"sunbeds_%d"%(int(absf(p[2]))%2))
		Art.box(chairs,Vector3(0,.213,.13),Vector3(2.39,.41,1.74))
		Art.box(chairs,Vector3(0,2.51,-.47),Vector3(2.57,.14,2.57))
		Art.box(chairs,Vector3(0,1.36,-.47),Vector3(.095,2.72,.095))


func _walkways() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .89
	var board := BoxMesh.new()
	board.size = Vector3(2.51,.055,.262)
	board.material = mat
	var path := MultiMeshInstance3D.new()
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = board
	var stretches := [[Vector2(2.26,23.01),Vector2(.06,.056)],
		[Vector2(1.32,14.08),Vector2(-13.003,10.33)],
		[Vector2(.84,7.07),Vector2(12.48,13.07)],
		[Vector2(-4.46,9.84),Vector2(-4.77,.044)]]
	var poses: Array[Transform3D] = []
	for ends in stretches:
		var len: float = ends[0].distance_to(ends[1])
		var dir: Vector2 = ends[0].direction_to(ends[1])
		var b := Basis(Vector3.UP,atan2(dir.x,dir.y))
		for j in floori(len/.282):
			var p: Vector2 = ends[0]+dir*(j+.5)*.282
			poses.append(Transform3D(b,Vector3(p.x,.012+.002*j/len,p.y)))
	instances.instance_count = poses.size()
	for i in poses.size():
		instances.set_instance_transform(i,poses[i])
		instances.set_instance_color(i,Color("be855b")*(.934+.12*sin(i*7.37)))
	path.multimesh = instances
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(path)


func _process(dt: float) -> void:
	time += dt
	for i in floats.size():
		floats[i].position.y = .998+.039*sin(i+time*1.89)
		floats[i].rotation.z = .063*sin(i*.69+time)
		floats[i].rotation.y += dt*.19
