extends Node3D
## Fistfuls of hot rock, water, stars and entire buildings trace a
## narrowing helix into the actual mouth of the player's vacuum.

const Globe := preload("res://src/orbit/globe.gd")
const Drill := preload("res://src/orbit/drill.gd")
const Grid := preload("res://src/orbit/grid.gd")
const Contract := preload("res://src/orbit/contract.gd")
const Field := preload("res://src/orbit/constellation.gd")
const LIMIT := 700
const TONES := [
	[Color("25c8fb"),Color("78ca4a"),Color("e7fcff"),Color("ff6730"),Color("ffce46")],
	[Color("f6b351"),Color("ffdb91"),Color("40cdd4"),Color("3eadea"),Color("c4fcff")],
	[Color("ff9226"),Color("ff6a30"),Color("fffbed"),Color("fff4a8"),Color("ffc445")]
]

class Fragment:
	var origin: Vector3
	var axial: Vector3
	var tangent: Vector3
	var scale: float
	var shade: Color
	var time: float
	var speed: float
	var radius: float
	var phase: float
	var twist: float
	var rotation: Basis
	var toy: MeshInstance3D
	var light := false
	var previous: Vector3

var camera: Camera3D
var batch := MultiMeshInstance3D.new()
var stars := MultiMeshInstance3D.new()
var debris: Array[Fragment] = []
var rng := RandomNumberGenerator.new()
var motion := 1.0


func _ready() -> void:
	rng.seed = 380155
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/fragments.gdshader")
	var shape := CylinderMesh.new()
	shape.top_radius = .62
	shape.bottom_radius = .46
	shape.height = .79
	shape.radial_segments = 6
	shape.rings = 0
	shape.material = mat
	_prepare(batch,shape,false)
	var star := QuadMesh.new()
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://assets/shaders/capture_light.gdshader")
	star.material = glow
	_prepare(stars,star,true)


func _prepare(node: MultiMeshInstance3D, shape: Mesh, trail: bool) -> void:
	add_child(node)
	var source := MultiMesh.new()
	source.transform_format = MultiMesh.TRANSFORM_3D
	source.use_colors = true
	source.use_custom_data = trail
	source.mesh = shape
	source.instance_count = LIMIT
	source.visible_instance_count = 0
	node.multimesh = source
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(-Vector3.ONE*12,Vector3.ONE*24)


func reset() -> void:
	for piece in debris:
		if piece.toy:
			piece.toy.free()
	debris.clear()
	batch.multimesh.visible_instance_count = 0
	stars.multimesh.visible_instance_count = 0


func _chip(point: Vector3, color: Color, size: float, big: bool, delay: float,
		model: MeshInstance3D = null, light := false) -> void:
	if not model and debris.size()>=LIMIT:
		return
	var piece := Fragment.new()
	piece.origin = point
	piece.shade = color*rng.randf_range(.85,1.15)
	piece.scale = size
	piece.time = -delay
	piece.speed = rng.randf_range(1.7,2.4)*(.81 if big else 1.0)
	piece.radius = rng.randf_range(.038,.174)*(.64+.36*motion)
	piece.phase = rng.randf_range(0,TAU)
	piece.twist = rng.randf_range(3.9,7.23)
	piece.axial = Vector3(sin(piece.phase),cos(piece.phase),.433).normalized()
	piece.tangent = Vector3(piece.axial.y,-piece.axial.x,0)
	piece.rotation = Basis(piece.axial,piece.phase)
	if model:
		piece.toy = model
		model.reparent(self)
		piece.rotation = model.basis
		piece.speed = .978
		piece.scale = 1.0
		piece.radius *= 1.35
	else:
		piece.light = light
		piece.previous = point
		if size<.016:
			piece.speed *= 1.26
	debris.append(piece)


func gather(world: Globe, drill: Drill, big: bool) -> String:
	var nameplate := ""
	var cell_basis := world.ball.global_basis
	var job := drill.job
	var rake := drill.rake
	var pick_count := 0
	for id in rake:
		var obj := world.towns.lift_toy(id)
		if obj:
			if world.towns.places.has(id) and (nameplate.is_empty() or nameplate in ["Rain cloud","Sailboat"]):
				nameplate = world.towns.places[id]
			if pick_count<18:
				_chip(obj.global_position,Color.WHITE,1.0,big,rng.randf_range(0,.155),obj)
				pick_count += 1
			else:
				obj.free()
	var count := rake.size()+drill.belts.size()
	if count==0:
		return nameplate
	var samples := mini(LIMIT-debris.size(),clampi(count*4,24,388 if big else 154))
	for i in samples:
		var element := (i*count)/samples
		var point: Vector3
		var color: Color
		if element<rake.size():
			var id := rake[element]
			var layer := job.depth[id]-1
			var axis := drill.grid.axes[id]
			var kind := layer+2 if layer else drill.grid.land[id]
			if job.body==Contract.Body.EARTH and layer==0 and kind==1 and Grid.terrain(axis).b>.44:
				color = Color("ffc548")
			else:
				color = TONES[job.body][kind]
			point = axis*float(Contract.RADII[layer])
		else:
			var id := drill.belts[element-rake.size()]
			point = drill.ring_at(id)*rng.randf_range(.825,1.18)
			color = Color("ffc557") if i%2 else Color("92eafa")
		var primary := i%4==0
		var scatter := Vector3(rng.randfn(),rng.randfn(),rng.randfn())
		var size := rng.randf_range(.024,.046) if primary else rng.randf_range(.004,.0164)
		_chip(world.global_position+cell_basis*(point+scatter*.013),color,size,big,rng.randf_range(0,.224))
	return nameplate


