extends "res://src/ui/drawing.gd"
## The map is drawn once each time it opens. The elevation tint uses the
## remaining solid samples in each column, including excavations from below.
signal closed
signal moved
signal fit_mascot(id: int)

const Career := preload("res://src/play/career.gd")
const Places := preload("res://src/world/locations.gd")
const Sand := preload("res://src/world/sand.gd")
const Finds := preload("res://src/world/finds.gd")
const Resort := preload("res://src/world/resort.gd")
const Player := preload("res://src/play/player.gd")
const Post := preload("res://src/world/trading_post.gd")
const STAMPS := preload("res://assets/souvenirs.png")
const WIDTH := 1182
const HEIGHT := 792
const CENTER := Vector2(347,426)
const SCALE := 9.40
const SITE_COUNT := 6
const TINT := [Color("82cfac"),Color("ffe594"),Color("ffc85d"),Color("fba144"),Color("e27e38"),Color("c56034")]
const TIP := [
	"Under the ice cream sign", "By a pink parasol", "At the foot of the rescue tower",
	"Beside the tower steps", "By the pool tiles", "Near the diving board",
	"South of the juice bar", "By the bar stools", "At the port rail",
	"Outside the inn", "By the bow of the boat", "In the hotel lobby"
]
var book: Career
var resort: Resort
var finds: Finds
var player: Player
var map: ImageTexture
var is_pad := false
var page := 0
var cursor: Array[int] = [0,0]
var pin := -1
var hover := -1


func open(lost_and_found := false) -> void:
	page = 1 if lost_and_found else 0
	if pin>=0 and not lost_and_found:
		page = int(pin>=SITE_COUNT)
		cursor[page] = pin-SITE_COUNT*page
	hover = -1
	_update_map(resort.field)
	show()
	queue_redraw()


func _update_map(field: Sand) -> void:
	var extent := 184
	var img := Image.create_empty(extent,extent,false,Image.FORMAT_RGBA8)
	for y in extent:
		for x in extent:
			var ix := x-(extent-Sand.NX)/2
			var iz := y-(extent-Sand.NZ)/2
			var local := Vector2(x-extent*.5,y-extent*.5)*Sand.STEP
			var angle := local.angle()
			var dist := local.length()-(30.55+.48*sin(7*angle)+.32*sin(12*angle))
			if dist>1.3:
				continue
			var shade := Color("fbf6d1") if dist<.32 else Color("81ddd2")
			if dist<-.3:
				var bits := field.columns[Sand.ROW+1+ix+iz*Sand.ROW] if ix>=0 and iz>=0 and ix<Sand.NX and iz<Sand.NZ else 0
				var n := 0
				while bits>0:
					n += 1
					bits &= bits-1
				var level := 0 if n==0 else (1 if n<6 else (2 if n<13 else (3 if n<22 else (4 if n<32 else 5))))
				shade = TINT[level]
			img.set_pixel(x,y,shade)
	img.fix_alpha_edges()
	map = ImageTexture.create_from_image(img)


func _origin() -> Vector2:
	return (size*.5-Vector2(WIDTH,HEIGHT)*.5).round()


func _tab(i: int) -> Rect2:
	return Rect2(657+i*241,23,229,56)


func _cell(i: int) -> Rect2:
	if page==0:
		return Rect2(686,162+i*77,454,69)
	return Rect2(691+(i%4)*113,166+(i/4)*108,101,96)


func _spot(pos: Vector3) -> Vector2:
	return CENTER + Vector2(pos.x,pos.z)*SCALE


func _close() -> Rect2:
	return Rect2(973,706,171,56)


func _track() -> Rect2:
	return Rect2(686,706,273,56)


func _target() -> int:
	return int(cursor[page])+page*SITE_COUNT


func _done(index: int) -> bool:
	return book.stamps.has(index) if index<SITE_COUNT else book.finds.has(index-SITE_COUNT)


