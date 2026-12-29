## Render the game's store and library art using its meshes and title artwork.
## godot --audio-driver Dummy -s tools/store_art.gd -- /absolute/output/path
## Append a layout name to render just one or more specified panels.
extends SceneTree

const Art := preload("res://src/world/art.gd")
const Island := preload("res://src/world/island.gd")
const Drawing := preload("res://src/ui/drawing.gd")
const FORMATS := {
	"header":Vector2i(920,430),
	"small":Vector2i(462,174),
	"main":Vector2i(1232,706),
	"vertical":Vector2i(748,896),
	"library":Vector2i(600,900),
	"hero":Vector2i(3840,1240),
	"logo":Vector2i(1000,720)
}
var aspect := 1.0
var frame: SubViewport
var lens: Camera3D
var rng := RandomNumberGenerator.new()
var layout := ""


class Title extends Drawing:
	var layout: String

	func _draw() -> void:
		if layout!="logo":
			_glints()
		if layout=="hero":
			return
		var loc := Vector2(.264,.51)
		var width := .455
		match layout:
			"small":
				loc = Vector2(.236,.492)
				width = .409
			"main":
				loc = Vector2(.258,.49)
				width = .466
			"vertical":
				loc = Vector2(.503,.246)
				width = .642
			"library":
				loc = Vector2(.506,.238)
				width = .789
			"logo":
				loc = Vector2(.5,.486)
				width = .838
		var s := width*size.x/487.0
		draw_set_transform(size*loc-Vector2(244,129)*s,deg_to_rad(-6),Vector2.ONE*s)
		logo(layout=="small")

	func _glints() -> void:
		var positions := [Vector2(.476,.674),Vector2(.76,.19),Vector2(.816,.314),Vector2(.568,.934)]
		if layout=="hero":
			positions = [Vector2(.381,.473),Vector2(.492,.25),Vector2(.522,.302),Vector2(.5,.828)]
		elif layout in ["library","vertical"]:
			positions = [Vector2(.146,.791),Vector2(.529,.518),Vector2(.811,.468),Vector2(.853,.889)]
		elif layout=="small":
			positions = [Vector2(.41,.686),Vector2(.714,.194)]
		for i in positions.size():
			var p: Vector2 = positions[i]*size
			var r: float = [.047,.042,.022,.03][i]*size.y
			var points := PackedVector2Array()
			for k in 32:
				var a := k*TAU/32
				points.append(p+r*Vector2(.68*cos(a)**3,sin(a)**3).rotated(.14))
			draw_colored_polygon(points,Color("fffff1ee"))


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0] if args.size() else ProjectSettings.globalize_path("res://dist/art")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_error("Cannot create output directory")
		quit(1)
		return
	for key in FORMATS:
		if args.size()>1 and not args.has(key):
			continue
		layout = key
		rng.seed = 4211
		var extent: Vector2i = FORMATS[key]
		aspect = float(extent.x)/extent.y
		var extra := 1 if layout=="hero" else (4 if layout=="small" else 2)
		frame = SubViewport.new()
		frame.own_world_3d = true
		frame.transparent_bg = layout=="logo"
		frame.msaa_3d = Viewport.MSAA_4X
		frame.size = extent*extra
		frame.oversampling_override = 4 if layout=="logo" else 2
		frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(frame)
		if layout!="logo":
			make_beach()
			key_art()
		var title := Title.new()
		title.layout = layout
		frame.add_child(title)
		for i in 2:
			await RenderingServer.frame_post_draw
		var pic := frame.get_texture().get_image()
		if layout=="logo":
			pic.fix_alpha_edges()
		if extra>1:
			pic.resize(extent.x,extent.y,Image.INTERPOLATE_LANCZOS)
		var out := folder.path_join("%s-%dx%d.png"%[layout,extent.x,extent.y])
		if pic.save_png(out)!=OK:
			push_error("Could not save "+out)
			quit(1)
			return
		print(out)
		frame.free()
	quit()


func make_beach() -> void:
	var island := Island.new()
	frame.add_child(island)
	island.build()
	island.sun.shadow_enabled = false
	island.sun.light_energy = .404
	island.sun.look_at(Vector3(.61,-.87,-.68))
	island.environment.ambient_light_energy = .69
	var rim := DirectionalLight3D.new()
	frame.add_child(rim)
	rim.look_at(Vector3(-.72,-.34,.83))
	rim.light_color = Color("fff5bf")
	rim.light_energy = .21
	lens = Camera3D.new()
	frame.add_child(lens)
	lens.far = 440
	lens.position = Vector3(0,2.46,-24.12)
	lens.fov = 51.0
	lens.rotation_degrees.x = 1 if aspect<1 else -3
	lens.rotation_degrees.z = -4
	var key := DirectionalLight3D.new()
	lens.add_child(key)
	key.rotation_degrees = Vector3(-38,-31,0)
	key.light_energy = .91
	key.light_color = Color("fff7ec")
	key.light_cull_mask = 2
	Art.add(island,"islet",Vector3(87,-1,-119),32,.66)
	Art.add(island,"islet",Vector3(-78,-1,-127),155,.91)
	Art.add(island,"sailboat",Vector3(3.53 if aspect<1 else 18.45,-.45,-52),71,.49 if aspect<1 else .59)
	var edge := 2.71*aspect if aspect>=1 else 2.71*aspect+1.23
	for s in [-1,1]:
		var palm := Art.add(island,"palm",Vector3(s*edge,-.12,-29),44*s,.73)
		palm.rotation_degrees.z = s*11
		Art.add(island,"hibiscus",Vector3(s*edge,0,-28.6),37*s,1.7)
		Art.add(island,"reef",Vector3(s*edge*1.35,-.65,-34),19*s,1.11)


