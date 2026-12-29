## Bake the three original, fully excavatable sand sculptures. Run with
## godot --headless -s tools/sculptures.gd
extends SceneTree

const Sand := preload("res://src/world/sand.gd")
const Cast := preload("res://src/world/sculpture.gd")
const DEST := "res://assets/sculptures/"
enum Shape { BLOCK, EGG, TOWER, RING }
var grains := PackedByteArray()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(DEST)
	grains.resize(Sand.COUNT)
	for make: Callable in [castle,sundae,duck]:
		grains.fill(0)
		make.call()
		if not bake(make.get_method()):
			quit(1)
			return
	quit()


func bake(key: String) -> bool:
	var cast := Cast.new()
	cast.masks.resize(Sand.PLANE)
	cast.heights.resize(Sand.PLANE)
	for i in Sand.COUNT:
		var w := grains[i]
		if w>=128:
			var col := i%Sand.PLANE
			var y := i/Sand.PLANE-1
			cast.masks[col] |= 1<<y
			cast.heights[col] = y*Sand.STEP
		cast.mass += w
	cast.samples = grains.duplicate()
	var field := cast.pour()
	# Keep the fractional edge samples for smooth curves, discarding
	# any values too far from the surface to be collected by a player.
	cast.mass -= field._crumbs(Vector3i.ZERO,Vector3i(Sand.NX,Sand.NY,Sand.NZ))
	cast.samples = field.density
	field._disconnected()
	if field.fallen_units:
		push_error("%s has %d unsupported grains"%[key,field.fallen_units])
		return false
	field.mark_surface()
	cast.surface = field.dirty.keys()
	print("%s   %.2f m³   %d chunks"%[key,cast.mass*Sand.PER_UNIT,cast.surface.size()])
	return ResourceSaver.save(cast,DEST+key+".res",ResourceSaver.FLAG_COMPRESS)==OK


## Union and difference of simple solids. Each pass visits its own bounding
## box. Distances near the boundary give surface nets a sub-voxel edge.
func stamp(kind: Shape, at: Vector3, extent: Vector3, turn := Basis.IDENTITY, remove := false, arg := 0.0) -> void:
	var box := Transform3D(turn,at)*AABB(-extent,extent*2)
	var lo := Vector3i(((box.position-Sand.ORIGIN)/Sand.STEP).floor()).max(Vector3i.ZERO)
	var hi := Vector3i(((box.end-Sand.ORIGIN)/Sand.STEP).ceil()).min(Vector3i(Sand.NX-2,Sand.NY-2,Sand.NZ-2))
	var local := turn.transposed()
	var delta := local*Vector3.RIGHT*Sand.STEP
	var slim := extent[extent.min_axis_index()]
	for y in range(lo.y,hi.y+1):
		for z in range(lo.z,hi.z+1):
			var base := Sand.OFFSET + z*Sand.ROW + y*Sand.PLANE
			var start := local*(Vector3(0,y,z)*Sand.STEP+Sand.ORIGIN-at)
			for x in range(lo.x,hi.x+1):
				var i := base+x
				if (remove and grains[i]==0) or (not remove and grains[i]==255):
					continue
				var p := start+delta*x
				var d := 0.0
				match kind:
					Shape.BLOCK:
						var edge := extent-p.abs()
						d = edge[edge.min_axis_index()]
					Shape.EGG:
						d = (1.0-(p/extent).length())*slim
					Shape.TOWER:
						var r := lerpf(extent.x,arg,clampf(.5+.5*p.y/extent.y,0,1))
						d = minf(extent.y-absf(p.y),r-Vector2(p.x,p.z).length())
					Shape.RING:
						var ring := Vector2(p.x,p.z).length()-arg
						d = extent.y-Vector2(ring,p.y).length()
				var w := clampi(roundi(127.5+d*157.0/Sand.STEP),0,255)
				grains[i] = mini(grains[i],255-w) if remove else maxi(grains[i],w)


func box(p: Vector3, dimensions: Vector3, yaw := 0.0, hollow := false) -> void:
	stamp(Shape.BLOCK,p,dimensions*.5,Basis(Vector3.UP,yaw),hollow)


func egg(p: Vector3, r: Vector3, angle := 0.0, hollow := false) -> void:
	stamp(Shape.EGG,p,r,Basis(Vector3.FORWARD,angle),hollow)


func tower(p: Vector3, r: float, h: float, top := -1.0) -> void:
	stamp(Shape.TOWER,p+Vector3.UP*h*.5,Vector3(r,h*.5,r),Basis.IDENTITY,false,r if top<0 else top)


func cane(a: Vector3, b: Vector3, radius: float) -> void:
	var turn := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	stamp(Shape.TOWER,(a+b)*.5,Vector3(radius,a.distance_to(b)*.5,radius),turn,false,radius)


