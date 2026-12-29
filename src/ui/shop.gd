extends "res://src/ui/drawing.gd"

signal purchase(part: int)
signal track(part: int)
signal leave
signal requested_sweep
signal requested_trip
signal requested_orbit
signal moved

const Career := preload("res://src/play/career.gd")
const NAMES := ["Wider nozzle","Bigger bin","Stronger motor","Beach boots","Power surge"]
const Catalog := preload("res://src/ui/catalog.gd")
const SHEET := preload("res://assets/catalog.png")
const WIDTH := 796
const GAP := 36
const CARD := Vector2(424,550)
const BUMP_TIME := 1.0
const HEIGHT := 742

var book: Career
var selected := 0:
	set(value):
		if selected!=value:
			bump = 0.0
			if spent<0:
				message = ""
			selected = value
var income := 0
var message := ""
var elapsed := 0.0
var spent := -1
var bump := 0.0
var is_pad := false
var motion := 1.0
var final_available := false
var has_ticket := false


func open(value: int, can_finish := false, ticket := false) -> void:
	has_ticket = ticket
	final_available = can_finish
	income = value
	message = ""
	spent = -1
	bump = 0.0
	elapsed = 0.0
	selected = 0
	for i in NAMES.size():
		if book.price(i)>0 and book.price(i)<=book.cash:
			selected = i
			break
	if book.target>=0 and book.shortfall()==0:
		selected = book.target
	if final_available:
		selected = NAMES.size()+1
	visible = true
	queue_redraw()


func feedback(text: String, bought: int) -> void:
	message = text
	spent = bought
	bump = BUMP_TIME
	queue_redraw()


func _process(dt: float) -> void:
	if not visible:
		return
	elapsed += dt
	if bump>0:
		bump = maxf(0,bump-dt)
		queue_redraw()


func origin() -> Vector2:
	return (size * .5 - Vector2(WIDTH+GAP+CARD.x,HEIGHT)*.5).round()


func _row(i: int) -> Rect2:
	return Rect2(26,153+101*i,WIDTH-52,93)


func _back() -> Rect2:
	return Rect2(WIDTH-242,674,216,47)


func round_trip() -> bool:
	return has_ticket and book.levels[Career.Part.BOOTS]>0


func _sweep() -> Rect2:
	return Rect2(26,674,242 if round_trip() else 298,47)


func _trip() -> Rect2:
	return Rect2(278,674,263,47) if final_available else Rect2(26,674,298,47)


func _trip_index() -> int:
	return NAMES.size() + 1 + int(final_available)


func _launch_index() -> int:
	return _trip_index()+int(round_trip())


func _launch_button() -> Rect2:
	return Rect2(WIDTH+GAP,HEIGHT-66,CARD.x,65)


func handle(e: InputEvent) -> void:
	var previous := selected
	var count := _launch_index()+int(book.has_hose())
	if book.has_hose() and e.is_action_pressed("journal"):
		requested_orbit.emit()
		return
	if round_trip() and e.is_action_pressed("return"):
		requested_trip.emit()
		return
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel") or (e.is_action_pressed("use") and elapsed>.18):
		leave.emit()
		return
	if e.is_action_pressed("ui_down",true) or e.is_action_pressed("back",true):
		selected = (selected+1) % count
	elif e.is_action_pressed("ui_up",true) or e.is_action_pressed("forward",true):
		selected = posmod(maxi(0,selected)-1,count)
	elif e.is_action_pressed("ui_accept"):
		_activate()
	elif e is InputEventMouse:
		var p: Vector2 = e.position - origin()
		var index := -1
		for i in NAMES.size():
			if _row(i).has_point(p):
				index = i
		if book.has_hose() and _launch_button().has_point(p):
			index = _launch_index()
		if _back().has_point(p):
			index = NAMES.size()
		if final_available and _sweep().has_point(p):
			index = NAMES.size()+1
		if round_trip() and _trip().has_point(p):
			index = _trip_index()
		if index>=0 and (e is InputEventMouseMotion or e.pressed):
			selected = index
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_LEFT and index >= 0:
				_activate()
			elif e.button_index == MOUSE_BUTTON_RIGHT:
				leave.emit()
	if previous!=selected:
		moved.emit()
	queue_redraw()


func _activate() -> void:
	if book.has_hose() and selected==_launch_index():
		requested_orbit.emit()
	elif selected == NAMES.size():
		leave.emit()
	elif final_available and selected==NAMES.size()+1:
		requested_sweep.emit()
	elif round_trip() and selected==_trip_index():
		requested_trip.emit()
	elif selected>=0 and selected<NAMES.size():
		if can_track(selected):
			track.emit(selected)
		else:
			purchase.emit(selected)


func can_track(part: int) -> bool:
	# A double click after a purchase should never pin the next tier.
	return book.price(part)>book.cash and not (bump>0 and spent==part)