func height_at(distance: float) -> float:
	return distance*2.0*tan(deg_to_rad(lens.fov)*.5)


func at(p: Vector2, d: float) -> Vector3:
	var h := height_at(d)
	return Vector3((p.x-.5)*h*aspect,(.5-p.y)*h,-d)


func prop(key: String, p: Vector2, d: float, height: float, angle: Vector3) -> MeshInstance3D:
	var model := Art.add(lens,key,at(p,d))
	model.rotation_degrees = angle
	model.layers = 2
	var bounds := model.transform*model.get_aabb()
	model.scale = Vector3.ONE*(height*height_at(d)/bounds.size.y)
	return model


func key_art() -> void:
	var vertical := aspect<1
	var hero := layout=="hero"
	var small := layout=="small"
	var bird := Vector2(.632,.368)
	var mouth := Vector2(.757,.595)
	var start := Vector2(.205,1.12)
	var duck_size := .571
	var width := .306
	if hero:
		# Keep both eyes and the bill inside Steam's central 860×380 crop.
		bird = Vector2(.466,.56)
		mouth = Vector2(.558,.55)
		start = Vector2(.276,1.17)
		width = .297
		duck_size = .442
	elif small:
		bird = Vector2(.575,.378)
		mouth = Vector2(.699,.541)
		start = Vector2(.36,1.22)
		width = .352
		duck_size = .620
	elif vertical:
		bird = Vector2(.352,.625)
		mouth = Vector2(.736,.723)
		start = Vector2(-.04,.986)
		width = .213
		duck_size = .334 if layout=="library" else .344
	var d := 2.32
	var mouth_pos := at(mouth,d)
	var tube := Node3D.new()
	lens.add_child(tube)
	var direction := Vector3(-.852,.415,.315).normalized()
	var scale_factor := height_at(d)*width/.212
	tube.basis = Basis.looking_at(direction).scaled(Vector3.ONE*scale_factor)
	tube.position = mouth_pos-direction*.536*scale_factor
	Art.add(tube,"motor_2").layers = 2
	Art.add(tube,"mouth_4").layers = 2
	# The first-person mesh normally faces away from the player. Add a
	# recessed throat for this close-up of the other side of the intake.
	for j in 3:
		var insert := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.radial_segments = 48
		disc.bottom_radius = .068-j*.009
		disc.top_radius = disc.bottom_radius
		disc.height = .002
		var shade := StandardMaterial3D.new()
		shade.albedo_color = [Color("761d21"),Color("3e1b26"),Color("10202e")][j]
		shade.roughness = .86
		disc.material = shade
		insert.mesh = disc
		insert.rotation.x = PI*.5
		insert.position.z = -.515-j*.0023
		tube.add_child(insert)
	var size := .515 if vertical else .78
	prop("find_duck",bird,2.09,duck_size,Vector3(2,-38,-16))
	var finish := mouth_pos + direction*.012
	make_stream(at(start,2.79),finish,width)
	var offset := Vector2(-.16/aspect,.115)
	prop("find_star",mouth+offset,1.89,size*.238,Vector3(59,-27,-34))
	if not small:
		prop("find_shell",Vector2(lerpf(start.x,mouth.x,.49),.834),1.96,size*.214,Vector3(67,-16,-31))
		prop("find_crystal",Vector2(lerpf(start.x,mouth.x,.23),.937),1.87,size*.201,Vector3(14,-2,48))


func make_stream(a: Vector3, b: Vector3, width: float) -> void:
	var count := 1520
	var cloud := MultiMeshInstance3D.new()
	lens.add_child(cloud)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .89
	var sphere := SphereMesh.new()
	sphere.radial_segments = 5
	sphere.rings = 2
	sphere.material = mat
	var grains := MultiMesh.new()
	grains.mesh = sphere
	grains.transform_format = MultiMesh.TRANSFORM_3D
	grains.use_colors = true
	grains.instance_count = count
	var spread := width*2.3
	for i in count:
		var t := rng.randf()
		var angle := rng.randf_range(-.65,.65)+i%4*TAU*.25+8.07*t
		var r := rng.randf_range(.18,1.23)*spread*(.61-.43*t)
		if i%6==0:
			r *= rng.randf_range(.2,2.01)
		var pos := a.lerp(b,t)+Vector3(-.06,.042,-.12)*sin(t*PI)
		pos += Vector3(.35*cos(angle),sin(angle),-.82*cos(angle))*r
		var size := rng.randf_range(.012,.054)*(.83-t*.31)
		if i%11==0:
			size *= 2.23
		var spin := Basis.from_euler(Vector3(rng.randf()*6,rng.randf()*6,rng.randf()*6))
		grains.set_instance_transform(i,Transform3D(spin.scaled(Vector3(size,size*.73,size)*1.45),pos))
		var color := Color("fbcc72").lerp(Color("fff3bc"),rng.randf())*rng.randf_range(.71,1.13)
		color.a = 1
		grains.set_instance_color(i,color)
	cloud.layers = 2
	cloud.multimesh = grains
