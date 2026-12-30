extends RefCounted
## Build the dual cells and the geometry from one subdivision. Do not change
## the winding of the starting faces or the visit order. Saves address each
## column by its index in the vertex array, including already emptied cells.

const Grid := preload("res://src/orbit/grid.gd")
const DIVISIONS := 5
const PHI := 1.618033988749895

var grid := Grid.new()
var corners := PackedVector3Array()
var links: Array[Vector3i] = []
var cells: Array[PackedInt32Array] = []
var _edges := {}


func _mid(a: int, b: int) -> int:
	var key := (mini(a,b)<<16) | maxi(a,b)
	if _edges.has(key):
		return _edges[key]
	var id := grid.axes.size()
	grid.axes.push_back((grid.axes[a]+grid.axes[b]).normalized())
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
	corners.push_back((grid.axes[a]+grid.axes[b]+grid.axes[c]).normalized())
	cells[a].push_back(i)
	cells[b].push_back(i)
	cells[c].push_back(i)
	grid.adjacent[a].push_back(b)
	grid.adjacent[b].push_back(c)
	grid.adjacent[c].push_back(a)


func build() -> Grid:
	for p in [Vector3(-1,PHI,0),Vector3(1,PHI,0),Vector3(-1,-PHI,0),Vector3(1,-PHI,0),
			Vector3(0,-1,PHI),Vector3(0,1,PHI),Vector3(0,-1,-PHI),Vector3(0,1,-PHI),
			Vector3(PHI,0,-1),Vector3(PHI,0,1),Vector3(-PHI,0,-1),Vector3(-PHI,0,1)]:
		grid.axes.push_back(p.normalized())
	for i in Grid.COUNT:
		cells.append(PackedInt32Array())
		grid.adjacent.append(PackedInt32Array())
	for f in [[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],
			[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],
			[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],
			[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]]:
		_face(f[0],f[1],f[2],DIVISIONS)
	_edges.clear()
	grid.land.resize(Grid.COUNT)
	for i in Grid.COUNT:
		var axis := grid.axes[i]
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
		var field := Grid.terrain(axis)
		grid.land[i] = 2 if axis.y<-.93 or axis.y>.983 else int(field.r>.5)
	grid.mesh = _geometry()
	return grid


func _geometry() -> ArrayMesh:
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
		var sample := Grid.terrain(point)
		var shore := smoothstep(.49,.54,sample.r)
		peaks.push_back(shore*(.014+.046*sample.g))
	for i in Grid.COUNT:
		var boundary := cells[i]
		var n := boundary.size()
		var first := points.size()
		var loc := Grid.texel(i)
		for j in n:
			var v := boundary[j]
			# Pack the other two columns meeting this corner. The shader
			# collapses each skirt to the lowest adjoining cap.
			var tri := links[v]
			var other := Vector2(tri.x if tri.x!=i else tri.z,tri.y if tri.y!=i else tri.z)
			for level in [1,-1]:
				points.push_back(corners[v])
				axes_out.push_back(grid.axes[i])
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
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.custom_aabb = AABB(-Vector3.ONE*1.1,Vector3.ONE*2.2)
	return mesh