func _allow_track() -> bool:
	return pin==_target() or not _done(_target())


func _select(i: int) -> void:
	if i!=cursor[page]:
		cursor[page] = i
		moved.emit()
		queue_redraw()


func _flip(next: int) -> void:
	if page!=next:
		page = next
		hover = -1
		moved.emit()
		queue_redraw()


func _pick() -> void:
	if page==1 and book.finds.has(cursor[1]):
		fit_mascot.emit(-1 if book.mascot==cursor[1] else cursor[1])
		closed.emit()
	elif _allow_track():
		pin = -1 if pin==_target() else _target()
		closed.emit()


func handle(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("journal") or e.is_action_pressed("ui_cancel"):
		closed.emit()
		return
	if (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_Q,KEY_E]) or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]):
		_flip(1-page)
		return
	if e.is_action_pressed("ui_accept"):
		_pick()
		return
	var dx := int(e.is_action_pressed("ui_right",true))-int(e.is_action_pressed("ui_left",true))
	var dy := int(e.is_action_pressed("ui_down",true))-int(e.is_action_pressed("ui_up",true))
	if dx or dy:
		if page==0 and dx:
			_flip(1)
		else:
			var step := dy if page==0 else dx+dy*4
			_select(posmod(cursor[page]+step,SITE_COUNT if page==0 else Finds.SPECIAL_COUNT))
	if not e is InputEventMouse:
		return
	var p: Vector2 = e.position-_origin()
	var press: bool = e is InputEventMouseButton and e.pressed
	if press and e.button_index==MOUSE_BUTTON_RIGHT:
		closed.emit()
		return
	var click: bool = press and e.button_index==MOUSE_BUTTON_LEFT
	var old := hover
	hover = -1
	for i in 2:
		if _tab(i).has_point(p):
			hover = i
			if click:
				_flip(i)
				return
	if _track().has_point(p):
		hover = 2
		if click:
			_pick()
			return
	if _close().has_point(p):
		hover = 3
		if click:
			closed.emit()
			return
	for i in (SITE_COUNT if page==0 else Finds.SPECIAL_COUNT):
		if _cell(i).has_point(p) or (page==0 and _spot(Places.POSITIONS[i]).distance_to(p)<24):
			_select(i)
			break
	if old!=hover:
		queue_redraw()


func update_waypoint(hud) -> void:
	if pin>=0 and _done(pin):
		pin = -1
	hud.waypoint = pin
	if pin<0:
		return
	var pos: Vector3
	if pin<SITE_COUNT:
		pos = Places.POSITIONS[pin]+Vector3.UP*minf(Places.HEIGHTS[pin]*.54,4)
		hud.waypoint_text = "%s   ·   %d%%"%[Places.NAMES[pin],mini(99,floori(resort.progress[pin]*100))]
	else:
		pos = finds.positions[pin-SITE_COUNT]
		hud.waypoint_text = "Souvenir %02d"%(pin-SITE_COUNT+1)
	var camera := player.camera
	var relative := pos-camera.global_position
	hud.waypoint_distance = relative.length()
	if camera.is_position_behind(pos):
		hud.waypoint_at = hud.size*Vector2(1.7 if relative.dot(camera.global_basis.x)>0 else -.7,.5)
	else:
		hud.waypoint_at = camera.unproject_position(pos)