func _draw() -> void:
	if not book:
		return
	draw_rect(Rect2(Vector2.ZERO,size),VEIL)
	var start := origin()
	draw_set_transform(start)
	box(Rect2(3,10,WIDTH,HEIGHT), SHADOW,22)
	box(Rect2(0,0,WIDTH,HEIGHT), CREAM,20,5,INK)
	box(Rect2(5,5,WIDTH-10,104), TEAL,15)
	draw_rect(Rect2(5,77,WIDTH-10,30),TEAL)
	stripe(Rect2(5,95,WIDTH-10,10))
	words("UPGRADES",Vector2(31,47),45,CREAM,0,DISPLAY)
	var dollars := Career.dollars(book.cash)
	coin(Vector2(WIDTH-64-measure(dollars,39,DISPLAY),48),19)
	words(dollars,Vector2(WIDTH-32,48),39,PAPER,2,DISPLAY)
	var info: String = "Fitted   ·   "+Career.TOOLS[book.levels[0]]+"    /    "+str(book.capacity())+" m³ bin"
	if income > 0:
		info = "Sand and finds sold   +"+Career.dollars(income)
	if not message.is_empty():
		info = message
	words(info,Vector2(32,128),23,TEAL if spent>=0 or income>0 else INK)
	for i in NAMES.size():
		_item(i)
	var back := _back()
	var picked := selected==NAMES.size()
	box(back,GOLD if picked else INK,8)
	words("Walk out" if round_trip() else "Back to beach",back.get_center()+Vector2(16,0),23,INK if picked else CREAM,1)
	keycap(back.position+Vector2(6,23),"B" if is_pad else "ESC",CREAM,17)
	if final_available:
		var sweep := _sweep()
		box(sweep,GOLD if selected==NAMES.size()+1 else RED,8,2)
		words("Finish the beach",sweep.get_center(),25,INK if selected==NAMES.size()+1 else PAPER,1)
	if round_trip():
		var jump := _trip()
		var active := selected==_trip_index()
		box(jump,GOLD if active else TEAL,8,2)
		var key := keycap(jump.position+Vector2(8,23),"Y" if is_pad else Controls.shortcut("return"),CREAM,17)
		words("Back to your dig",jump.get_center()+Vector2(key*.55,0),22 if key>55 else 24,INK if active else CREAM,1)
	elif not final_available:
		var hint := "Choose a part to buy it"
		if can_track(selected):
			hint = "Your bin counts towards the price" if selected==book.target else "Track the price while you dig"
		elif book.levels[Career.Part.BOOTS]>0:
			hint = "Hold %s on the beach for a round trip"%("Y" if is_pad else Controls.shortcut("return"))
		words(hint,Vector2(33,696),21,Color("586b65"))
	if book.has_hose():
		var launch := _launch_button()
		var focus := selected==_launch_index()
		var first := not book.orbit.entered
		box(Rect2(launch.position+Vector2(0,5),launch.size),SHADOW,13)
		box(launch,GOLD if focus or first else TEAL,12,4,INK)
		var cap := "View" if is_pad else Controls.shortcut("journal")
		var w := keycap(launch.position+Vector2(17,32),cap,PAPER,21)
		var nameplate := "Launch into orbit" if first else "Resume orbit"
		if book.orbit.finished:
			nameplate = "Orbital report"
		words(nameplate,launch.get_center()+Vector2(w*.5+7,0),30,INK if focus or first else CREAM,1,DISPLAY)
	_poster(start+Vector2(WIDTH+GAP+CARD.x*.5,HEIGHT*.5))
	draw_set_transform(Vector2.ZERO)


func preview() -> Vector2i:
	# Leave and travel buttons show the machine players will take back.
	if selected>=NAMES.size():
		return Vector2i(Career.Part.NOZZLE,book.levels[Career.Part.NOZZLE])
	var fitted := book.price(selected)<0 or (spent==selected and bump>0)
	return Vector2i(selected,book.levels[selected]+int(not fitted))


func _poster(center: Vector2) -> void:
	var item := preview()
	var part := item.x
	var tier := item.y
	var just_fitted := spent==part and bump>0
	var installed := tier==book.levels[part]
	var punch := 0.0
	if just_fitted:
		var t := clampf((BUMP_TIME-bump)*3.2,0,1)
		punch = sin(t*PI)*.065*motion
	var turn := deg_to_rad(2.4)
	var scale_by := 1.0+punch
	draw_set_transform(center-(CARD*.5).rotated(turn)*scale_by,turn,Vector2.ONE*scale_by)
	var mid := CARD.x*.5
	box(Rect2(Vector2(5,11),CARD),SHADOW,16)
	box(Rect2(Vector2.ZERO,CARD),PAPER,14,5,INK)
	var heading: String = ("FITTED " if installed else "NEXT ")+Career.PARTS[part].to_upper()
	if just_fitted:
		heading = "JUST FITTED"
	elif part==book.target and not installed:
		heading = "SAVING FOR" if book.shortfall()>0 else "GOAL REACHED"
	words(heading,Vector2(23,36),26,TEAL if installed else RED,0,DISPLAY)
	var step := "%d / %d"%[tier,Career.COSTS[part].size()]
	words(step if tier else "STOCK",Vector2(CARD.x-24,36),25,INK,2)
	var image_box := Rect2(14,67,CARD.x-28,248)
	_sunburst(image_box)
	var tile := Rect2(Catalog.region(part,tier))
	draw_texture_rect_region(SHEET,Rect2(image_box.position+Vector2(3,8),image_box.size),tile,Color("071f3e63"))
	draw_texture_rect_region(SHEET,image_box,tile)
	draw_rect(image_box,INK,false,3,true)
	words(Catalog.PRODUCTS[part][tier].to_upper(),Vector2(mid,356),44,INK,1,DISPLAY)
	words(Catalog.COPY[part][tier],Vector2(mid,399),24,Color("315762"),1)
	box(Rect2(15,430,CARD.x-30,104),INK,9)
	draw_line(Vector2(mid,447),Vector2(mid,516),Color("476575"),2)
	var stats := Catalog.stats(book,part,tier)
	for i in 2:
		var x := mid+(i-.5)*195
		words(stats[2*i],Vector2(x,464),34,GOLD,1,DISPLAY)
		words(stats[2*i+1],Vector2(x,506),20,PAPER,1)


