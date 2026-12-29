extends "res://src/ui/drawing.gd"

signal chosen(key: String)
const Career := preload("res://src/play/career.gd")
const Sand := preload("res://src/world/sand.gd")
const Finds := preload("res://src/world/finds.gd")

enum Page { CONFIRM, SWEEP, RECEIPT }
var page := Page.CONFIRM
var book: Career
var field: Sand
var finds: Finds
var is_pad := false
var selected := 0
var can_save := true


func open(menu: int) -> void:
	page = menu
	selected = 0
	show()
	queue_redraw()


func handle(e: InputEvent) -> void:
	var cancel := e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")
	var accept := e.is_action_pressed("ui_accept") or e.is_action_pressed("use")
	if page==Page.SWEEP:
		if cancel or accept or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
			chosen.emit("skip")
		return
	if e is InputEventMouse:
		cancel = cancel or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT)
		for j in (2 if page==Page.CONFIRM else 3):
			if _button(j).has_point(e.position):
				selected = j
				accept = e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	elif e.is_action_pressed("ui_up") or e.is_action_pressed("forward"):
		selected = posmod(selected-1,2 if page==Page.CONFIRM else 3)
	elif e.is_action_pressed("ui_down") or e.is_action_pressed("back"):
		selected = (selected+1)%(2 if page==Page.CONFIRM else 3)
	queue_redraw()
	if cancel:
		chosen.emit("shop" if page==Page.CONFIRM else "explore")
	elif accept:
		if page==Page.CONFIRM:
			chosen.emit("launch" if selected==0 else "shop")
		else:
			chosen.emit(["explore","park","title"][selected])


func _origin() -> Vector2:
	if page==Page.CONFIRM:
		return (size*.5-Vector2(350,265)).round()
	return Vector2(size.x*.069,size.y*.5-393).round()


func _button(i: int) -> Rect2:
	if page==Page.CONFIRM:
		return Rect2(_origin()+Vector2(104,318+i*83),Vector2(492,67))
	return Rect2(_origin()+Vector2(38,578+i*65),Vector2(474,54))


func _draw() -> void:
	if not book:
		return
	if page==Page.SWEEP:
		var text := "Skip"
		var w := measure(text,22)
		var key := "A" if is_pad else "Space"
		var x := size.x-63-w-measure(key,21)
		keycap(Vector2(x,size.y-52),key,CREAM,21)
		words(text,size-Vector2(31,52),22,CREAM,2,TEXT,4)
		return
	var root := _origin()
	var actions: Array
	if page==Page.CONFIRM:
		draw_rect(Rect2(Vector2.ZERO,size),VEIL)
		_confirm(root)
		actions = ["Start final sweep","Keep vacuuming"]
	else:
		_summary(root)
		actions = ["Explore the resort","Sculpture park","Save and exit to title"]
	for i in actions.size():
		var r := _button(i)
		box(Rect2(r.position+Vector2(0,4),r.size),INK,10)
		box(r,GOLD if selected==i else PAPER,10,3)
		words(actions[i],r.get_center(),28,INK,1)


func _confirm(root: Vector2) -> void:
	box(Rect2(root+Vector2(5,10),Vector2(700,530)),SHADOW,21)
	box(Rect2(root,Vector2(700,530)),CREAM,19,5)
	var text := Career.dollars(roundi(field.mass*Sand.PER_UNIT)).substr(1)
	var p := root+Vector2(350,0)
	words("ONE LAST SWEEP",p+Vector2(0,69),51,INK,1,DISPLAY)
	stripe(Rect2(root+Vector2(5,119),Vector2(690,12)))
	words("%s m³ left to sell"%text,p+Vector2(0,175),32,TEAL,1)
	words("Fire up the industrial pump to vacuum the whole",p+Vector2(0,227),25,INK,1)
	words("island. You can still collect missing souvenirs later.",p+Vector2(0,260),25,INK,1)


func _summary(p: Vector2) -> void:
	box(Rect2(p+Vector2(6,11),Vector2(550,786)),SHADOW,18)
	box(Rect2(p,Vector2(550,786)),CREAM,18,4)
	box(Rect2(p+Vector2(4,4),Vector2(542,137)),TEAL,15)
	draw_rect(Rect2(p+Vector2(4,104),Vector2(542,40)),TEAL)
	stripe(Rect2(p+Vector2(4,134),Vector2(542,12)))
	words("DRIFT ISLAND",p+Vector2(275,34),23,PAPER,1,TEXT)
	words("RESORT OPEN!",p+Vector2(275,88),60,GOLD,1,DISPLAY,6,INK)
	var amount := Career.dollars(roundi(book.sold*Sand.PER_UNIT)).substr(1)
	var seconds := int(book.elapsed)
	var rows := [
		["Sand sold",amount+" m³"],
		["Total earnings",Career.dollars(book.earnings())],
		["Biggest sale",Career.dollars(book.best_load)],
		["Hauls sold",str(book.sales)],
		["Souvenirs","%d / %d"%[finds.count_special(),Finds.SPECIAL_COUNT]],
		["Time on the job","%dh %02dm %02ds"%[seconds/3600,(seconds/60)%60,seconds%60]]
	]
	for i in rows.size():
		var y := 174+41*i
		words(rows[i][0],p+Vector2(49,y),25,INK)
		words(rows[i][1],p+Vector2(501,y),26,TEAL,2)
	draw_dashed_line(p+Vector2(41,412),p+Vector2(509,412),INK,2,7)
	words("A NOTE FROM THE FRONT DESK",p+Vector2(275,449),23,RED,1,DISPLAY)
	words("We've finally cancelled the weekly",p+Vector2(275,491),25,INK,1)
	words("delivery of %s m³ of sand."%amount,p+Vector2(275,521),25,INK,1)
	if not can_save:
		words("Save failed. Check your disk and try again.",p+Vector2(275,551),19,RED,1)
