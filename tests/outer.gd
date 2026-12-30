extends "res://tests/flight.gd"
## Go from the last shot on the Sun through both new stages. Exercise the
## real camera, menus and save file. Only the solar route is set up in advance.

const Cosmos := C.Cosmos
var f: Flight
var j: C
var still := false


func show_frame() -> void:
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw


func sim(frames: int) -> void:
	for i in frames:
		f._physics_process(1./60.)


func choose(key: String) -> void:
	var i := f.board.actions.find(key)
	check(i>=0,"Missing button "+key)
	if i>=0:
		click(f.board.hitbox(i).get_center())


func start_flight() -> void:
	f = game.flight
	f.set_physics_process(false)
	j = f.job
	check(game.mode==Game.Mode.ORBIT and f.camera.current,"Resume in space")


func restore_in_flight() -> void:
	await show_frame()
	var before := j.snapshot()
	var catalogue := f.swarm.catalogue
	var target := catalogue.aim_id
	check(target>=0,"Find an actual galaxy before saving")
	f.pause()
	sim(123)
	check(j.snapshot()==before and "shop" not in f.board.actions,"Timers frozen, no sales")
	choose("title")
	check(game.menu.visible and not game.flight and game.menu._label("continue")=="Resume deep space","Resume label")
	check(game.menu.slot_titles[0]==j.save_label(),"Show space progress on the active slot")
	await open_game()
	act("ui_accept")
	start_flight()
	await show_frame()
	check(j.snapshot()==before and not f.globe.visible and f.swarm.visible,"Exact view and harvest on disk")
	check(f.swarm.catalogue.points==catalogue.points,"Galaxies stay on the same stars")
	# The dummy rendering server discards multimesh instance data.
	# Always exercise picking. Also check the GPU stream in a window.
	if DisplayServer.get_name()!="headless":
		for i in catalogue.points.size():
			var seen := f.swarm.multimesh.get_instance_custom_data(i).a>.5
			if seen==bool(j.cosmos.taken[i]):
				check(false,"Only uncollected points visible after load at "+str(i))
				break
	check(not j.cosmos.taken[target],"Next shot unchanged")
	sim(2)


func harvest(phase: int) -> void:
	var sky := j.cosmos
	check(sky.phase==phase and f.board.page==Page.PLAY and f.swarm.visible,"Playing the new field")
	sim(58)
	act("use")
	check(f.board.page==Page.PLAY and f.board.hint_time>0,"A torn bag has no shop")
	act("journal")
	check(f.board.page==Page.TIPS,"Help covers the new action")
	act("pause")
	act("return")
	Input.action_press("vacuum")
	sim(8)
	check(sky.emptied>0 and not f.debris.debris.is_empty(),"Live stars spiral into the intake")
	if DisplayServer.get_name()!="headless":
		check(f.debris.stars.multimesh.visible_instance_count>0,"Draw light trails at the sight")
		check(f.debris.batch.multimesh.visible_instance_count==0,"No leftover rock")
	sim(31)
	Input.action_release("vacuum")
	sim(3)
	act("jump")
	sim(39)
	check(j.zoom==1. and f.camera.position.z<2,"Zoom into the stars")
	act("return")
	f.shoot(false,false)
	check(f.board.aimed,"Locate always picks a live group")
	var prev := sky.emptied
	f.shoot(true,true)
	check(sky.emptied>prev and j.charge==0.,"Surge clears the sight and needs to recharge")
	act("return")
	f.shoot(false,false)
	if not still:
		await restore_in_flight()
		sky = j.cosmos
	act("return")
	# Skip the delay between ordinary shots while leaving the actual
	# charge, ray tests, removal, payout and brush conditions intact.
	var pulls := 0
	while not sky.ready():
		f.locate()
		f.cooldown = 0.
		var count := f.shoot(true,j.charge>=1.)
		if not count:
			check(false,"Targeting missed at "+str(sky.emptied))
			break
		pulls += 1
		if pulls%7==0:
			sim(15)
		else:
			f.debris.reset()
		if pulls>3600:
			check(false,"Brush failed to widen")
			break
	print("Camera harvested ",sky.emptied," ",Cosmos.NAMES[phase]," groups in ",pulls," more pulls.")
	check(sky.ready() and f.hold_off and not f.sticky,"Release to swallow the rest")
	Input.action_press("vacuum")
	sim(5)
	check(f.board.page==Page.PLAY,"Continuous holds cannot skip the end")
	Input.action_release("vacuum")
	sim(1)
	Input.action_press("vacuum")
	sim(1)
	Input.action_release("vacuum")
	if not still:
		check(f.board.page==Page.SWALLOW and not f.firing,"Last gulp")
		if phase==Cosmos.Phase.UNIVERSE:
			sim(239)
			check(f.grain.visible and f.grain.shades.visible and game.sound.hush,"A single grain remains")
			sim(90)
		else:
			act("ui_accept")
	check(game.storage.read().career.orbit==j.snapshot(),"Save the passage immediately")


