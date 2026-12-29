extends Node3D
## A short reveal shot. Sample the sand that really remains, and let the last
## grains climb towards the shack as a moving front passes each column.

const Sand := preload("res://src/world/sand.gd")
const Places := preload("res://src/world/locations.gd")
const Post := preload("res://src/world/trading_post.gd")
const SETTLE_AT := 5.7
const DURATION := 9.0
const PAPER := [Color("ffcc26"),Color("ee4837"),Color("00dbb8"),Color("fff3da"),Color("ff579a")]
const TARGET := Post.LOCATION+Vector3(-1.6,1.52,0.17)
var camera: Camera3D
var paint: ShaderMaterial
var cloud := MultiMeshInstance3D.new()
var confetti := MultiMeshInstance3D.new()
var grains := PackedVector3Array()
var rng := RandomNumberGenerator.new()
var motion := 1.0


func _ready() -> void:
	rng.seed = 7331
	_make(cloud,1936,Vector3(.32,.23,.29),false)
	_make(confetti,758,Vector3(.38,.178,.038),true)
	hide()


func _make(node: MultiMeshInstance3D, count: int, shape: Vector3, party: bool) -> void:
	add_child(node)
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_colors = true
	var mesh := BoxMesh.new()
	mesh.size = shape
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	group.mesh = mesh
	group.instance_count = count
	group.visible_instance_count = 0
	node.multimesh = group
	node.custom_aabb = AABB(Vector3(-48,-14,-48),Vector3(96,66,96))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in count:
		var color: Color = PAPER[i%PAPER.size()] if party else Color("ffae4c").lerp(Color("fff3d3"),rng.randf())
		group.set_instance_color(i,color)


func begin(cam: Camera3D, field: Sand, sand_paint: ShaderMaterial, scale_motion: float) -> void:
	camera = cam
	motion = scale_motion
	paint = sand_paint
	var points := PackedVector3Array()
	for col in Sand.PLANE:
		var height := field.columns[col]
		if not height:
			continue
		var ix := col%Sand.ROW-1
		var iz := col/Sand.ROW-1
		var top := 0
		while height>1:
			height >>= 1
			top += 1
		points.append(Sand.ORIGIN+Vector3(ix,top,iz)*Sand.STEP)
	grains.clear()
	if not points.is_empty():
		for i in cloud.multimesh.instance_count:
			var start := points[rng.randi_range(0,points.size()-1)]
			grains.append(start+Vector3(rng.randf()-.5,rng.randf()*.18,rng.randf()-.5))
	cam.make_current()
	show()
	frame(0)


func frame(t: float) -> void:
	# Leave room at the left of the postcard for the final receipt.
	var reveal := smoothstep(0.0,8.75,t)
	var slide := smoothstep(5.4,8.9,t)
	var angle := lerpf(-.55,.61,(1.0-reveal)*motion)
	var radius := 41.0+4.0*(1.0-reveal)*motion
	camera.position = Vector3(sin(angle)*radius,16.9+11.5*(1.0-reveal)*motion,cos(angle)*radius)
	var center := Vector3(-11.5,4.35,3.8)*slide+Vector3(0,3.5,2.1)*(1.0-slide)
	camera.look_at(center)
	camera.fov = 48.0 + 5.0*(1.0-slide)
	paint.set_shader_parameter("sweep_z",remap(t,.46,3.62,-29.0,32.0))
	_dust(t)
	_party(t-SETTLE_AT)


func _dust(t: float) -> void:
	var visible_count := 0
	for i in grains.size():
		var a := grains[i]
		var launch := remap(a.z,-29,32,.46,3.62)
		var u := (t-launch)/(1.31+.048*(i%15))
		if u<0 or u>=1:
			continue
		var v := 1.0-u
		var point := a.lerp(TARGET,u*u)
		var angle := i*3.712+TAU*u*1.35
		var swing := sin(PI*u)
		point.y += (9.5+float(i%19)*.74)*swing
		point += Vector3(cos(angle),sin(angle)*.5,sin(angle))*(1.5+4.0*v)*swing
		var turn := Basis(Vector3(0,.6,.8),angle)
		point.y += .14
		var s := (.47+.089*(i%10))*minf(u*9,minf(v*9,1.0))
		cloud.multimesh.set_instance_transform(visible_count,Transform3D(turn.scaled(Vector3.ONE*s),point))
		visible_count += 1
	cloud.multimesh.visible_instance_count = visible_count


func _party(t: float) -> void:
	var count := 0
	for i in confetti.multimesh.instance_count:
		var n := i%6
		var age := t-(i%17)*.062
		if age<0 or age>4:
			continue
		var point: Vector3 = Places.POSITIONS[n]+Vector3.UP*Places.HEIGHTS[n]*.84
		var angle := i*2.39996
		var velocity := Vector3(cos(angle)*5,10.3+(i%13)*.45,sin(angle)*5)
		point += velocity*age + Vector3.DOWN*4.34*age*age
		point.x += sin(age*8.6+angle)*.43
		if point.y<0:
			continue
		var turn := Basis.from_euler(Vector3(age*5.4+angle,age*3.17,i*.938-age*4.9))
		var shrink := clampf(4.0-age,0.0,1.0)
		confetti.multimesh.set_instance_transform(count,Transform3D(turn.scaled(Vector3.ONE*shrink),point))
		count += 1
	confetti.multimesh.visible_instance_count = count


func stop() -> void:
	hide()
	cloud.multimesh.visible_instance_count = 0
	confetti.multimesh.visible_instance_count = 0
	grains.clear()
	if paint:
		paint.set_shader_parameter("sweep_z",-100.0)
