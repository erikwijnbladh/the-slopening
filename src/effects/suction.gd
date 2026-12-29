extends MultiMeshInstance3D
## Swirling grains follow a curved path from the ACTUAL impact to the moving
## mouth of the tool. They keep travelling for a beat after the trigger lifts.
const Career := preload("res://src/play/career.gd")
const Sand := preload("res://src/world/sand.gd")
const LIMIT := 780
const SANDS := [Color("efc77a"),Color("e99c57"),Color("d87c4b"),Color("915043")]
var rng := RandomNumberGenerator.new()
var grains: Array[Chip] = []


class Chip:
	var start: Vector3
	var axis: Vector3
	var right: Vector3
	var angle: float
	var spin: float
	var orbit: float
	var scale: float
	var age: float
	var speed: float
	var turn: Basis
	var color: Color
	var drop := 0.0
	var fine := false


func _ready() -> void:
	rng.randomize()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var shape := SphereMesh.new()
	shape.radial_segments = 5
	shape.rings = 2
	shape.radius = 0.56
	shape.height = 0.93
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.92
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	shape.material = mat
	multimesh.mesh = shape
	multimesh.instance_count = LIMIT
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-48,-12,-48),Vector3(96,64,96))


func burst(center: Vector3, normal: Vector3, radius: float, depth: float, big: bool) -> void:
	var count := mini(LIMIT-grains.size(),int(89+radius*54) if not big else 390)
	var base: Color = SANDS[Career.grade(depth)]
	var right := normal.cross(Vector3.UP if absf(normal.y)<0.89 else Vector3.FORWARD).normalized()
	for i in count:
		var chip := Chip.new()
		chip.axis = normal
		chip.right = right
		chip.angle = rng.randf_range(0, TAU)
		chip.orbit = sqrt(rng.randf()) * radius
		chip.start = center + normal * rng.randf_range(0.005,0.055)
		chip.spin = rng.randf_range(3.2,6.45)
		chip.scale = rng.randf_range(0.016,0.064) * minf(2.4,sqrt(radius/0.4))
		if i%6==0:
			chip.scale *= 1.65
		chip.age = -rng.randf_range(0.0,0.31)
		chip.speed = rng.randf_range(1.9,3.8) * (0.72 if big else 1.0)
		# Fine grains trace a continuous path into the intake, even as the
		# heavier clods are still breaking off the face of the dune.
		chip.fine = i%3==1
		if chip.fine:
			chip.scale = rng.randf_range(.012,.036)
			chip.speed = rng.randf_range(2.35,6.25)
			chip.age *= 1.43
			chip.orbit *= .51
			chip.spin *= 1.46
		chip.turn = Basis.from_euler(Vector3(rng.randf()*6,rng.randf()*6,rng.randf()*6))
		chip.color = base * rng.randf_range(0.76,1.34)
		chip.color.a = 1.0
		grains.append(chip)


## Large clumps start at the actual disconnected spans, drop under their
## own weight, then get caught in the stream. Bound the work on huge shelves.
func cave_in(field: Sand) -> void:
	var cols := field.fallen.keys()
	var n := mini(172,mini(LIMIT-grains.size(),int(2.6*field.fallen_units/255.0)))
	if cols.is_empty() or n<2:
		return
	for i in n:
		var col: int = cols[rng.randi_range(0,cols.size()-1)]
		var mask := field.fallen[col]
		var y := 0
		while mask and not (mask&1):
			mask >>= 1
			y += 1
		while mask>1 and rng.randf()<.75 and mask&2:
			mask >>= 1
			y += 1
		var g := Chip.new()
		g.axis = Vector3.UP
		g.right = Vector3.RIGHT
		g.start = Sand.ORIGIN+Vector3(col%Sand.ROW-1,y,col/Sand.ROW-1)*Sand.STEP
		g.angle = rng.randf_range(0,TAU)
		g.orbit = rng.randf_range(.02,.24)
		g.spin = rng.randf_range(1.6,4.7)
		g.scale = rng.randf_range(.074,.262)
		g.age = -rng.randf_range(0,.14)
		g.speed = rng.randf_range(1.05,1.86)
		g.turn = Basis.from_euler(Vector3(g.angle,g.spin,g.age))
		g.drop = minf(g.start.y*.72,rng.randf_range(.6,2.4))
		g.color = SANDS[Career.grade(field.initial_height(g.start)-g.start.y)]
		grains.append(g)


func tick(dt: float, destination: Vector3) -> void:
	var index := 0
	for i in range(grains.size()-1,-1,-1):
		var g := grains[i]
		g.age += dt*g.speed
		var t := g.age
		if t>=1:
			grains.remove_at(i)
			continue
		if t<0:
			continue
		var u := 1.0-t
		var a := g.angle + g.spin*t*t
		var offset := g.right*cos(a) + g.axis.cross(g.right)*sin(a)
		var travel := t*t*t if g.drop>0.0 else t*(.26+.74*t)
		var distance := g.start.distance_to(destination)
		if g.fine:
			# Spend more of each short flight near the nozzle. Otherwise
			# perspective bunches every visible grain at the impact point.
			travel = t/(t+u/(1.0+.78*distance))
		var point := g.start.lerp(destination,travel)
		point += offset * g.orbit * (1.0-travel if g.fine else u)
		if g.drop>0.0:
			point.y -= minf(g.drop,4.9*t*t)*smoothstep(0,.44,u)
		elif g.fine:
			point += (g.axis*.11+Vector3.UP*.17)*sin(travel*PI)*minf(1.0,distance*.36)
		else:
			point += (g.axis*.31 + Vector3.UP*.43) * sin(t*PI) * minf(1.4,distance*.34)
		var scale_factor := g.scale * minf(1.0, u*(6.4 if g.fine else 3.2))
		var turn := g.turn.rotated(g.axis, t*g.spin*2.5).scaled(Vector3.ONE*scale_factor)
		multimesh.set_instance_transform(index,Transform3D(turn,point))
		multimesh.set_instance_color(index,g.color)
		index += 1
	multimesh.visible_instance_count = index
