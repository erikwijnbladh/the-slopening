extends RefCounted
## The 10,242 vertices of a subdivided icosahedron are the tile centres.
## The dual cells have almost equal areas and no seam or pole singularity.
## Tile IDs are part of the save format. Keep the subdivision order stable.

const DIVISIONS := 5
const COUNT := 10242
const EDGE := 0.037
const ATLAS := 128
const MAP := preload("res://assets/earth.res")
const PHI := 1.618033988749895

var axes := PackedVector3Array()
var corners := PackedVector3Array()
var links: Array[Vector3i] = []
var cells: Array[PackedInt32Array] = []
var adjacent: Array[PackedInt32Array] = []
var land := PackedByteArray()
var _edges := {}
static var _shared: RefCounted


static func shared():
	if not _shared:
		_shared = new()
	return _shared


static func at_degrees(latitude: float, longitude: float) -> Vector3:
	var h := deg_to_rad(latitude)
	var a := deg_to_rad(longitude)
	return Vector3(cos(h)*sin(a),sin(h),cos(h)*cos(a))


static func uv(at: Vector3) -> Vector2:
	return Vector2(.5+atan2(at.x,at.z)/TAU,.5-asin(clampf(at.y,-1,1))/PI)


static func terrain(at: Vector3) -> Color:
	var p := uv(at)
	return MAP.get_pixel(posmod(int(p.x*2048),2048),clampi(int(p.y*1024),0,1023))


func _mid(a: int, b: int) -> int:
	var key := (mini(a,b)<<16) | maxi(a,b)
	if _edges.has(key):
		return _edges[key]
	var id := axes.size()
	axes.push_back((axes[a]+axes[b]).normalized())
	_edges[key] = id
	return id


func _face(a: int, b: int, c: int, steps: int) -> void:
	if steps>0:
		var ab := _mid(a,b)
		var bc := _mid(b,c)
		var ca := _mid(c,a)
		_face(a,ab,ca,steps-1)
		_face(b,bc,ab,steps-1)
		_face(c,ca,bc,steps-1)
		_face(ab,bc,ca,steps-1)
		return
	var i := corners.size()
	links.append(Vector3i(a,b,c))
	corners.push_back((axes[a]+axes[b]+axes[c]).normalized())
	cells[a].push_back(i)
	cells[b].push_back(i)
	cells[c].push_back(i)
	adjacent[a].push_back(b)
	adjacent[b].push_back(c)
	adjacent[c].push_back(a)


func _init() -> void:
	for p in [Vector3(-1,PHI,0),Vector3(1,PHI,0),Vector3(-1,-PHI,0),Vector3(1,-PHI,0),
			Vector3(0,-1,PHI),Vector3(0,1,PHI),Vector3(0,-1,-PHI),Vector3(0,1,-PHI),
			Vector3(PHI,0,-1),Vector3(PHI,0,1),Vector3(-PHI,0,-1),Vector3(-PHI,0,1)]:
		axes.push_back(p.normalized())
	for i in COUNT:
		cells.append(PackedInt32Array())
		adjacent.append(PackedInt32Array())
	for f in [[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],
			[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],
			[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],
			[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]]:
		_face(f[0],f[1],f[2],DIVISIONS)
	_edges.clear()
	land.resize(COUNT)
	for i in COUNT:
		var axis := axes[i]
		var ids := cells[i]
		# Clockwise front faces. Sort once, using insertion sort on 5–6 corners.
		var tangent := (corners[ids[0]]-axis).normalized()
		var bitangent := tangent.cross(axis)
		var angles := PackedFloat32Array()
		for j in ids.size():
			var id := ids[j]
			var edge := corners[id]-axis
			var angle := atan2(edge.dot(bitangent),edge.dot(tangent))
			angles.append(angle)
			var k := j
			while k>0 and angles[k-1]>angle:
				ids[k] = ids[k-1]
				angles[k] = angles[k-1]
				k -= 1
			ids[k] = id
			angles[k] = angle
		cells[i] = ids
		var field := terrain(axis)
		land[i] = 2 if axis.y<-.93 or axis.y>.983 else int(field.r>.5)


func nearest(at: Vector3, start := -1) -> int:
	# Greedy walk on a convex triangulation. Most consecutive pointer
	# positions are on the same tile or one of its six neighbours.
	var best := maxi(start,0)
	var score := axes[best].dot(at)
	if start<0 or score<.8:
		for i in 12:
			var dot := axes[i].dot(at)
			if dot>score:
				score = dot
				best = i
	while true:
		var prev := best
		for i in adjacent[prev]:
			var dot := axes[i].dot(at)
			if dot>score:
				score = dot
				best = i
		if prev==best:
			return best
	return -1


static func texel(id: int) -> Vector2:
	return Vector2((id%ATLAS)+.5,(id/ATLAS)+.5)/float(ATLAS)


var mesh: ArrayMesh


func geometry() -> ArrayMesh:
	if mesh:
		return mesh
	# Each cell has a cap and six skirts. A vertex shader moves the cap
	# and its skirt as a unit using the same single-byte depths as picking.
	var points := PackedVector3Array()
	var axes_out := PackedVector3Array()
	var pixels := PackedVector2Array()
	var profile := PackedVector2Array()
	var heights := PackedColorArray()
	var tris := PackedInt32Array()
	var peaks := PackedFloat32Array()
	for point in corners:
		var sample := terrain(point)
		var shore := smoothstep(.49,.54,sample.r)
		peaks.push_back(shore*(.014+.046*sample.g))
	for i in COUNT:
		var boundary := cells[i]
		var n := boundary.size()
		var first := points.size()
		var loc := texel(i)
		for j in n:
			var v := boundary[j]
			# Pack the other two columns meeting this corner. The shader
			# collapses each skirt to the lowest adjoining cap.
			var tri := links[v]
			var other := Vector2(tri.x if tri.x!=i else tri.z,tri.y if tri.y!=i else tri.z)
			for level in [1,-1]:
				points.push_back(corners[v])
				axes_out.push_back(axes[i])
				pixels.push_back(loc)
				profile.push_back(Vector2(level*(other.x+1.0),other.y))
				heights.push_back(Color(peaks[v]*12.0,0,0))
			var a := first+j*2
			var b := first+((j+1)%n)*2
			if j>0 and j<n-1:
				tris.append(first)
				tris.append(a)
				tris.append(b)
			tris.append(a)
			tris.append(a+1)
			tris.append(b)
			tris.append(b)
			tris.append(a+1)
			tris.append(b+1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = axes_out
	arrays[Mesh.ARRAY_COLOR] = heights
	arrays[Mesh.ARRAY_TEX_UV] = pixels
	arrays[Mesh.ARRAY_TEX_UV2] = profile
	arrays[Mesh.ARRAY_INDEX] = tris
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.custom_aabb = AABB(-Vector3.ONE*1.1,Vector3.ONE*2.2)
	return mesh
