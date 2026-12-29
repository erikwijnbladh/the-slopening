extends SceneTree

const Grid := preload("res://src/orbit/grid.gd")


func _initialize() -> void:
	var start := Time.get_ticks_msec()
	var grid: Grid = Grid.shared()
	print("Grid built in %dms"%(Time.get_ticks_msec()-start))
	assert(grid.axes.size()==Grid.COUNT and grid.corners.size()==20480)
	var water := 0
	var pentagons := 0
	for i in Grid.COUNT:
		if grid.land[i]==0:
			water += 1
		var cell := grid.cells[i]
		if cell.size()==5:
			pentagons += 1
		else:
			assert(cell.size()==6)
		assert(cell.size()==grid.adjacent[i].size())
		assert(grid.nearest(grid.axes[i],Grid.COUNT-i-1)==i)
		var at := grid.axes[i]
		for j in cell.size():
			var a := grid.corners[cell[j-1]]-at
			var b := grid.corners[cell[j]]-at
			assert(a.cross(b).dot(at)<0)
			var id := grid.adjacent[i][j]
			assert(i in grid.adjacent[id])
			assert(at.distance_to(grid.axes[id])<.045)
			assert(grid.nearest(at.lerp(grid.axes[id],.64),i)==id)
	assert(pentagons==12 and water>6800 and water<7400)
	for lat_lon in [[51,.5,1],[-20,134,1],[-18,-135,0],[30,-28,0],[26,36,1],[-89,31,2]]:
		var id := grid.nearest(Grid.at_degrees(lat_lon[0],lat_lon[1]))
		assert(grid.land[id]==lat_lon[2])
	start = Time.get_ticks_msec()
	var mesh := grid.geometry()
	assert(mesh.surface_get_array_len(0)==122880)
	print("Mesh built in %dms"%(Time.get_ticks_msec()-start))
	print("Globe topology verified for %d cells including %d at sea."%[Grid.COUNT,water])
	quit()
