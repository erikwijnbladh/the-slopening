extends Node3D
## The permanent island floor, the surf and the daylight rig.

const SUN_DIR := Vector3(-0.865, 0.72, 0.275)
const NOISE := preload("res://assets/noise.png")
var environment := Environment.new()
var sun := DirectionalLight3D.new()


func build() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://assets/shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise_tex", NOISE)
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment.sky.sky_material = sky_mat
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("accef6")
	environment.ambient_light_energy = 0.48
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.fog_enabled = true
	environment.fog_light_color = Color("c9e6ef")
	environment.fog_density = 0.0031
	environment.fog_sky_affect = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure = 1.0
	var sky_node := WorldEnvironment.new()
	sky_node.environment = environment
	add_child(sky_node)
	sun.light_color = Color("fff0df")
	sun.light_energy = 0.214
	sun.shadow_enabled = true
	sun.shadow_bias = 0.036
	sun.shadow_normal_bias = 1.1
	sun.directional_shadow_max_distance = 43.0
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_split_1 = 0.082
	sun.directional_shadow_split_2 = 0.24
	sun.directional_shadow_split_3 = 0.55
	add_child(sun)
	sun.look_at(-SUN_DIR)
	_make_bed()
	_make_water()


func _make_bed() -> void:
	var bed := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/bed.gdshader")
	mat.set_shader_parameter("noise_tex", NOISE)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	const SEG := 192
	var prev := PackedVector3Array()
	for ring in range(5):
		var cur := PackedVector3Array()
		for i in SEG:
			var a := i * TAU / SEG
			var edge := 30.75 + 0.48 * sin(a * 7) + 0.32 * sin(a * 12)
			var r: float = [0.0, edge - 1.6, edge - 0.48, edge + 0.5, edge + 4.0][ring]
			var y: float = [0.0, 0.0, -0.15, -0.8, -3.2][ring]
			cur.push_back(Vector3(r * cos(a), y, r * sin(a)))
		if ring:
			for i in SEG:
				var j := (i + 1) % SEG
				st.add_vertex(prev[i])
				st.add_vertex(cur[i])
				st.add_vertex(cur[j])
				if ring > 1:
					st.add_vertex(prev[i])
					st.add_vertex(cur[j])
					st.add_vertex(prev[j])
		prev = cur
	st.index()
	st.generate_normals()
	bed.mesh = st.commit()
	add_child(bed)
	bed.create_trimesh_collision()


func _make_water() -> void:
	var sea := MeshInstance3D.new()
	# Put vertices in the breaking waves near the player. A handful of
	# much wider rings reach the horizon. The bed covers the inner edge.
	const SEG := 192
	const RADII := [26,28,29,29.5,30,30.5,31,31.5,32,32.5,33,33.5,34,34.5,
		35,35.5,36,37,38,40,43,47,52,59,68,81,98,120,150,192,250,345]
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for ring in RADII.size():
		for i in SEG:
			var a := i*TAU/SEG
			vertices.append(Vector3(cos(a),0,sin(a))*RADII[ring])
			if ring:
				var p := ring*SEG+i
				var next := ring*SEG+(i+1)%SEG
				indices.append_array(PackedInt32Array([p-SEG,p,next,p-SEG,next,next-SEG]))
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = vertices
	buffers[Mesh.ARRAY_INDEX] = indices
	var ocean := ArrayMesh.new()
	ocean.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
	sea.mesh = ocean
	sea.position.y = -0.446
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/ocean.gdshader")
	mat.set_shader_parameter("noise_tex", NOISE)
	sea.material_override = mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
