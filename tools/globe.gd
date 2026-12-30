extends SceneTree
## After regenerating assets/earth.res, bake the corresponding terrain with
## godot --headless -s tools/globe.gd

const Surface := preload("res://tools/art/surface.gd")
const Grid := Surface.Grid


func _initialize() -> void:
	var grid := Surface.new().build()
	if grid.axes.size()!=Grid.COUNT or grid.mesh.surface_get_array_len(0)!=122880:
		push_error("Unexpected planet subdivision. Check the tile index before replacing the mesh.")
		quit(1)
		return
	var result := ResourceSaver.save(grid,Grid.PATH,ResourceSaver.FLAG_COMPRESS)
	if result==OK:
		print("Baked %d tiles to %s"%[Grid.COUNT,Grid.PATH])
	quit(result)