func arch(p: Vector3, width: float, height: float, depth: float) -> void:
	box(p+Vector3.UP*height*.46,Vector3(width,height*1.1,depth),0,true)
	stamp(Shape.TOWER,p+Vector3.UP*height,Vector3(width*.5,depth*.5,width*.5),Basis(Vector3.RIGHT,PI*.5),true,width*.5)


func castle() -> void:
	# Two curtain walls with arches and four squat, crenellated towers.
	for side in [-1,1]:
		for i in 2:
			var basis := Basis(Vector3.UP,PI*.5*i)
			var pos := Vector3(0,0,(7.7 if i==0 else 10.1)*side)
			var count := 5 if i==0 else 4
			box(basis*(pos+Vector3.UP*3.1),Vector3(20 if i==0 else 16,6.6,2.1),PI*.5*i)
			box(basis*(pos+Vector3.UP*6.28),Vector3(20 if i==0 else 16,.71,2.59),PI*.5*i)
			for k in range(-count+1,count):
				box(basis*(pos+Vector3(2.38*k,7.04,0)),Vector3(1.34,1.31,1.8),PI*.5*i)
		arch(Vector3(0,0,side*7.7),4.3,2.56,4.0)
		for sx in [-1,1]:
			var foot := Vector3(sx*10.1,0,side*7.7)
			tower(foot-Vector3.UP*.36,3.54,10.48,2.84)
			tower(foot+Vector3.UP*9.39,3.37,1.39)
			tower(foot+Vector3.UP*1.25,3.70,.65)
			for k in 9:
				var a := k*TAU/9
				var crown := Vector3(2.69*sin(a),11.1,2.69*cos(a))
				box(foot+crown,Vector3(1.14,1.39,1.14),a)
			arch(foot+Vector3(0,6.33,2.85*side),1.24,1.66,2.5)
			arch(Vector3(sx*5.15,2.13,side*7.7),1.51,1.47,3.65)
	tower(Vector3(0,-.3,0),5.18,13.8,4.2)
	tower(Vector3(0,12.41,0),4.94,1.45)
	for x in [-2.4,0.0,2.4]:
		arch(Vector3(x,9.17,3.5),1.2,1.88,3.5)
	tower(Vector3(0,13.61,0),5.29,5.75,.28)
	egg(Vector3(0,19.65,0),Vector3.ONE*.72)


func sundae() -> void:
	# A banana boat propped on three feet, with a different topping on
	# each scoop. The wafer sticks and the cherries are sand too.
	for x in [-10,0,10]:
		var foot := Vector3(x,-.25,0)
		tower(foot,4.56,1.48,3.56)
		tower(foot,2.0,3.1,1.38)
		tower(foot+Vector3.UP*2.83,4.26,.9)
	egg(Vector3(0,5.95,0),Vector3(17.7,3.69,6.5))
	for sign_x in [-1,1]:
		egg(Vector3(14.55*sign_x,6.92,0),Vector3(5.5,2.06,5.03),sign_x*-.58)
	for i in 3:
		var center := Vector3((i-1)*10.1,10.1 if i!=1 else 11.74,0)
		egg(center,Vector3(5.6,5.06,5.69))
		for k in 11:
			var a := k*TAU/11+.43*i
			egg(center+Vector3(4.7*sin(a),-1.42+.37*sin(5*a),4.7*cos(a)),Vector3(1.23,1.81,1.23))
		egg(center+Vector3.UP*4.68,Vector3(2.8,1.15,2.73))
		egg(center+Vector3.UP*5.38,Vector3(1.84,.85,1.83))
		egg(center+Vector3.UP*6.78,Vector3.ONE*1.46)
	for sign_x in [-1,1]:
		cane(Vector3(12.1*sign_x,10,-2.16),Vector3(17.3*sign_x,19.93,-3.15),.77)


func duck() -> void:
	# Large rubber duck on a striped swim ring.
	stamp(Shape.RING,Vector3(0,2.1,0),Vector3(15.15,3.12,15.15),Basis.IDENTITY,false,12.03)
	egg(Vector3(0,7.39,-1.23),Vector3(10.43,6.58,12.18))
	egg(Vector3(0,14.31,5.94),Vector3(5.99,5.94,5.78))
	for s in [-1,1]:
		egg(Vector3(9.4*s,7.7,-2.25),Vector3(2.4,3.54,7.6),.21*s)
		egg(Vector3(3.43*s,15.54,10.45),Vector3.ONE*1.17)
	egg(Vector3(0,10.2,-11.72),Vector3(4.25,2.93,4.1))
	egg(Vector3(0,13.0,-13.45),Vector3(2.2,2.36,2.5))
	egg(Vector3(0,12.57,12.04),Vector3(4.26,1.21,3.73))
	egg(Vector3(0,13.61,12.45),Vector3(4.5,1.11,4.1))
