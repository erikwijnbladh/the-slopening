extends RefCounted
## Analytic picking against the changing shells. Local positions use
## planetary radii. One pull takes at most one layer from any column.

const Grid := preload("res://src/orbit/grid.gd")
const Contract := preload("res://src/orbit/contract.gd")
const RING_IN := 1.18
const RING_OUT := 1.74
const RING_MID := (RING_IN+RING_OUT)*.5
const RING_ARC := TAU/Contract.RINGS
const NONE := -1

var job: Contract
var grid: Grid
var target := NONE
var ring := NONE
var point := Vector3.ZERO
var rake := PackedInt32Array()
var belts := PackedInt32Array()
var _visited := PackedInt32Array()
var _stroke := 0
var _seed := 0


func _init(contract: Contract) -> void:
	job = contract
	grid = Grid.shared()
	_visited.resize(Grid.COUNT)


static func ring_at(id: int) -> Vector3:
	var a := RING_ARC*(id+.5)
	return Vector3(sin(a),0,cos(a))*RING_MID


static func _entry(origin: Vector3, dir: Vector3, radius: float) -> float:
	var b := -origin.dot(dir)
	var d := radius*radius-(origin+dir*b).length_squared()
	if d<0 or b<0:
		return -1
	return b-sqrt(d)


func aim(origin: Vector3, dir: Vector3) -> bool:
	target = NONE
	ring = NONE
	point = Vector3.ZERO
	var belt := INF
	var section := NONE
	if job.body==Contract.Body.SATURN and absf(dir.y)>.0001:
		var t := -origin.y/dir.y
		var disc := origin+dir*t
		if t>0 and disc.length()>=RING_IN and disc.length()<=RING_OUT:
			section = posmod(floori(atan2(disc.x,disc.z)/RING_ARC),Contract.RINGS)
			if not job.rings[section]:
				belt = t
	var closest := NONE
	for layer in Contract.STRATA:
		var t := _entry(origin,dir,Contract.RADII[layer])
		if t<0:
			break
		if belt<t:
			break
		var axis := (origin+dir*t).normalized()
		_seed = grid.nearest(axis,_seed)
		if layer==0:
			closest = _seed
		if job.depth[_seed]<=layer:
			target = _seed
			point = axis*float(Contract.RADII[job.depth[target]])
			return true
	if belt<INF:
		ring = section
		point = origin+dir*belt
		return true
	# On the core or an exposed wall, let the brush catch the rim.
	if closest!=NONE:
		# Enough adjacent cells to fill the first bin in one satisfying
		# hold. A large nozzle can keep paring back a local bank of material.
		target = _rim(closest,clampf(job.radius()*1.56,.075,.34))
		if target!=NONE:
			point = grid.axes[target]*float(Contract.RADII[job.depth[target]])
	return target!=NONE


func pick_limit(origin: Vector3, dir: Vector3) -> float:
	if target!=NONE or ring!=NONE:
		return origin.distance_to(point)+.012
	var core := _entry(origin,dir,Contract.RADII.back())
	return core if core>=0 else INF


func tag(id: int) -> void:
	ring = NONE
	target = id
	point = grid.axes[id]


func _rim(start: int, radius: float) -> int:
	_stroke += 1
	var queue := PackedInt32Array([start])
	_visited[start] = _stroke
	var cursor := 0
	var axis := grid.axes[start]
	var best := NONE
	var furthest := radius*radius
	while cursor<queue.size():
		var id := queue[cursor]
		cursor += 1
		var d := axis.distance_squared_to(grid.axes[id])
		if d>furthest:
			continue
		if job.depth[id]<Contract.STRATA:
			furthest = d
			best = id
		else:
			_expand(id,queue)
	return best


func _expand(id: int, queue: PackedInt32Array) -> void:
	for n in grid.adjacent[id]:
		if _visited[n]!=_stroke:
			_visited[n] = _stroke
			queue.push_back(n)


func material(id: int) -> int:
	var layer := job.depth[id]
	if layer:
		return layer+2
	if job.body==Contract.Body.EARTH:
		return grid.land[id]
	if job.body==Contract.Body.SATURN:
		var lat := absf(grid.axes[id].y)
		return 2 if lat>.91 else int(sin(lat*31.4)>.29)
	return 2 if is_flare(id) else int(sin(grid.axes[id].x*11+grid.axes[id].y*7)>.67)


static func is_flare(id: int) -> bool:
	return (id*71+29)%139<5


func pull(surge: bool) -> int:
	rake.clear()
	belts.clear()
	if job.finished or job.final_pull() or job.fullness()>=1.0:
		return 0
	if surge and job.pulse()==0:
		return 0
	var start := job.pay
	var width := job.radius()*(job.pulse() if surge else 1.0)
	if ring!=NONE:
		var spread := maxi(0,roundi(width*1.35/RING_ARC))
		for j in range(-spread,spread+1):
			var id := posmod(ring+j,Contract.RINGS)
			if job.take_ring(id):
				belts.append(id)
	elif target!=NONE:
		var axis := grid.axes[target]
		var threshold := width*width
		var queue := PackedInt32Array([target])
		_stroke += 1
		_visited[target] = _stroke
		var cursor := 0
		while cursor<queue.size():
			var id := queue[cursor]
			cursor += 1
			if grid.axes[id].distance_squared_to(axis)>threshold:
				continue
			_expand(id,queue)
			var kind := material(id)
			if job.take_tile(id,2 if kind==1 else (3 if kind==2 else 1)):
				rake.append(id)
	if job.pay>start:
		job.pulls += 1
	return job.pay-start


func next_target(facing: Vector3) -> int:
	# Weighted towards untouched surface. Once an area is worked out,
	# help players find another patch even if it's on the far side.
	var best := NONE
	var score := -INF
	for i in Grid.COUNT:
		if job.depth[i]==Contract.STRATA:
			continue
		var value := facing.dot(grid.axes[i])-.12*job.depth[i]
		if value>score:
			best = i
			score = value
	return best
