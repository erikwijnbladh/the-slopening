## Rebuild the stamp sheet from the actual in-game mesh library.
## Run with a GPU and godot --audio-driver Dummy -s tools/icons.gd
extends SceneTree

const Art := preload("res://src/world/art.gd")
const Finds := preload("res://src/world/finds.gd")
const ANGLES := [
	Vector3(14,-36,-12),Vector3(63,32,7),Vector3(78,10,26),Vector3(16,23,-11),
	Vector3(13,-18,12),Vector3(11,-15,-24),Vector3(6,23,26),Vector3(12,-5,-11),
	Vector3(49,-17,-11),Vector3(24,18,3),Vector3(7,24,17),Vector3(18,-12,6)
]


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	var canvas := SubViewport.new()
	canvas.transparent_bg = true
	canvas.msaa_3d = Viewport.MSAA_4X
	canvas.size = Vector2i(1280,960)
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	var light := DirectionalLight3D.new()
	canvas.add_child(light)
	light.rotation_degrees = Vector3(-42,-33,0)
	light.light_energy = 1.16
	var camera := Camera3D.new()
	canvas.add_child(camera)
	camera.set_orthogonal(3,0.02,50)
	camera.position.z = 16
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff7ec")
	env.ambient_light_energy = .66
	camera.environment = env
	var holder := Node3D.new()
	canvas.add_child(holder)
	for i in Finds.SPECIAL_COUNT:
		var obj := Art.add(holder,"find_"+Finds.MODELS[i])
		obj.rotation_degrees = ANGLES[i]
		var bounds := obj.transform*obj.get_aabb()
		var s := .95/maxf(bounds.size.x,bounds.size.y)
		obj.scale = Vector3.ONE*s
		obj.position = Vector3(-1.5+i%4,1-i/4,0)-s*bounds.get_center()
	for i in 2:
		await RenderingServer.frame_post_draw
	var sheet := canvas.get_texture().get_image()
	sheet.fix_alpha_edges()
	sheet.resize(768,576,Image.INTERPOLATE_LANCZOS)
	var err := sheet.save_png("res://assets/souvenirs.png")
	quit(0 if err==OK else 1)
