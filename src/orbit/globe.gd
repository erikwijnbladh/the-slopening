extends Node3D
## A single cap-and-skirt mesh for every world. A 16 KB texture records
## every cut. No remeshing, world streaming or physics bodies per tile.
const Grid := preload("res://src/orbit/grid.gd")
const Landmarks := preload("res://src/orbit/landmarks.gd")
const Drill := preload("res://src/orbit/drill.gd")
const Contract := preload("res://src/orbit/contract.gd")
const Art := preload("res://src/world/art.gd")
const NOISE := preload("res://assets/noise.png")
const COLORS := [Color("46b2ff"),Color("ffb365"),Color("ff930a")]
const RELICS := ["beach_ball","float","find_duck"]
static var geography: ImageTexture
var atlas := ImageTexture.new()
var paint := ShaderMaterial.new()
var air := ShaderMaterial.new()
var ice := ShaderMaterial.new()
var sky_mat := ShaderMaterial.new()
var ground := MeshInstance3D.new()
var glow := MeshInstance3D.new()
var belt := MeshInstance3D.new()
var prize := MeshInstance3D.new()
var token := Node3D.new()
var ball := Node3D.new()
var towns := Landmarks.new()
var stars := Environment.new()
var job: Contract
var grid: Grid
var time := 0.0
var dissolve := 0.0
var drift := Vector2.ZERO
var movement := 1.0


static func _model(parent: Node3D, model: MeshInstance3D, material: ShaderMaterial) -> void:
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.material_override = material
	parent.add_child(model)


static func _shader(material: ShaderMaterial, shader: Shader) -> void:
	material.shader = shader
	material.set_shader_parameter("noise_tex",NOISE)


func build(contract: Contract) -> void:
	job = contract
	grid = Grid.shared()
	if not geography:
		var mip := Grid.MAP.duplicate() as Image
		mip.generate_mipmaps()
		geography = ImageTexture.create_from_image(mip)
	atlas.set_image(Image.create_empty(Grid.ATLAS,Grid.ATLAS,false,Image.FORMAT_R8))
	_shader(sky_mat,preload("res://assets/shaders/orbit_sky.gdshader"))
	stars.background_mode = Environment.BG_SKY
	stars.sky = Sky.new()
	stars.sky.radiance_size = Sky.RADIANCE_SIZE_32
	stars.sky.sky_material = sky_mat
	stars.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	stars.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	stars.ambient_light_color = Color("accef6")
	stars.ambient_light_energy = .41
	stars.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_shader(paint,preload("res://assets/shaders/planet.gdshader"))
	paint.set_shader_parameter("relief",geography)
	paint.set_shader_parameter("excavation",atlas)
	_shader(air,preload("res://assets/shaders/atmosphere.gdshader"))
	_shader(ice,preload("res://assets/shaders/belt.gdshader"))
	ice.set_shader_parameter("excavation",atlas)
	add_child(ball)
	ball.add_child(towns)
	ground.mesh = grid.geometry()
	_model(ball,ground,paint)
	belt.mesh = _rings()
	_model(ball,belt,ice)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*3.76
	glow.mesh = quad
	glow.extra_cull_margin = 3.0
	_model(self,glow,air)
	add_child(token)
	_shader_for_prize()
	load_job()


func _shader_for_prize() -> void:
	var toy := ShaderMaterial.new()
	_shader(toy,preload("res://assets/shaders/vacuum.gdshader"))
	_model(token,prize,toy)
	# Compressing it like the hand would make it visible through the planet.
	toy.set_shader_parameter("hand",false)


func load_job() -> void:
	dissolve = 0.0
	visible = true
	ground.show()
	towns.populate(job)
	belt.visible = job.body==Contract.Body.SATURN
	paint.set_shader_parameter("body",int(job.body))
	air.set_shader_parameter("horizon",Vector3(COLORS[job.body].r,COLORS[job.body].g,COLORS[job.body].b))
	air.set_shader_parameter("solar",job.body==Contract.Body.SUN)
	glow.show()
	prize.mesh = Art.mesh(RELICS[job.body])
	var bounds := prize.mesh.get_aabb()
	var s := .754/bounds.size[bounds.size.max_axis_index()]
	prize.scale = Vector3.ONE*s
	prize.position = -bounds.get_center()*s
	token.rotation_degrees = Vector3(14,-46,-6)
	token.scale = Vector3.ONE
	token.position = Vector3.ZERO
	refresh()
	tick(0.0)


func refresh() -> void:
	var damage := job.depth.duplicate()
	damage.append_array(job.rings)
	damage.resize(Grid.ATLAS*Grid.ATLAS)
	atlas.update(Image.create_from_data(Grid.ATLAS,Grid.ATLAS,false,Image.FORMAT_R8,damage))
	var fade := 1.0-smoothstep(.15,.915,job.progress())
	air.set_shader_parameter("strength",fade)
	glow.visible = fade>.001


func focus(axis: Vector3, force: float, width: float) -> void:
	paint.set_shader_parameter("focus",axis)
	paint.set_shader_parameter("force",force)
	paint.set_shader_parameter("width",width)


func tick(dt: float) -> void:
	time += dt
	towns.tick(time,movement)
	ball.quaternion = job.orientation
	paint.set_shader_parameter("time",time)
	ice.set_shader_parameter("time",time)
	air.set_shader_parameter("time",time)
	sky_mat.set_shader_parameter("time",time)
	sky_mat.set_shader_parameter("drift",drift)
	paint.set_shader_parameter("disappear",dissolve)
	ice.set_shader_parameter("disappear",dissolve)
	token.rotation = Vector3(.26,-.65,-.17)+Vector3(.084*cos(time),.35*sin(time*.8),.114*sin(time*1.37))*movement
	if job.body==Contract.Body.SATURN:
		token.rotation.x += .68


static func _rings() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Contract.RINGS:
		st.set_uv(Grid.texel(Grid.COUNT+i))
		for pair in [[1.18,1.214],[1.22,1.368],[1.381,1.456],[1.459,1.576],[1.597,1.698],[1.72,1.74]]:
			for j in 3:
				var a := (i+j/3.0)*Drill.RING_ARC
				var b := (i+(j+1)/3.0)*Drill.RING_ARC
				var v := Vector3(sin(a),0,cos(a))
				var w := Vector3(sin(b),0,cos(b))
				st.add_vertex(v*pair[0])
				st.add_vertex(w*pair[0])
				st.add_vertex(v*pair[1])
				st.add_vertex(w*pair[0])
				st.add_vertex(w*pair[1])
				st.add_vertex(v*pair[1])
	st.index()
	return st.commit()