func _sunburst(r: Rect2) -> void:
	draw_rect(r,Color("6dd5c8"))
	var center := r.get_center()
	# Space the tips along each edge so no ray crosses the frame.
	var corners := [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
	for side in 4:
		var start: Vector2 = corners[side]
		var step: Vector2 = (corners[(side+1)%4]-start)/6.0
		for i in 6:
			draw_colored_polygon([center,start+step*i,start+step*(i+.48)],Color("93e4cd"))


func _item(i: int) -> void:
	var r := _row(i)
	var pos := r.position
	var active := selected==i
	var cost := book.price(i)
	var affordable := cost>0 and cost<=book.cash
	var bg := Color("fffefa") if not active else Color("fff3b3")
	if i == spent and bump>0.0:
		bg = bg.lerp(PALE,bump/BUMP_TIME)
	box(r,bg,10,3 if active else 1,TEAL if active else Color("decfae"))
	var max_level: int = Career.COSTS[i].size()
	_icon(i,pos+Vector2(45,45))
	words(NAMES[i],pos+Vector2(88,28),29,INK)
	var step := minf(16.0,170.0/max_level)
	for j in max_level:
		box(Rect2(pos+Vector2(488+(j-max_level)*step,24),Vector2(step-4,10)),TEAL if book.levels[i]>j else Color("d2e0d8"),2)
	words(book.description(i),pos+Vector2(88,64),23,Color("315762"))
	var button := Rect2(pos+Vector2(r.size.x-185,18),Vector2(165,57))
	if cost < 0:
		words("MAX",button.get_center(),24,TEAL,1,DISPLAY)
	else:
		var tracked := book.target==i
		var color := GOLD if affordable else (PALE if tracked else Color("dbe4df"))
		box(button,color,9,2,INK if affordable else (TEAL if tracked else Color("a6bcb5")))
		if can_track(i) and (active or tracked):
			var label := ("Stop tracking" if active else "Tracking") if tracked else "Track price"
			words(Career.dollars(cost),button.get_center()-Vector2(0,10),22,INK,1,DISPLAY)
			words(label,button.get_center()+Vector2(0,13),18,TEAL if tracked else INK,1)
		else:
			words(Career.dollars(cost),button.get_center(),27,INK if affordable else Color("476677"),1,DISPLAY)


func _icon(i: int, p: Vector2) -> void:
	draw_circle(p,31.0,INK,true,-1,true)
	match i:
		0:
			draw_line(p-Vector2(10,9),p+Vector2(10,11),CREAM,12,true)
			draw_line(p-Vector2(6,6),p+Vector2(5,5),RED,15,true)
			draw_line(p+Vector2(-20,1),p+Vector2(1,-20),GOLD,9,true)
		1:
			box(Rect2(p-Vector2(14,15),Vector2(28,33)),GOLD,5)
			box(Rect2(p-Vector2(17,18),Vector2(34,8)),RED,3)
			draw_line(p-Vector2(7,3),p+Vector2(7,-3),INK,3)
			draw_line(p-Vector2(7,-5),p+Vector2(2,5),INK,3)
		2:
			for j in 6:
				var a := Vector2.from_angle(j*TAU/6)
				draw_line(p+a*5,p+a*20,CREAM,11,true)
			draw_circle(p,15,GOLD,true,-1,true)
			draw_circle(p,7,INK,true,-1,true)
		3:
			box(Rect2(p-Vector2(13,17),Vector2(17,30)),GOLD,3)
			box(Rect2(p-Vector2(13,2),Vector2(32,16)),GOLD,5)
			draw_line(p+Vector2(-14,14),p+Vector2(19,14),RED,6)
			draw_line(p+Vector2(-15,-16),p+Vector2(6,-16),CREAM,6)
		4:
			draw_colored_polygon([p+Vector2(6,-21),p+Vector2(-16,3),p+Vector2(-2,3),p+Vector2(-7,21),p+Vector2(16,-4),p+Vector2(2,-4)],GOLD)
