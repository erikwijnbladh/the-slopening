extends MultiMeshInstance3D
## A single instanced draw for thousands of individually collectible
## star clusters. Every piece has a persistent ID in the catalogue.

const Contract := preload("res://src/orbit/contract.gd")
const Cosmos := Contract.Cosmos
const Field := preload("res://src/orbit/constellation.gd")

var catalogue: Field
var job: Contract
var paint := ShaderMaterial.new()
var clock := 0.
var motion := 1.
var reveal := 1.
var collapse := 0.


func build(contract: Contract, movement := 1.) -> void:
	job = contract
	motion = movement
	clock = 0.
	collapse = 0.
	reveal = 1.
	catalogue = Field.new(job.cosmos)
	paint.shader = preload("res://assets/shaders/stardust.gdshader")
	paint.set_shader_parameter("noise_tex",preload("res://assets/noise.png"))
	paint.set_shader_parameter("distant",job.cosmos.phase==Cosmos.Phase.UNIVERSE)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(-Vector3.ONE*4.,Vector3.ONE*8.)
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_custom_data = true
	cloud.use_colors = true
	cloud.mesh = QuadMesh.new()
	cloud.instance_count = catalogue.points.size()
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 192836
	for i in catalogue.points.size():
		var extent := Vector3.ONE*catalogue.widths[i]
		var at := Transform3D(Basis.from_scale(extent),catalogue.points[i])
		cloud.set_instance_transform(i,at)
		cloud.set_instance_color(i,catalogue.colors[i])
		var params := Color(rnd.randf(),rnd.randf(),rnd.randf(),1.-job.cosmos.taken[i])
		cloud.set_instance_custom_data(i,params)
	multimesh = cloud
	tick(0.)
	show()


func erase(ids: PackedInt32Array) -> void:
	for i in ids:
		multimesh.set_instance_custom_data(i,Color.TRANSPARENT)


func tick(dt: float, mouth := Vector3.ZERO) -> void:
	clock += dt
	quaternion = job.orientation
	paint.set_shader_parameter("time",clock*motion)
	paint.set_shader_parameter("collapse",collapse)
	paint.set_shader_parameter("mouth",mouth)
	paint.set_shader_parameter("reveal",reveal)
