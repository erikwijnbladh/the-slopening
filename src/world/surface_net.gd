## Surface nets for a bounded piece of the sand volume. This runs on worker
## threads. Only raw packed arrays cross the boundary to the scene and physics.
extends RefCounted

const Sand := preload("res://src/world/sand.gd")
const S := Sand.SIDE
const L := S + 1
const LL := L * L
const ROW := Sand.ROW
const PLANE := Sand.PLANE


static func polygonize(start: Vector3i, density: PackedByteArray, heights: PackedFloat32Array) -> Array:
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var attributes := PackedVector2Array()
	var triangles := PackedInt32Array()
	var cells := PackedInt32Array()
	cells.resize(L * LL)
	var cell := -1
	for y in range(start.y - 1, start.y + S):
		var base := Sand.OFFSET + PLANE * y
		for z in range(start.z - 1, start.z + S):
			var line := base + z * ROW
			for x in range(start.x - 1, start.x + S):
				cell += 1
				var i := line + x
				var a := density[i] - 128
				var b := density[i + 1] - 128
				var c := density[i + ROW] - 128
				var d := density[i + ROW + 1] - 128
				var e := density[i + PLANE] - 128
				var f := density[i + PLANE + 1] - 128
				var g := density[i + PLANE + ROW] - 128
				var h := density[i + PLANE + ROW + 1] - 128
				# Every sign bit equal means the whole cell is inside or outside.
				if (a & b & c & d & e & f & g & h) < 0 or (a | b | c | d | e | f | g | h) >= 0:
					continue
				var v := Vector3.ZERO
				var n := 0
				if (a ^ b) < 0:
					v.x += (a + 0.5) / (a - b)
					n += 1
				if (c ^ d) < 0:
					v += Vector3((c + 0.5) / (c - d), 0, 1)
					n += 1
				if (e ^ f) < 0:
					v += Vector3((e + 0.5) / (e - f), 1, 0)
					n += 1
				if (g ^ h) < 0:
					v += Vector3((g + 0.5) / (g - h), 1, 1)
					n += 1
				if (a ^ c) < 0:
					v.z += (a + 0.5) / (a - c)
					n += 1
				if (b ^ d) < 0:
					v += Vector3(1, 0, (b + 0.5) / (b - d))
					n += 1
				if (e ^ g) < 0:
					v += Vector3(0, 1, (e + 0.5) / (e - g))
					n += 1
				if (f ^ h) < 0:
					v += Vector3(1, 1, (f + 0.5) / (f - h))
					n += 1
				if (a ^ e) < 0:
					v.y += (a + 0.5) / (a - e)
					n += 1
				if (b ^ f) < 0:
					v += Vector3(1, (b + 0.5) / (b - f), 0)
					n += 1
				if (c ^ g) < 0:
					v += Vector3(0, (c + 0.5) / (c - g), 1)
					n += 1
				if (d ^ h) < 0:
					v += Vector3(1, (d + 0.5) / (d - h), 1)
					n += 1
				v /= n
				var fx := v.x
				var fz := v.z
				v = (Vector3(x, y, z) + v) * Sand.STEP + Sand.ORIGIN
				var normal := Vector3(
					a + c + e + g - b - d - f - h,
					a + b + c + d - e - f - g - h,
					a + b + e + f - c - d - g - h).normalized()
				cells[cell] = positions.size()
				positions.push_back(v)
				normals.push_back(normal if normal != Vector3.ZERO else Vector3.UP)
				var col := 1 + x + (z + 1) * ROW
				var depth := lerpf(lerpf(heights[col],heights[col+1],fx),
					lerpf(heights[col+ROW],heights[col+ROW+1],fx),fz) - v.y
				attributes.push_back(Vector2(depth, v.y))
				# Each crossing owns one quad. The one-cell skirt supplies the
				# other three vertices at the negative sides of chunk boundaries.
				if x == start.x - 1 or y == start.y - 1 or z == start.z - 1:
					continue
				if (a ^ b) < 0:
					_face(triangles, cells, cell, LL, L, a >= 0)
				if (a ^ c) < 0:
					_face(triangles, cells, cell, 1, LL, a >= 0)
				if (a ^ e) < 0:
					_face(triangles, cells, cell, L, 1, a >= 0)
	var arrays := []
	if not triangles.is_empty():
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = attributes
		arrays[Mesh.ARRAY_INDEX] = triangles
	return arrays


static func _face(to: PackedInt32Array, cells: PackedInt32Array, i: int, j: int, k: int, outward: bool) -> void:
	var a := cells[i]
	var b := cells[i - (k if outward else j)]
	var c := cells[i - j - k]
	var d := cells[i - (j if outward else k)]
	to.push_back(a)
	to.push_back(b)
	to.push_back(c)
	to.push_back(a)
	to.push_back(c)
	to.push_back(d)
