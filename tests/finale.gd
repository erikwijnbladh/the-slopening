## Exercise the same endgame input path with a late-island fixture.
## Use -- skip to check the skippable cutscene, -- still for reduced motion.
extends SceneTree

const Game := preload("res://src/main.gd")
const Receipt := preload("res://src/ui/receipt.gd")
const Storage := preload("res://src/play/storage.gd")
const Sand := preload("res://src/world/sand.gd")
const Career := preload("res://src/play/career.gd")
var game
var failed := 0


func _initialize() -> void:
	call_deferred("go")


func verify(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed += 1


func tap(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)


func go() -> void:
	verify(Career.progress_text(.959999)=="95.9%","A scoop short on the beach")
	verify(Career.progress_text(.959999,2)=="95.99%","A scoop short on the map")
	verify(Career.progress_text(.96,2)=="96.00%","Exactly at the unlock")
	verify(Career.progress_text(.999999)=="99.9%","Still some sand remaining")
	verify(Career.progress_text(1)=="100.0%","All sand gone")
	verify(Career.progress_text(.003428,2)=="0.34%","Early progress")
	verify(Career.progress_text(.00004873,2)=="0.005%","Show a small first sale on the save")
	verify(Career.progress_text(.000003)=="<0.001%","A very small cut still counts")
	verify(Career.progress_text(0.0,2)=="0.00%","Untouched beach")
	game = Game.new()
	game.testing = true
	root.add_child(game)
	await physics_frame
	var field: Sand = game.terrain.field
	var book: Career = game.book
	game.enter_shop()
	game.confirm_finish()
	verify(game.mode==Game.Mode.SHOP and not game.shop.final_available,"Cannot finish early")
	game.resume()
	# Leave a ring of sand at the shore. Account for the whole interior.
	book.add_sand(field.scoop(Vector3(0,4,.1),25.3),2)
	game.go_home()
	tap("use")
	print("Prepared beach at %.2f%% cleared."%(100*field.cleared()))
	verify(game.shop.final_available and field.mass>0,"Final sweep available with sand remaining")
	if failed:
		quit(1)
		return
	var before := book.cash
	tap("ui_accept")
	verify(game.mode==Game.Mode.FINALE and game.receipt.page==Receipt.Page.CONFIRM,"Confirm before clearing the rest")
	tap("ui_cancel")
	verify(not book.finished and field.mass>0 and game.mode==Game.Mode.SHOP,"Can keep digging")
	tap("ui_accept")
	var args := OS.get_cmdline_user_args()
	if args.has("still"):
		game.prefs.values[6] = 0
	tap("ui_accept")
	if not args.has("still"):
		game._final_frame(1.7)
		verify(game.sweep.cloud.multimesh.visible_instance_count>0,"Dust rises from the last patches")
		verify(book.cash==before and not book.finished,"No premature settlement")
		if args.has("skip"):
			tap("pause")
		else:
			game._final_frame(4.5)
			verify(game.sweep.confetti.multimesh.visible_instance_count>0,"Reopening party")
			game._final_frame(3.0)
	verify(game.receipt.page==Receipt.Page.RECEIPT,"Receipt appears")
	verify(book.finished and book.cash>before and book.stamps.size()==6,"Settlement pays for all sites")
	verify(field.mass==0 and field.columns.count(0)==Sand.PLANE and game.terrain.chunks.is_empty(),"No leftover collision or sand")
	verify(book.sold==field.full and book.sell()==0,"Every grain sold exactly once")
	var final_cash := book.cash
	tap("ui_accept")
	for i in 12:
		await physics_frame
	verify(game.mode==Game.Mode.BEACH and game.player.boots==4,"Free flight")
	verify(game.finds.positions.size()==12 and game.finds.shown.has(0),"Unclaimed souvenir accessible")
	var pos: Vector3 = game.finds.positions[0]
	game.player.warp(pos+Vector3(0,-pos.y,1.8),0,-39.55)
	game.aim_and_cut(true,false)
	verify(book.cash==final_cash+6 and book.finds.has(0),"A late souvenir is paid immediately")
	game.go_home()
	tap("use")
	verify(game.receipt.page==Receipt.Page.RECEIPT and game.mode==Game.Mode.FINALE,"Review final receipt")
	tap("ui_cancel")
	verify(book.cash==final_cash+6,"Reviewing the receipt never duplicates income")
	var file := Storage.new("user://finale-test-%d.sav"%Time.get_ticks_usec())
	verify(file.write(book,field,game.player.position,0.0,0.0),"Write finished game")
	var data := file.read()
	verify(not data.is_empty() and data.career.finished and data.career.finds.has(0),"Read finished game")
	if data:
		var duplicate := Sand.new()
		duplicate.generate()
		verify(duplicate.restore(data.volume) and duplicate.cleared()==1.0,"Restore cleared beach")
	DirAccess.remove_absolute(file.path)
	print("Final sweep: ",failed," failures.")
	quit(1 if failed>0 else 0)
