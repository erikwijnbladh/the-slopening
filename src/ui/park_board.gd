extends "res://src/ui/drawing.gd"

signal chosen(key: String)
signal preview(index: int)

const Career := preload("res://src/play/career.gd")
const NAMES := ["Fort Bucket","Triple Scoop","Duck on Duty"]
const NEED := [0,6,12]
const LABELS := {"back":"Back to resort","again":"Try again","gallery":"Choose a sculpture","resume":"Resume"}
enum Page { GALLERY, PLAY, PAUSED, RESULT }

var page := Page.GALLERY
var book: Career
var souvenirs := 0
var is_pad := false
var slot := 0
var cursor := 0
var actions: Array[String] = []
var cleared := 0.0
var scoops := 0
var record := false
var saved := true
var surges := 3
var largest := 0.0
var fall := 0.0
var fall_time := 0.0
var flash := 0.0
var aiming := false
var won := false
var out_of_reach := false
var warning_time := 0.0
var toggle := false
var blocked := 0.0


func open(state: Page) -> void:
	page = state
	cursor = 0
	actions.clear()
	match state:
		Page.GALLERY:
			cursor = slot
			actions.assign(["start","start","start","back"])
		Page.PAUSED:
			actions.assign(["resume","again","gallery","back"])
		Page.RESULT:
			actions.assign(["again","gallery","back"])
	queue_redraw()


func reset() -> void:
	clear_alerts()
	won = false
	scoops = 0
	surges = 3
	largest = 0.0
	cleared = 0.0
	record = false
	saved = true
	aiming = false
	out_of_reach = false


func clear_alerts() -> void:
	fall_time = 0.0
	flash = 0.0
	warning_time = 0.0
	blocked = 0.0


func select(index: int) -> void:
	if index==cursor:
		return
	cursor = index
	if page==Page.GALLERY and cursor<NAMES.size():
		slot = cursor
		preview.emit(slot)
	queue_redraw()


func activate() -> void:
	if page==Page.GALLERY and cursor<3 and souvenirs<NEED[cursor]:
		chosen.emit("locked")
	else:
		chosen.emit(actions[cursor])


func handle(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel") or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT):
		chosen.emit("resume" if page==Page.PAUSED else ("gallery" if page==Page.RESULT else "back"))
	elif e.is_action_pressed("ui_up",true) or e.is_action_pressed("forward",true):
		select(posmod(cursor-1,actions.size()))
	elif e.is_action_pressed("ui_down",true) or e.is_action_pressed("back",true):
		select((cursor+1)%actions.size())
	elif e.is_action_pressed("ui_accept") or e.is_action_pressed("use"):
		activate()
	elif e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
		for i in actions.size():
			if button(i).has_point(e.position):
				select(i)
				if e is InputEventMouseButton:
					activate()
				return


func origin() -> Vector2:
	if page==Page.GALLERY:
		return Vector2(maxf(50,size.x*.041),size.y*.5-362).round()
	return (size*.5-Vector2(280,314)).round()


func button(index: int) -> Rect2:
	var p := origin()
	if page==Page.GALLERY:
		if index==3:
			return Rect2(p+Vector2(113,634),Vector2(286,62))
		return Rect2(p+Vector2(28,220+index*110),Vector2(456,96))
	var y := 210 if page==Page.PAUSED else 310
	return Rect2(p+Vector2(64,y+index*92),Vector2(432,70))


func _draw() -> void:
	if not book:
		return
	if page==Page.PLAY:
		_hud()
		return
	var p := origin()
	var first := 0
	if page==Page.GALLERY:
		_gallery(p)
		first = 3
	else:
		_results(p)
	for i in range(first,actions.size()):
		var r := button(i)
		box(Rect2(r.position+Vector2(0,4),r.size),INK,10)
		box(r,GOLD if cursor==i else PAPER,10,3)
		words(LABELS[actions[i]],r.get_center(),28,INK,1)


func _gallery(p: Vector2) -> void:
	box(Rect2(p+Vector2(6,9),Vector2(512,726)),SHADOW,21)
	box(Rect2(p,Vector2(512,726)),CREAM,19,5)
	box(Rect2(p+Vector2(5,5),Vector2(502,108)),TEAL,14)
	draw_rect(Rect2(p+Vector2(5,84),Vector2(502,40)),TEAL)
	stripe(Rect2(p+Vector2(5,111),Vector2(502,13)))
	words("SCULPTURE PARK",p+Vector2(256,54),52,GOLD,1,DISPLAY,5,INK)
	words("Clear 96% in as few scoops as you can.",p+Vector2(256,158),25,INK,1)
	words("Try cutting out the supports.",p+Vector2(256,188),24,TEAL,1)
	for i in 3:
		var r := button(i)
		var focus := cursor==i
		var ready: bool = souvenirs>=NEED[i]
		var best := book.records[i]
		box(r,GOLD if focus else (PAPER if ready else Color("ece4cd")),10,4 if focus else 2)
		var at := r.position
		draw_circle(at+Vector2(45,48),24,INK,true,-1,true)
		if ready:
			triangle(at+Vector2(49,48),Vector2.RIGHT,12,PAPER)
		else:
			draw_arc(at+Vector2(45,45),8,PI,TAU,15,PAPER,4,true)
			box(Rect2(at+Vector2(34,45),Vector2(22,16)),PAPER,4)
		words(NAMES[i],at+Vector2(87,31),29,INK,0,DISPLAY)
		var text := "Play" if not best else "Best   ·   "+_score(best)
		if not ready:
			text = "%d / %d souvenirs found"%[souvenirs,NEED[i]]
		words(text,at+Vector2(87,68),23,INK if focus else TEAL)
		if focus and ready:
			var key := "A" if is_pad else "Enter"
			keycap(at+Vector2(415-measure(key,21),48),key,CREAM,21)
	var info := "Unlimited bin   ·   Free flight   ·   3 surges"
	if souvenirs<NEED[slot]:
		info = "Pin missing souvenirs in the island guide"
	words(info,p+Vector2(256,580),23,TEAL,1)
	draw_dashed_line(p+Vector2(35,607),p+Vector2(477,607),INK,2,7)


func _results(p: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO,size),VEIL)
	box(Rect2(p+Vector2(5,9),Vector2(560,628)),SHADOW,21)
	box(Rect2(p,Vector2(560,628)),CREAM,20,5)
	var title := "ON A BREAK" if page==Page.PAUSED else ("NEW BEST!" if record else "ALL CLEAR!")
	words(title,p+Vector2(280,61),55,INK,1,DISPLAY)
	stripe(Rect2(p+Vector2(5,108),Vector2(550,12)))
	words(NAMES[slot]+"   ·   "+_score(scoops),p+Vector2(280,163),31,TEAL,1)
	if page==Page.RESULT:
		words("Fewest scoops",p+Vector2(68,215),24,INK)
		words(str(book.records[slot]),p+Vector2(492,215),26,TEAL,2)
		words("Largest collapse",p+Vector2(68,254),24,INK)
		words("%.1f m³"%largest,p+Vector2(492,254),26,TEAL,2)
		if not saved:
			words("Could not save your score",p+Vector2(280,287),21,RED,1)