func _draw() -> void:
	if not book:
		return
	draw_rect(Rect2(Vector2.ZERO,size),VEIL)
	draw_set_transform(_origin())
	box(Rect2(4,9,WIDTH,HEIGHT),SHADOW,21)
	box(Rect2(0,0,WIDTH,HEIGHT),CREAM,22,5)
	box(Rect2(5,5,WIDTH-10,85),TEAL,17)
	draw_rect(Rect2(5,64,WIDTH-10,30),TEAL)
	stripe(Rect2(5,90,WIDTH-10,10))
	words("DRIFT ISLAND",Vector2(39,48),45,CREAM,0,DISPLAY)
	var tabs := [Controls.key_name(KEY_Q),Controls.key_name(KEY_E)]
	tabs.erase(Controls.shortcut("journal"))
	words("LB / RB" if is_pad else " / ".join(tabs),Vector2(632,50),23,CREAM,2)
	for i in 2:
		var count := book.stamps.size() if i==0 else finds.count_special()
		var label := ("Sites   %d / 6" if i==0 else "Souvenirs   %d / 12")%count
		box(_tab(i),GOLD if i==page else (PAPER if hover==i else PALE),10,3)
		words(label,_tab(i).get_center(),26,INK,1)
	_draw_map()
	if page==0:
		_draw_sites()
	else:
		_draw_collection()
	var enabled := _allow_track()
	var action := "Remove pin" if pin==_target() else "Pin on beach"
	if page==1 and book.finds.has(cursor[1]):
		enabled = true
		action = "Unclip" if cursor[1]==book.mascot else "Clip to vacuum"
	elif not enabled:
		action = "Uncovered"
	var track := _track()
	box(track,GOLD if enabled else PALE,9,4 if hover==2 else 2,RED if hover==2 and enabled else INK)
	var w := keycap(track.position+Vector2(13,28),"A" if is_pad else "Enter",CREAM,19) if enabled else 0.0
	words(action,track.get_center()+Vector2(w*.59,0),24,INK,1)
	var back := _close()
	box(back,GOLD if hover==3 else INK,9,2)
	var key := keycap(back.position+Vector2(10,28),"B" if is_pad else Controls.shortcut("journal"),CREAM,17)
	words("Close",back.get_center()+Vector2(key*.55,0),24,INK if hover==3 else PAPER,1)
	draw_set_transform(Vector2.ZERO)


func _draw_map() -> void:
	var chart := Rect2(CENTER-Vector2.ONE*309,Vector2.ONE*618)
	box(chart,Color("65cec9"),12,3)
	for j in 9:
		var n := 61.8*(j+1)
		draw_line(chart.position+Vector2(n,2),chart.end-Vector2(618-n,2),Color("ffffff36"),1.4)
		draw_line(chart.position+Vector2(2,n),chart.end-Vector2(2,618-n),Color("ffffff36"),1.4)
	var side := map.get_width()*Sand.STEP*SCALE
	draw_texture_rect(map,Rect2(CENTER-Vector2.ONE*side*.5,Vector2.ONE*side),false)
	var north := chart.position+Vector2(47,65)
	words("N",north-Vector2(0,30),20,INK,1,DISPLAY)
	triangle(north,Vector2.UP,19,INK)
	triangle(north+Vector2.DOWN*13,Vector2.DOWN,15,CREAM)
	for i in SITE_COUNT:
		var q := _spot(Places.POSITIONS[i])
		var focus := page==0 and cursor[0]==i
		if focus or pin==i:
			draw_circle(q,29,CREAM,true,-1,true)
			draw_arc(q,27,0,TAU,32,RED,4,true)
		draw_circle(q,21,INK,true,-1,true)
		draw_circle(q,18,TEAL if book.stamps.has(i) else (GOLD if focus else CREAM),true,-1,true)
		words(str(i+1),q,22,PAPER if book.stamps.has(i) else INK,1,DISPLAY)
	if page==1 and not book.finds.has(cursor[1]):
		var q := _spot(finds.positions[cursor[1]])
		draw_circle(q,15,INK,true,-1,true)
		draw_circle(q,12,RED,true,-1,true)
		words("?",q,19,PAPER,1,DISPLAY)
	coin(_spot(Post.LOCATION),16)
	var here := _spot(player.position)
	var front := -player.global_basis.z
	var direction := Vector2(front.x,front.z).normalized()
	triangle(here,direction,23,INK)
	triangle(here,direction,17,PAPER)
	triangle(here,direction,14,RED)
	var y := 758
	triangle(Vector2(50,y),Vector2.UP,11,RED)
	words("You",Vector2(71,y),21,INK)
	coin(Vector2(155,y),13)
	words("Shack",Vector2(176,y),21,INK)
	for i in TINT.size():
		draw_rect(Rect2(286+20*i,y-9,20,19),TINT[i])
	words("Less sand → More",Vector2(424,y),21,INK)