func gather_stars(field: Field, orientation: Quaternion, big: bool) -> void:
	var total := field.rake.size()
	if total==0:
		return
	var n := mini(LIMIT-debris.size(),clampi(total*3,11,312 if big else 123))
	for i in n:
		var id := field.rake[i*total/n]
		var point := orientation*field.points[id]
		var pos := point+Vector3(rng.randfn(),rng.randfn(),rng.randfn())*.012
		var tint := field.colors[id].lerp(Color.WHITE,rng.randf_range(.01,.24))
		var width := rng.randf_range(.012,.029)
		if i%3==0:
			width = clampf(field.widths[id]*.81,.052,.082)
		_chip(pos,tint,width,big,rng.randf_range(0,.154),null,true)


func collapse(world: Globe, count: int) -> void:
	var basis := world.ball.global_basis
	for i in count:
		var axis := world.grid.axes[rng.randi_range(0,Grid.COUNT-1)]
		var color: Color = TONES[world.job.body][rng.randi_range(0,4)]
		_chip(world.global_position+basis*axis*rng.randf_range(.41,1.15),color,
				rng.randf_range(.011,.074),true,rng.randf_range(0,.28))


func tick(dt: float, mouth: Vector3) -> void:
	var source := batch.multimesh
	var lights := stars.multimesh
	var k := 0
	var sparks := 0
	var exposure := minf(3.,.043*motion/maxf(.00001,dt))
	var destination := camera.global_position
	for i in range(debris.size()-1,-1,-1):
		var piece := debris[i]
		piece.time += piece.speed*dt
		if piece.time>=1.0:
			if piece.toy:
				piece.toy.free()
			debris[i] = debris.back()
			debris.pop_back()
			continue
		if piece.time<0:
			continue
		var t := piece.time
		var a := piece.phase+t*piece.twist
		var normal := (mouth-piece.origin).normalized()
		var right := normal.cross(piece.tangent).normalized()
		var across := normal.cross(right)
		# Lift material off the surface before accelerating into the machine.
		var loft := (destination-piece.origin).normalized()*minf(.74,mouth.distance_to(piece.origin)*.5)
		var along := t*t
		if piece.light:
			# Stars can start several times further back than the nozzle.
			# Keep the middle of the flight visible across that depth change.
			var a_z := absf(destination.z-piece.origin.z)
			var b_z := absf(destination.z-mouth.z)
			var progress := t*(.41+.59*t)
			along = progress*a_z/maxf(.001,lerpf(b_z,a_z,progress))
			loft *= .44
		var arc := piece.origin.lerp(mouth,along)+loft*(sin(PI*t)*.92)
		var wander := (right*sin(a)+across*cos(a))*(piece.radius*sin(PI*t))
		var pos := arc+wander
		var distance := pos.distance_to(destination)
		var taper := 1.-smoothstep(.814 if piece.light else .72,1.0,t)
		var shrink := clampf(distance/piece.origin.distance_to(destination),.29,1.0)
		var factor := piece.scale*taper*shrink
		if piece.light:
			var tail := pos.lerp(piece.previous,exposure)
			piece.previous = pos
			var size := Vector3.ONE*maxf(factor*lerpf(1.,1.4,t),.00001)
			lights.set_instance_transform(sparks,Transform3D(Basis.from_scale(size),pos))
			lights.set_instance_color(sparks,piece.shade)
			lights.set_instance_custom_data(sparks,Color(tail.x,tail.y,tail.z,1.))
			sparks += 1
			continue
		var spin := Basis(piece.axial,(t*piece.twist)*(.54+.46*motion))*piece.rotation
		var xf := Transform3D(spin.scaled(Vector3.ONE*maxf(factor,.00001)),pos)
		if piece.toy:
			piece.toy.transform = xf
		else:
			source.set_instance_transform(k,xf)
			source.set_instance_color(k,piece.shade)
			k += 1
	source.visible_instance_count = k
	lights.visible_instance_count = sparks
