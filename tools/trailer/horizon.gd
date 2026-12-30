## Clean plate for the final button. Use the same camera as the first launch.
extends SceneTree

const Game := preload("res://src/main.gd")
const Ascent := preload("res://src/orbit/ascent.gd")
const LENGTH := 132
const SAMPLES := 10

var game := Game.new()
var camera := Camera3D.new()
var shoot := Ascent.new()
var hand := Node3D.new()
var tool := Game.Vacuum.new()
var args := OS.get_cmdline_user_args()
var proof := args.has("proof")
var vertical := args.has("phone")
var shutter := args.has("shutter")
var samples := SAMPLES if shutter else 1


func _initialize() -> void:
	go.call_deferred()


func go() -> void:
	if args.is_empty() or DirAccess.make_dir_recursive_absolute(args[0])!=OK:
		push_error("Specify an output folder.")
		quit(1)
		return
	game.testing = true
	game.sound.silent = true
	root.add_child(game)
	game.prefs.values[8] = 0 if proof or args.has("draft") else 1
	game.prefs.apply(game,true,false)
	game.set_physics_process(false)
	game.set_process_input(false)
	game.set_process(false)
	game._settle()
	game.player.hide()
	# Put the three headlands behind the aim point to leave a strip
	# of open water on the axis of the reverse dolly.
	for node in game.coast.get_children():
		if node is MeshInstance3D and node.mesh==Game.Coast.Art.mesh("islet"):
			node.position = node.position.rotated(Vector3.UP,.267)*1.87
			node.position.y = -.818
			node.scale *= .78
	game.hud.hide()
	game.stream.hide()
	game.finds.hide()
	game.shop.hide()
	root.add_child(camera)
	shoot.build(game.island,vertical)
	shoot.start(camera,game.coast)
	camera.add_child(hand)
	hand.add_child(tool)
	tool.equip(1,false)
	tool.mascot.fit(0)
	var printed := 0
	var keys := [0,6,12,22,32,41,48,54,60,67,75,82,91,99,106,114,122,127,131]
	# For the 30 Hz camera expose samples 0 to 5. For 60 Hz take two
	# shorter exposures centred at samples 2.5 and 7.5 of the same ten.
	for i in LENGTH*samples:
		var step := (i-2.5)/samples if shutter else float(i)
		var t := step/30.
		shoot.frame(camera,t)
		var go_up := smoothstep(86.,115.,step)
		var running := step>=118
		hand.visible = go_up>0.0
		hand.position = Vector3(.203 if not vertical else .014,-.042-.46*(1.-go_up),0)
		hand.scale = Vector3(.771,.791,1.)
		hand.rotation = Vector3(-.64+.731*go_up,.091+.14*(1.-go_up),-.14*(1.-go_up))
		tool.tick(1./(30.*samples),game.player,running,0.)
		if running and step<122:
			tool.kick = .86
		if proof and not (i/samples) in keys:
			continue
		var file := args[0].path_join("horizon-%04d.png"%i)
		if FileAccess.file_exists(file) and not proof:
			continue
		await process_frame
		await RenderingServer.frame_post_draw
		var pic := root.get_texture().get_image()
		if pic.save_png(file)!=OK:
			push_error("Could not save "+file)
			quit(1)
			return
		if proof or i%(3*samples)==0:
			print(i,"  ",pic.get_size(),"   ",camera.position)
		printed += 1
	shoot.close()
	print("Printed ",printed," horizon frames")
	quit()
