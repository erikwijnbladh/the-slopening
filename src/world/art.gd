extends RefCounted

static var paint: ShaderMaterial
static var _meshes: Dictionary[String, Mesh] = {}


static func mesh(key: String) -> Mesh:
	if not _meshes.has(key):
		var scene: PackedScene = load("res://assets/models/%s.glb" % key)
		var root := scene.instantiate()
		var model: MeshInstance3D = root if root is MeshInstance3D else root.find_children("*","MeshInstance3D",true,false)[0]
		_meshes[key] = model.mesh
		root.free()
	return _meshes[key]


static func material() -> ShaderMaterial:
	if not paint:
		paint = ShaderMaterial.new()
		paint.shader = preload("res://assets/shaders/paint.gdshader")
		paint.set_shader_parameter("noise_tex", preload("res://assets/noise.png"))
	return paint


static func add(parent: Node3D, key: String, at := Vector3.ZERO, yaw := 0.0, size := 1.0) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.name = key
	model.mesh = mesh(key)
	model.material_override = material()
	model.position = at
	model.rotation_degrees.y = yaw
	model.scale = size * Vector3.ONE
	parent.add_child(model)
	return model


static func box(body: StaticBody3D, at: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var shape := CollisionShape3D.new()
	shape.position = at
	shape.rotation_degrees = rot
	var volume := BoxShape3D.new()
	volume.size = size
	shape.shape = volume
	body.add_child(shape)