func _score(n: int) -> String:
	return "%d scoop"%n if n==1 else "%d scoops"%n


func _hud() -> void:
	var c := size*.5
	words(NAMES[slot].to_upper(),Vector2(34,46),33,CREAM,0,DISPLAY,6,INK)
	words(_score(scoops),Vector2(34,92),28,GOLD,0,TEXT,5,INK)
	words(Career.progress_text(cleared),Vector2(size.x-34,49),47,CREAM,2,DISPLAY,6,INK)
	words("GOAL   96%",Vector2(size.x-34,98),21,GOLD,2,TEXT,5,INK)
	if book.records[slot]>0 and not won:
		words("Best   ·   "+_score(book.records[slot]),Vector2(34,129),22,PAPER,0,TEXT,4,INK)
	if fall_time>0:
		words("Cave-in   ·   %.1f m³"%fall,Vector2(c.x,68),33,GOLD,1,TEXT,6,INK)
	if won:
		# Leave the center of the screen clear while the last supports fall.
		if fall_time<=.94:
			words("ALL CLEAR!",c-Vector2(0,103),79,GOLD,1,DISPLAY,9,INK)
		return
	draw_circle(c,4.6,SHADOW,true,-1,true)
	draw_circle(c,2.85,PAPER,true,-1,true)
	if aiming or flash>0.0:
		var r := 13.0+flash*6.0
		draw_arc(c,r,0,TAU,42,SHADOW,5,true)
		draw_arc(c,r,0,TAU,42,PAPER,2.1,true)
	if blocked>.42:
		words("Move closer" if out_of_reach else "Aim at sand",c+Vector2(0,76),24,PAPER,1,TEXT,5,INK)
	if warning_time>0:
		words("Out of surges",c+Vector2(0,132),25,GOLD,1,TEXT,5,INK)
	var y := size.y-62
	words("SURGES",Vector2(34,y-41),22,PAPER,0,TEXT,5,INK)
	for i in 3:
		box(Rect2(Vector2(34+56*i,y-9),Vector2(52,21)),GOLD if i<surges else SHADOW,6,2)
	if scoops==0:
		var trigger := "RT" if is_pad else Controls.shortcut("vacuum")
		words(trigger+("   Toggle suction" if toggle else "   Vacuum"),Vector2(c.x-284,y),25,PAPER,1,TEXT,5,INK)
		words(("LT" if is_pad else Controls.shortcut("burst"))+"   Surge",Vector2(c.x,y),25,PAPER,1,TEXT,5,INK)
		words("Hold %s to fly"%("A" if is_pad else Controls.shortcut("jump")),Vector2(c.x+274,y),25,PAPER,1,TEXT,5,INK)