func _draw_sites() -> void:
	words(Career.progress_text(resort.field.cleared(),2)+" CLEAR",Vector2(689,131),28,INK,0,DISPLAY)
	words("Reopening bonus",Vector2(1137,134),22,TEAL,2)
	for i in SITE_COUNT:
		var r := _cell(i)
		var focus := cursor[page]==i
		var done := book.stamps.has(i)
		box(r,GOLD if focus else PAPER,8,3 if focus else 1,INK if focus else Color("decfae"))
		var p := r.position
		draw_circle(p+Vector2(33,34),19,TEAL if done else INK,true,-1,true)
		words(str(i+1),p+Vector2(33,33),22,CREAM,1,DISPLAY)
		words(Places.NAMES[i],p+Vector2(69,25),25,INK)
		var value := "Open!" if done else "+%s"%Career.dollars(Places.AWARDS[i])
		words(value,p+Vector2(432,33),24,TEAL if done else INK,2)
		box(Rect2(p+Vector2(69,48),Vector2(248,9)),Color("163c493b"),4)
		if resort.progress[i]>.004:
			box(Rect2(p+Vector2(69,48),Vector2(maxf(3,resort.progress[i]*248),9)),TEAL,4)
	var tip := "Dig around a site to earn its bonus."
	if book.finished:
		tip = "The resort is open. Enjoy your holiday!"
	elif book.stamps.size()==SITE_COUNT:
		tip = "All six sites are open."
	words(tip,Vector2(688,646),22,TEAL)
	if not book.finished:
		words("Clear 96% to unlock the final sweep.",Vector2(688,675),21,INK)


func _draw_collection() -> void:
	words("LOST & FOUND",Vector2(690,131),28,INK,0,DISPLAY)
	for i in Finds.SPECIAL_COUNT:
		var r := _cell(i)
		var focus := cursor[page]==i
		box(r,GOLD if focus else PAPER,10,3 if focus else 1,INK if focus else Color("decfae"))
		if book.finds.has(i):
			var source := Rect2(i%4*192,i/4*192,192,192)
			draw_texture_rect_region(STAMPS,Rect2(r.get_center()-Vector2.ONE*41,Vector2.ONE*82),source)
			if i==book.mascot:
				var p := r.end-Vector2(16,16)
				draw_circle(p,12,TEAL,true,-1,true)
				draw_polyline(PackedVector2Array([p+Vector2(-6,0),p+Vector2(-2,4),p+Vector2(6,-5)]),PAPER,3,true)
		else:
			words("?",r.get_center(),49,INK if focus else Color("a4c6bf"),1,DISPLAY)
	var id: int = cursor[page]
	var got := book.finds.has(id)
	words(Finds.NAMES[id] if got else "Souvenir %02d"%(id+1),Vector2(693,526),33,INK,0,DISPLAY)
	var status := "On your vacuum" if book.mascot==id else "Found"
	words(TIP[id] if not got else Career.dollars(Finds.VALUES[id])+"   ·   "+status,Vector2(693,576),25,TEAL)
	var info: String = Finds.NOTES[id] if got else "Pin the question mark, then follow it with your vacuum."
	if book.shades and id==0:
		info = "Clip on your duck to see its new shades." if got else "Find the duck to try on its new shades."
	var line := ""
	var y := 621
	for bit in info.split(" "):
		if measure(line+bit,23)>439:
			words(line,Vector2(693,y),23,INK)
			y += 28
			line = ""
		line += bit+" "
	words(line,Vector2(693,y),23,INK)
