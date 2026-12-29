extends SceneTree

const Sand := preload("res://src/world/sand.gd")
const Net := preload("res://src/world/surface_net.gd")


func _initialize() -> void:
	var start := Time.get_ticks_msec()
	var sand := Sand.new()
	sand.generate()
	var t0 := Time.get_ticks_msec()
	print("Sand: ", sand.full * Sand.PER_UNIT, " m³. Boot ", t0 - start, "ms. Chunks ", sand.dirty.size())
	var faces := 0
	var reversed := 0
	for key in sand.dirty:
		var data := Net.polygonize(key, sand.density, sand.heights)
		if data.is_empty():
			continue
		var idx: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var pos: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		faces += idx.size() / 3
		for i in range(0,idx.size(),3):
			var a := idx[i]
			var b := idx[i+1]
			var c := idx[i+2]
			var normal := (pos[c]-pos[a]).cross(pos[b]-pos[a])
			if normal.dot(ns[a]+ns[b]+ns[c]) < 0:
				reversed += 1
	print(faces," triangles. ", reversed, " reversed. ",Time.get_ticks_msec()-t0,"ms")
	assert(reversed == 0)
	var total := 0
	for radius in [0.36, 0.55, 1.0, 1.8, 3.0]:
		var ins := sand.mass
		var ct := 0
		var dt := Time.get_ticks_usec()
		for a in range(-10, 10):
			sand.dirty.clear()
			var pt := Vector3(a * radius, 6 - radius, 6 - 4 * radius)
			total += sand.scoop(pt,radius)
			assert(sand.scoop(pt,radius)==0)
			ct += sand.dirty.size()
			for key in sand.dirty:
				Net.polygonize(key, sand.density, sand.heights)
		print("Radius ",radius,": ",(ins - sand.mass)*Sand.PER_UNIT/20.0," m³ each, ", ct*0.05, " chunks each, ", (Time.get_ticks_usec()-dt)/20000.0," ms average")
	assert(sand.full-sand.mass == total)
	print("Terrain checks passed")
	quit()
