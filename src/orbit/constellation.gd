extends RefCounted
## The 3D catalogue drives both the renderer and the sight. Each record
## has a stable index so a save needs one byte per group of stars.

const Cosmos := preload("res://src/orbit/cosmos.gd")
const N := 8
const SIDE := .34
const MID := N*SIDE*.5
const PAD := SIDE*.867
const BUCKETS := 9
const CLUSTER_HIT := .152
const SPIRAL_HIT := .326
const CORE := 1268
const PALETTE := [
	Color("fff0b5"),Color("fcab76"),Color("76b2ff"),Color("fa87c8"),
	Color("aa91ff"),Color("61e6ed"),Color("ff8b79"),Color("f9fcff")
]

var sky: Cosmos
var points := PackedVector3Array()
var colors := PackedColorArray()
var widths := PackedFloat32Array()
var radii := PackedFloat32Array()
var _max_radius := 0.
var groups: Array[PackedInt32Array] = []
var centers := PackedVector3Array()
var swath: Array[PackedInt32Array] = []
var rake := PackedInt32Array()
var cells := PackedInt32Array()
var aim_id := -1
var width := 0.
var _rng := RandomNumberGenerator.new()


func _init(data: Cosmos) -> void:
	sky = data
	if not sky.live():
		return
	_rng.seed = 187203 + sky.phase
	for i in BUCKETS:
		swath.append(PackedInt32Array())
	for z in N:
		for y in N:
			for x in N:
				centers.append((Vector3(x,y,z)+Vector3.ONE*.5)*SIDE-Vector3.ONE*MID)
				groups.append(PackedInt32Array())
	if sky.phase==Cosmos.Phase.MILKY_WAY:
		_galaxy()
	else:
		_universe()
	for i in groups.size():
		if not groups[i].is_empty():
			cells.append(i)


func _normal() -> float:
	# Bounded scatter. Keep outliers in the playing field.
	return _rng.randf()+_rng.randf()+_rng.randf()-1.5


func _point(pos: Vector3, color: Color, size: float) -> void:
	var p := pos.limit_length(1.224)
	var block := Vector3i((p+Vector3.ONE*MID)/SIDE)
	groups[block.x+N*(block.y+N*block.z)].append(points.size())
	points.append(p)
	colors.append(color)
	widths.append(size)
	# Include the bright arms of the larger spirals in the brush.
	var radius := size*(SPIRAL_HIT if sky.phase==Cosmos.Phase.UNIVERSE else CLUSTER_HIT)
	radii.append(radius)
	_max_radius = maxf(_max_radius,radius)


func _galaxy() -> void:
	# A barred spiral. Old amber stars are thickest near the middle.
	# New blue associations follow the leading edges of the arms.
	for i in CORE:
		var r := .33*pow(_rng.randf(),1.09)
		var a := _rng.randf()*TAU
		var point := Vector3(cos(a)*r,sin(a)*r*.48,_normal()*(.126-r*.18))
		var color: Color = PALETTE[0].lerp(PALETTE[1],_rng.randf()*.7+r)
		_point(point,color,_rng.randf_range(.036,.101))
	for i in range(CORE,sky.taken.size()):
		# Two main arms and two shorter, more broken arms. Correlated
		# clumps leave lanes in the dust instead of a uniform spiral.
		var r := .121+pow(_rng.randf(),.872)*.972
		var arm := i%6
		var a := PI*(i%2)+3.42*log(.962+r*4.05)-1.44
		if arm>=4:
			a += 1.53
			r *= .82
		var spur := .103*sin(19.*r+arm)+.063*sin(34.*r+arm*2.)
		var loose := _rng.randf()<.217
		var offset := _normal()*(.87 if loose else .228)+spur
		a += offset
		r += _normal()*.064
		var thick := .056 if loose else .029
		var point := Vector3(cos(a)*r,sin(a)*r,_normal()*thick+.013*sin(9.*r+a))
		var color: Color = PALETTE[2]
		var band := _rng.randf()+.27*cos(22.*r+arm)+.18*offset
		if band<.046:
			color = PALETTE[3]
		elif band<.28:
			color = PALETTE[4]
		elif band>.944:
			color = PALETTE[5]
		if loose and _rng.randf()<.62:
			color = PALETTE[1]
		color = color.lerp(PALETTE[0],.84*(1.-smoothstep(.15,.55,r)))
		_point(point,color,_rng.randf_range(.041,.122)*(.766 if loose else 1.))


