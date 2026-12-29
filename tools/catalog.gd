## Run the Blender catalog target first. Render previews in the same shader
## as the handheld vacuum. Only the resulting PNG is needed by the game.
extends SceneTree

const Art := preload("res://src/world/art.gd")
const Career := preload("res://src/play/career.gd")
const Catalog := preload("res://src/ui/catalog.gd")
const TILE := Catalog.TILE
const SIDES := Catalog.SIDES
const PREFIX := ["mouth","bin","motor_part","boots","surge"]
const ANGLES := [
	Vector3(14,122,-16), Vector3(19,-26,9), Vector3(18,-42,-13),
	Vector3(16,-47,-10), Vector3(17,-26,12)
]


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("The catalog needs a renderer. Run without --headless.")
		quit(1)
		return
	var canvas := SubViewport.new()
	canvas.transparent_bg = true
	canvas.msaa_3d = Viewport.MSAA_4X
	canvas.size = TILE*2
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	for config in [[Vector3(-42,-33,0),1.2],[Vector3(-24,135,0),.66]]:
		var light := DirectionalLight3D.new()
		canvas.add_child(light)
		light.rotation_degrees = config[0]
		light.light_energy = config[1]
	var camera := Camera3D.new()
	canvas.add_child(camera)
	camera.set_orthogonal(2,0.02,50)
	camera.position.z = 16
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff7ec")
	env.ambient_light_energy = .59
	camera.environment = env
	var sheet := Image.create(TILE.x*SIDES,TILE.y*SIDES,false,Image.FORMAT_RGBA8)
	var index := 0
	for part in Career.PARTS.size():
		var first := 0 if part==Career.Part.NOZZLE else 1
		for tier in range(first,Career.COSTS[part].size()+1):
			var holder := Node3D.new()
			canvas.add_child(holder)
			if not assemble(holder,part,tier):
				quit(1)
				return
			for i in 2:
				await RenderingServer.frame_post_draw
			var pic := canvas.get_texture().get_image()
			pic.fix_alpha_edges()
			pic.resize(TILE.x,TILE.y,Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(pic,Rect2i(Vector2i.ZERO,TILE),Catalog.region(part,tier).position)
			holder.free()
			index += 1
	var err := sheet.save_png("res://assets/catalog.png")
	print("Saved %d equipment previews."%index)
	quit(0 if err==OK else 1)


func assemble(holder: Node3D, part: int, tier: int) -> bool:
	var names := ["%s_%d"%[PREFIX[part],tier]]
	if part==Career.Part.NOZZLE:
		names.append("motor_%d"%((tier+1)/2))
	var angle: Vector3 = ANGLES[part]*PI/180
	var pose := Basis(Vector3.BACK,angle.z)*Basis(Vector3.RIGHT,angle.x)*Basis(Vector3.UP,angle.y)
	var bounds := AABB()
	for key in names:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var path := ProjectSettings.globalize_path("res://build/catalog/%s.glb"%key)
		if document.append_from_file(path,state)!=OK:
			printerr("Missing ",path,". Rebuild the Blender catalog.")
			return false
		var stage := document.generate_scene(state)
		holder.add_child(stage)
		var model: MeshInstance3D = stage.find_children("*","MeshInstance3D",true,false)[0]
		model.material_override = Art.material()
		for vertex in model.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			bounds = bounds.expand(pose*vertex)
	var scale := 1.91/maxf(bounds.size.x*TILE.y/TILE.x,bounds.size.y)
	holder.basis = pose.scaled(Vector3.ONE*scale)
	holder.position = -bounds.get_center()*scale
	return true
