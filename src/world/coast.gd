extends Node3D
## Landmarks stay rooted on the old island floor as you remove the dune.
const Art := preload("res://src/world/art.gd")
const Gull := preload("res://src/world/gull.gd")
const FLIGHT := [
	[38.5,10.3,6.6,2.38],[36.0,12.5,6.45,2.45],[42.75,8.4,6.6,2.49],
	[29.9,14.2,-6.85,-.68],[31.45,13.4,-7.2,-.53],
	[52.2,5.4,6.4,1.08],[54.1,6.45,6.7,1.16]
]
const PALMS := [
	[3.75,22.72,156,0.86],[8.84,27.28,-8,0.94],[10.11,26.86,108,0.63],
	[-8.75,24.45,98,1.03],[-10.15,25.61,167,0.78],[-4.82,18.86,116,1.21],
	[16.1,18.6,15,0.9],[16.4,16.9,-28,1.12],[-20.6,8.17,14,0.93],
	[-25,12.8,-10,0.82],[-25.4,11.3,-156,0.75],[-26.65,-4.7,66,1.08],
	[-18.5,-15.6,69,1.08],[-17.18,-15.8,166,0.83],[-9.7,-23.4,-128,0.74],
	[2.12,-26.6,-40,1.16],[3.75,-26.65,-161,0.9],[10.56,-24.12,12,1.02],
	[20.3,-15.94,12,0.94],[21,-16.2,-79,0.74],[25.9,-6.76,21,0.91],
	[26.0,7.36,88,0.94],[23.74,9.7,124,1.08],[2.5,12.7,-63,0.92],
	[-17.86,2.52,96,0.72],[-12.6,-8.8,-18,0.93],[11.2,-12,56,1.14]
]
var outer_only := false
var boats: Array[Node3D] = []
var flock: Array[Gull] = []
var elapsed := 0.0
var wind: ShaderMaterial
var short_wind: ShaderMaterial


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 360128
	wind = Art.material().duplicate() as ShaderMaterial
	wind.set_shader_parameter("wind",0.185)
	wind.set_shader_parameter("bend_start",3.9)
	short_wind = Art.material().duplicate() as ShaderMaterial
	short_wind.set_shader_parameter("wind",0.078)
	short_wind.set_shader_parameter("bend_start",0.063)
	var trunks := StaticBody3D.new()
	add_child(trunks)
	for p in PALMS:
		var at := Vector3(p[0],-0.18,p[1])
		if outer_only and at.length_squared()<22.5*22.5:
			continue
		var palm := Art.add(self,"palm",at,p[2],p[3])
		palm.material_override = wind
		palm.lod_bias = .34
		var shape := CollisionShape3D.new()
		var cylinder := CapsuleShape3D.new()
		cylinder.radius = 0.19*p[3]
		cylinder.height = 5.52*p[3]
		shape.shape = cylinder
		shape.position = at + palm.basis * Vector3(0,2.72,0)
		shape.rotation_degrees = Vector3(0,p[2],-6.0)
		trunks.add_child(shape)
		if rng.randf()<0.77:
			_shrub(at.x+0.14,at.z+0.1,rng.randf_range(.8,1.28))
	if not outer_only:
		_shrub(3.88,23.01,1.18)
		_shrub(7.84,27.69,1.20)
		_shrub(2.99,22.62,0.91)
	for i in 117:
		var a := rng.randf()*TAU
		var r := rng.randf_range(26.0,29.3)
		var at := Vector3(r*sin(a),0,r*cos(a))
		if at.z > 22 and at.x>-6 and at.x<11:
			continue
		var g := Art.add(self,"beach_grass",at,rng.randf()*360,rng.randf_range(0.52,1.25))
		g.material_override = short_wind
		g.visibility_range_end = 31.0
		g.visibility_range_end_margin = 3.0
	for i in 51:
		var a := rng.randf()*TAU
		var r := rng.randf_range(31.3,36.1)
		var at := Vector3(r*sin(a),-0.6,r*cos(a))
		if at.z>25 and at.x>-6 and at.x<11:
			continue
		Art.add(self,"reef",at,rng.randf()*360,rng.randf_range(0.31,1.75))
	# High hazy landforms with gaps of open water between them.
	for config in [[0.52,118,0.92],[1.55,144,1.53],[1.92,139,0.73],[2.89,138,1.19],[3.29,182,1.68],[4.51,102,0.67],[5.29,169,1.31]]:
		var loc := Vector3(sin(config[0]),0,cos(config[0]))*float(config[1])
		loc.y = -0.75
		var hill := Art.add(self,"islet",loc,rng.randf()*360,config[2])
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for coord in [Vector3(65,-.50,5),Vector3(-52,-.5,26),Vector3(8,-.52,-61)]:
		var boat := Art.add(self,"sailboat",coord,rng.randf()*120+34,rng.randf_range(.64,.92))
		boat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		boats.append(boat)
	for i in FLIGHT.size():
		var bird := Gull.new()
		add_child(bird)
		bird.build(i,FLIGHT[i])
		flock.append(bird)


func _shrub(x: float, z: float, s: float) -> void:
	var bush := Art.add(self,"hibiscus",Vector3(x,-.02,z),x*46,s)
	bush.material_override = short_wind
	bush.lod_bias = .43


func _process(dt: float) -> void:
	elapsed += dt
	for gull in flock:
		gull.fly(elapsed)
	for i in boats.size():
		var boat := boats[i]
		var phase := elapsed*.86 + i*2.7
		boat.rotation.z = 0.045*sin(phase)
		boat.position.y = -0.53+sin(phase*1.74)*.073