func _universe() -> void:
	# Sweeping chains of blue and orange galaxy groups span the voids.
	var nodes := PackedVector3Array([Vector3.ZERO])
	for j in 59:
		var a := _rng.randf_range(0,TAU)
		var z := _rng.randf_range(-.92,.92)
		var s := sqrt(1.-z*z)
		var radius := .39+.73*sqrt(_rng.randf())
		nodes.append(Vector3(cos(a)*s,sin(a)*s,z)*radius)
	var links: Array[PackedInt32Array] = []
	for p in nodes:
		var index := PackedInt32Array()
		for j in nodes.size():
			var d := p.distance_to(nodes[j])
			if d<.78 and d>.01:
				index.append(j)
		if index.is_empty():
			index.append(0)
		links.append(index)
	for i in sky.taken.size():
		var a := i%nodes.size()
		var neighbor := links[a]
		var b := neighbor[_rng.randi_range(0,neighbor.size()-1)]
		var blend := pow(_rng.randf(),1.93)
		var scatter := Vector3(_normal(),_normal(),_normal())*_rng.randf_range(.043,.266)
		var p := nodes[a].lerp(nodes[b],blend)+scatter
		var color: Color = PALETTE[_rng.randi_range(0,PALETTE.size()-1)]
		if _rng.randf()<.37:
			color = PALETTE[a%PALETTE.size()]
		var width := .028+.119*pow(_rng.randf(),4.3)
		if i%173==0:
			width = .245 + .08*absf(p.x)
		_point(p,color,width)


func next_target(eye: Vector3, line: Vector3) -> int:
	# Snap to the closest occupied group on the screen. Return a 3D
	# target rather than rotating a distant galaxy behind the nozzle.
	var best := INF
	var id := -1
	for i in points.size():
		if sky.taken[i]:
			continue
		var v := points[i]-eye
		var d := v.dot(line)
		if d<=0:
			continue
		var score := (v-line*d).length_squared()/(d*d)
		if score<best:
			id = i
			best = score
	return id


func aim(eye: Vector3, line: Vector3, burst := false) -> bool:
	# Intersect the actual sight line with a broad phase grid, then sort
	# hits into narrow annuli. A full brush takes the nearest stars first.
	rake.clear()
	aim_id = -1
	for bucket in swath:
		bucket.clear()
	width = Cosmos.OPENING[sky.grade]*(Cosmos.BURST if burst else 1.)
	var best := INF
	var bound := (width+PAD+_max_radius)*(width+PAD+_max_radius)
	for k in cells:
		var center := centers[k]-eye
		var reach := center.dot(line)
		if reach<=0. or (center-line*reach).length_squared()>bound:
			continue
		for i in groups[k]:
			if sky.taken[i]:
				continue
			var offset := points[i]-eye
			var d := offset.dot(line)
			if d<=0.:
				continue
			var d2 := (offset-line*d).length_squared()
			var radius := width+radii[i]
			if d2>=radius*radius:
				continue
			if d2<best:
				best = d2
				aim_id = i
			var slot := mini(BUCKETS-1,int(BUCKETS*d2/(radius*radius)))
			swath[slot].append(i)
	if aim_id<0:
		return false
	var cap: int = Cosmos.LOAD[sky.grade]*(6 if burst else 1)
	for bucket in swath:
		for id in bucket:
			rake.append(id)
			if rake.size()==cap:
				if not rake.has(aim_id):
					rake[-1] = aim_id
				return true
	return true


func pull() -> int:
	return sky.collect(rake)
