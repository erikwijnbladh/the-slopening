extends RefCounted
## A continuous flight from the desk at the inn to the edge of space. The
## shore is tangent to the new sea at y = -0.446. Keep the existing island
## and its local shadows until the buildings become too small to see.
const Island := preload("res://src/world/island.gd")
const Coast := preload("res://src/world/coast.gd")
const Grid := preload("res://src/orbit/grid.gd")
const Landmarks := preload("res://src/orbit/landmarks.gd")
const PLANET := 12000.
const TIME := 4.4

var paint := ShaderMaterial.new()
var air := Environment.new()
var ground: Island
var water: MeshInstance3D
var saved_sun: Array
var fill: DirectionalLight3D
var fringe := ShaderMaterial.new()
var sea: Material
var map: ImageTexture
var vertical := false
var _headlands: Dictionary[MeshInstance3D,Material] = {}
var _birds: Array[Node3D] = []


func build(home: Island, portrait := false) -> void:
	ground = home
	vertical = portrait
	for part in ground.get_children():
		if part is MeshInstance3D and part.material_override:
			water = part
			break
	var location := Grid.at_degrees(Landmarks.PORT.x,Landmarks.PORT.y)
	var east := Vector3.UP.cross(location).normalized()
	var south := east.cross(location)
	var survey := Grid.MAP.duplicate() as Image
	survey.generate_mipmaps()
	map = ImageTexture.create_from_image(survey)
	paint.shader = preload("res://assets/shaders/stratosphere.gdshader")
	paint.set_shader_parameter("to_map",Basis(east,location,south))
	paint.set_shader_parameter("planet",PLANET)
	paint.set_shader_parameter("noise_tex",Island.NOISE)
	paint.set_shader_parameter("relief",map)
	air.background_mode = Environment.BG_SKY
	air.sky = Sky.new()
	air.sky.radiance_size = Sky.RADIANCE_SIZE_32
	air.sky.sky_material = paint
	air.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("b4d7ff")
	air.ambient_light_energy = .54
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED


func start(camera: Camera3D, coast: Coast = null) -> void:
	if coast:
		var tint := Coast.Art.material().duplicate() as ShaderMaterial
		tint.set_shader_parameter("offshore",true)
		var islet := Coast.Art.mesh("islet")
		for node in coast.get_children():
			if node is MeshInstance3D and node.mesh==islet:
				_headlands[node as MeshInstance3D] = node.material_override
				node.material_override = tint
		for bird in coast.flock:
			if bird.visible:
				_birds.append(bird)
				bird.hide()
	var sun := ground.sun
	saved_sun = [sun.transform,sun.light_energy,sun.light_color,sun.directional_shadow_max_distance,sun.shadow_enabled]
	sun.look_at(Vector3(-.72,-.417,.79))
	sun.light_energy = .38
	sun.light_color = Color("ffdaa4")
	sun.directional_shadow_max_distance = 132.
	sea = water.material_override
	fringe.shader = preload("res://assets/shaders/shallows.gdshader")
	fringe.set_shader_parameter("noise_tex",Island.NOISE)
	water.material_override = fringe
	fill = DirectionalLight3D.new()
	ground.add_child(fill)
	fill.light_color = Color("fff3db")
	fill.light_energy = .123
	fill.look_at(Vector3(.513,-.465,-.651))
	camera.environment = air
	camera.far = 37000.
	camera.make_current()
	frame(camera,0.)


func close() -> void:
	if saved_sun.is_empty():
		return
	var sun := ground.sun
	sun.transform = saved_sun[0]
	sun.light_energy = saved_sun[1]
	sun.light_color = saved_sun[2]
	sun.directional_shadow_max_distance = saved_sun[3]
	sun.shadow_enabled = saved_sun[4]
	water.material_override = sea
	for node in _headlands:
		node.material_override = _headlands[node]
	_headlands.clear()
	for bird in _birds:
		bird.show()
	_birds.clear()
	ground.remove_child(fill)
	fill.free()
	saved_sun.clear()


func frame(camera: Camera3D, seconds: float) -> void:
	# The logarithmic part of the curve keeps the landscape moving at
	# roughly constant screen speed as we gain orders of magnitude.
	var u := clampf(seconds/TIME,.0,1.0)
	var mount := smoothstep(.018,.854,u)
	var lift := .047*u+.953*mount
	var pitch := deg_to_rad(20.+8.5*smoothstep(.04,.44,u)+10.9*smoothstep(.331,.813,u))
	var range_m := 34.2*exp(lift*4.596)
	var arc := -.453+.356*smoothstep(.14,.812,u)+.062*u
	var line := Vector3(sin(arc),0,cos(arc))
	var eye := (line*cos(pitch)+Vector3.UP*sin(pitch))*range_m
	var point := Vector3.UP*(7.63-6.9*smoothstep(.07,.422,u))
	var bank := -2.91+9.1*smoothstep(.112,.64,u)-2.51*smoothstep(.628,1.,u)
	camera.position = eye
	camera.look_at(point)
	camera.rotate_object_local(Vector3.FORWARD,deg_to_rad(bank))
	camera.near = .115
	camera.fov = 44.6+10.92*smoothstep(.044,.633,u)+4.*smoothstep(.505,1.,u)
	var drift := smoothstep(.35,.91,u)
	camera.rotate_object_local(Vector3.RIGHT,deg_to_rad(2.36+drift*3.47))
	if vertical:
		camera.fov += 21.-7.6*mount
		camera.rotate_object_local(Vector3.RIGHT,deg_to_rad(-2.2))
	var pos := Vector3(eye.x,eye.y+.446,eye.z)/PLANET+Vector3.UP
	var light := Vector3(.619,.079,-.865).normalized()
	light.y = .079-.448*smoothstep(.24,.81,u)
	paint.set_shader_parameter("sunlight",light)
	paint.set_shader_parameter("eye",pos)
	paint.set_shader_parameter("clock",seconds)
	fringe.set_shader_parameter("clock",seconds)
	paint.set_shader_parameter("altitude",pos.length()-1.)
	ground.sun.directional_shadow_max_distance = minf(533.,range_m+73.)
	ground.sun.shadow_enabled = saved_sun[4] and range_m<495.
