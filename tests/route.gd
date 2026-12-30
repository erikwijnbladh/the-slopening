extends "res://tests/flight.gd"
## Start with $15 at the shack. Use the actual camera, find key and counter
## to work from a clean Earth to the Milky Way. Advance in chunks between
## suction events and skip the wait between each sale and purchase.
var f: Flight
var job: C
var visits := 0
var fits := 0
var seeks := 0


func tick(seconds_to_play: float) -> void:
	f._physics_process(seconds_to_play)


func choose(key: String) -> void:
	var index := f.board.actions.find(key)
	check(index>=0,"Available action "+key)
	if index>=0:
		click(f.board.hitbox(index).get_center())


func trade() -> void:
	check(job.next_upgrade()>0 and job.pay+job.cash>=job.next_upgrade(),"A full bin buys a part")
	var expected := job.cash+job.pay
	act("use")
	check(f.board.page==Page.SHOP and job.cash==expected,"Sell for quoted earnings")
	var before := fits
	for step in 14:
		if job.next_upgrade()<0 or job.cash<job.next_upgrade():
			break
		for i in [0,2,1,3]:
			var cost := job.price(i)
			if cost>0 and cost<=job.cash:
				var prior := job.cash
				choose(str(i))
				check(prior-cost==job.cash,"Correct price")
				fits+=1
				break
	check(fits>before,"Every forced shop visit buys an upgrade")
	visits+=1
	tick(.2)
	act("use")
	check(f.board.page==Page.PLAY,"Close counter")
	tick(.055)


func finish(body: int) -> void:
	check(f.board.page==Page.PLAY and job.final_pull(),"Reached the core")
	tick(.12)
	Input.action_press("vacuum")
	tick(.02)
	Input.action_release("vacuum")
	check(f.board.page==Page.SWALLOW and not f.firing,"Last gulp")
	for i in 114:
		tick(1./30.)
	check(f.board.page==Page.REPORT,"Finished body")
	check(job.times.size()==body+1,"Recorded time")
	check(job.sales>=1 and job.cargo==0 and job.pay==0,"Last haul paid")
	check(job.finished==(body==C.Body.SUN),"Progression after final settlement")
	if not job.finished:
		choose("next")
		tick(.33)
		check(f.board.aimed and f.globe.visible and f.globe.towns.visible,"Arrive at next world")


func clear_body(body: int) -> void:
	var before := job.pulls
	var v := visits
	var n := fits
	var r := seeks
	var moves := 0
	var misses := 0
	var widest := 0
	check(job.body==body and job.removed==0,"New world")
	Input.action_press("vacuum")
	while not job.final_pull():
		if moves>6500 or misses>8 or failures>0:
			check(false,"Stalled on %s at %s%% after %d moves and %d misses"%[
					C.NAMES[body],job.progress()*100.,moves,misses])
			Input.action_release("vacuum")
			return
		moves+=1
		var initial := job.removed
		var shots := job.pulls
		if job.fullness()>=1.:
			Input.action_release("vacuum")
			trade()
			Input.action_press("vacuum")
		if job.pulse()>0 and job.charge>=1 and f.board.aimed and f.shoot(true,true)>0:
			if job.final_pull():
				break
			if job.fullness()>=1.:
				continue
		tick(job.interval()+.002)
		if job.pulls==shots:
			# Restore a clean view with the player's actual find key.
			misses+=1
			Input.action_release("vacuum")
			act("return")
			tick(.224)
			tick(.224)
			seeks+=1
			Input.action_press("vacuum")
		else:
			misses = 0
			widest = maxi(widest,job.removed-initial)
	Input.action_release("vacuum")
	check(job.removed>=C.FINISH and job.removed<=C.TOTAL,"All damage in range")
	check(fits-n==14 and job.next_upgrade()<0,"All parts fitted from actual earnings")
	check(widest>=100,"Final tool has grown")
	print("%s · %d pulls · %d purchases in %d visits · %d seeks · best %d pieces · %.1f minutes at tool speed"%[
			C.NAMES[body],job.pulls-before,fits-n,visits-v,seeks-r,widest,job.stage_time/60.])
	finish(body)


func go() -> void:
	game = Game.new()
	game.testing = true
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process_input(false)
	game.book.bonus = 15
	game.go_home(true)
	game.enter_shop()
	act("ui_accept")
	check(game.book.cash==0 and game.book.has_hose(),"One beach part")
	click(game.shop.origin()+game.shop._launch_button().get_center())
	f = game.flight
	f.set_physics_process(false)
	job = f.job
	act("ui_accept")
	tick(.11)
	check(job.cash==0 and job.removed==0,"Start with a clean ledger")
	for body in C.NAMES.size():
		clear_body(body)
		if failures:
			break
	check(fits==42 and job.finished and "extend" in f.board.actions,"Reached deep space")
	if not failures:
		choose("extend")
		tick(.71)
		check(job.cosmos.live() and f.swarm.visible,"First view of the Milky Way")
		act("pause")
		choose("beach")
		check(game.mode==Game.Mode.BEACH and game.book.cash==0,"Back where we started")
	game.free()
	print("Camera route: ",failures," failures.")
	quit(1 if failures else 0)