func go() -> void:
	still = OS.get_cmdline_user_args().has("still")
	folder = "user://qa-stars-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(folder)!=OK:
		quit(1)
		return
	Storage.directory = folder
	await open_game()
	act("ui_accept")
	game.set_physics_process(false)
	game.book.levels[0] = 1
	game.book.finds[0] = true
	game.book.mascot = 0
	var beach := game.terrain.field.density.duplicate()
	j = game.book.orbit
	j.elapsed = 1101.
	j.entered = true
	for body in 3:
		j.depth.fill(3)
		j.removed = j.TOTAL
		j.stage_time = 448.-body*79
		if body<2:
			j.settle()
	j.ranks = [15,12,9,6]
	if still:
		game.player.bob = 0.
	game.launch()
	start_flight()
	await show_frame()
	f._start_finish()
	sim(224)
	await show_frame()
	check(j.finished and not j.complete() and not f.globe.visible,"Solar jobs done")
	check(f.board.actions==["extend","beach"],"Keep vacuuming after the Sun")
	if not still:
		choose("beach")
		check(game.menu._label("orbit")=="Beyond the Sun","Come back after the Sun")
		game.launch()
		start_flight()
		await show_frame()
		check(f.board.page==Page.REPORT and not f.globe.visible,"Finished Sun stays gone on relaunch")
	choose("extend")
	await harvest(Cosmos.Phase.MILKY_WAY)
	await harvest(Cosmos.Phase.UNIVERSE)
	check(j.complete() and f.board.page==Page.REPORT and game.book.shades,"Universe reward")
	check(not f.swarm.visible and not game.sound.hush,"Back to music")
	choose("again")
	choose("cancel")
	check(f.board.page==Page.REPORT and j.complete(),"Keep report")
	if not still:
		choose("title")
		await open_game()
		act("ui_accept")
		start_flight()
		check(j.complete() and f.board.page==Page.REPORT and game.book.shades,"Completed file reopened")
	await show_frame()
	choose("again")
	choose("reset")
	await show_frame()
	j = game.book.orbit
	check(not j.finished and not j.cosmos.live() and j.body==C.Body.EARTH,"A fresh Earth")
	check(game.book.shades and game.book.mascot==0 and game.book.levels[0]==1,"Keep the shades and purchases")
	sim(305)
	check(f.board.page==Page.PLAY and f.globe.visible and f.globe.towns.visible,"Replay shows towns")
	await show_frame()
	f.pause()
	choose("beach")
	await show_frame()
	check(game.vacuum.mascot.glasses.visible,"Unlocked shades on the original vacuum")
	check(game.terrain.field.density==beach and game.player.camera.current,"Unchanged beach even after reset")
	print("Deep space flight: ",failures," failures.")
	main_cleanup()
