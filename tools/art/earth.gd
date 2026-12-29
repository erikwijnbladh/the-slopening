extends SceneTree
## Pack the output of earth.py as a compressed, linear RGB data resource.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		printerr("Expected the path to the field table from earth.py")
		quit(1)
		return
	var fields := FileAccess.get_file_as_bytes(args[0])
	if fields.size()!=2048*1024*3:
		printerr("Invalid field table")
		quit(1)
		return
	var data := Image.create_from_data(2048,1024,false,Image.FORMAT_RGB8,fields)
	var result := ResourceSaver.save(data,"res://assets/earth.res",ResourceSaver.FLAG_COMPRESS)
	quit(result)
