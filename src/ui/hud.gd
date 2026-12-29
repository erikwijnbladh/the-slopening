extends "res://src/ui/drawing.gd"

const Career := preload("res://src/play/career.gd")
const Catalog := preload("res://src/ui/catalog.gd")
const Places := preload("res://src/world/locations.gd")
const Finds := preload("res://src/world/finds.gd")
const STAMPS := preload("res://assets/souvenirs.png")
const GRADE_COLORS := [Color("ffde89"),Color("ff9744"),Color("cd5634"),Color("563950")]

var book: Career
var progress := 0.0
var is_pad := false
var focus := ""
var near_counter := false
var active := false
var returning := 0.0
var home := Vector2.ZERO
var fill := 0.0
var waypoint := -1
var waypoint_text := ""
var waypoint_at := Vector2.ZERO
var waypoint_distance := 0.0
var toggle := false
var reticle := 0.0
var flash := 0.0
var surge := 1.0
var thrust := 1.0
var notice := ""
var lifetime := 0.0
var tip_time := 0.0
var pickups := []
var sand_grade := 0
var grade_time := 0.0
var blocked_time := 0.0
var site := 0
var site_lifetime := 0.0
var site_progress := 0.0
var stamp := -1
var souvenir_time := 0.0
var souvenir_count := 0


func set_grade(value: int) -> void:
	sand_grade = value
	grade_time = 1.55


func souvenir(kind: int, count: int) -> void:
	stamp = kind
	souvenir_time = 3.4
	souvenir_count = count


func local_progress(index: int, ratio: float) -> void:
	site = index
	site_progress = ratio
	site_lifetime = 4.5


func alert(message: String, seconds := 2.4) -> void:
	notice = message
	lifetime = seconds


func pickup(message: String, special := false) -> void:
	pickups.push_front([message,1.45,special])
	if pickups.size()>3:
		pickups.pop_back()


func tick(dt: float) -> void:
	lifetime = maxf(lifetime-dt,0.0)
	grade_time = maxf(0,grade_time-dt)
	site_lifetime = maxf(0,site_lifetime-dt)
	if lifetime<=0:
		souvenir_time = maxf(0,souvenir_time-dt)
	blocked_time = blocked_time+dt if active and focus in ["far","stone"] else 0.0
	tip_time += dt
	flash = maxf(flash-dt*3.0,0)
	fill = lerpf(fill,book.fullness(),1.0-exp(-dt*13))
	reticle = lerpf(reticle,1.0 if active else 0.0,1.0-exp(-dt*16))
	for i in range(pickups.size()-1,-1,-1):
		pickups[i][1] -= dt
		if pickups[i][1]<=0.0:
			pickups.remove_at(i)
	queue_redraw()


func _draw() -> void:
	if not book:
		return
	var c := size*.5
	var digits := 3 if 0.0<progress and progress<.001 else (2 if progress<.01 else 1)
	coin(Vector2(51,50),20)
	words(Career.dollars(book.cash),Vector2(84,47),37,PAPER,0,DISPLAY,7)
	words(Career.progress_text(progress,digits),Vector2(size.x-34,38),31,PAPER,2,DISPLAY,6)
	words("BEACH CLEAR",Vector2(size.x-34,70),18,PAPER,2,TEXT,5)
	if not book.finished:
		_bin()
		if book.target>=0:
			_shopping_goal()
	if lifetime>0:
		var reveal := clampf(lifetime*6.0,0.0,1.0)
		var pos := Vector2(c.x,74.0-16.0*(1.0-reveal))
		words(notice,pos,28,Color(PAPER,reveal),1,TEXT,6,Color(SHADOW,reveal*.83))
	elif souvenir_time>0:
		_stamp(c.x)
	elif site_lifetime>0 and waypoint!=site:
		_site(c.x)
	for i in pickups.size():
		var p: Array = pickups[i]
		var a := clampf(p[1]*3.6,0.0,1.0)
		var offset := 44.0 + (1.45-float(p[1]))*20.0 + i*32.0
		words(p[0], c-Vector2(129,offset),25,Color(GOLD if p[2] else PAPER,a),2,TEXT,5,Color(SHADOW,a*.85))
	var full := book.fullness() >= 1.0
	var ready_to_finish := progress>=Career.FINAL_AT and not book.finished
	if not near_counter and (full or returning > 0 or ready_to_finish):
		_home()
	if waypoint>=0 and not full and returning<=0.0:
		_waypoint()
	# A dot stays precise at rest. The ring briefly grows with each cut.
	var dot := GOLD if full or focus in ["shop","item","ball","held"] else PAPER
	draw_circle(c,4.6,SHADOW,true,-1,true)
	draw_circle(c,2.85,dot,true,-1,true)
	if reticle>0.02 or returning>0.0 or flash>0.0:
		var r := 13.0+flash*6.0
		var ending := TAU*returning if returning>0.0 else TAU
		draw_arc(c,r,-PI*.5,ending-PI*.5,36,Color(SHADOW,.65),4.4,true)
		draw_arc(c,r,-PI*.5,ending-PI*.5,36,GOLD if returning>0.0 else PAPER,2.1,true)
	if returning > 0:
		_prompt("", "Returning to the shack…")
	elif focus=="held":
		_prompt("RT" if is_pad else Controls.shortcut("vacuum"),"Tap to launch" if toggle else "Release to launch",GOLD,168)
		if book.stamps.has(2) and not book.pool_shot:
			words("Try landing it in the pool",Vector2(c.x,size.y-64),25,PAPER,1,TEXT,5)
	elif focus=="ball" and not full:
		_prompt("RT" if is_pad else Controls.shortcut("vacuum"),"Catch beach ball",GOLD,110)
	elif near_counter and (focus=="shop" or not active):
		var value := book.appraise()
		var label := "Sell for %s & upgrade"%Career.dollars(value) if value>0 else "Upgrades"
		if ready_to_finish:
			label = "Sell & finish the beach"
		elif book.finished:
			label = "View resort report"
		_prompt("X" if is_pad else Controls.shortcut("use"),label)
	elif full:
		_prompt("Y" if is_pad else Controls.shortcut("return"), "Bin full   ·   Hold to return", GOLD)
	elif ready_to_finish and not active:
		_prompt("Y" if is_pad else Controls.shortcut("return"), "Final sweep   ·   Hold to return", GOLD)
	elif focus=="item" and not active:
		_prompt("RT" if is_pad else Controls.shortcut("vacuum"),"Vacuum find", GOLD)
	elif book.finished:
		pass
	elif book.sales == 0 and book.sand_units == 0:
		_prompt("RT" if is_pad else Controls.shortcut("vacuum"),"Start vacuuming" if toggle else "Hold and sweep the sand")
	elif focus == "far" and blocked_time>.45:
		_prompt("", "Sweep sideways or step closer" if book.sales==0 else "Move closer")
	elif focus == "stone" and blocked_time>.45:
		_prompt("", "Aim at sand")
	elif book.sales == 0 and tip_time < 62:
		var first := "Fill the bin, then sell at the shack"
		if book.appraise()>=book.price(Career.Part.NOZZLE):
			first = "Wider nozzle affordable   ·   Hold %s for the shack"%("Y" if is_pad else Controls.shortcut("return"))
		words(first,Vector2(c.x,size.y-64),25,PAPER,1,TEXT,5)
	elif book.levels[4]>0 and book.bursts==0:
		words(("LT" if is_pad else Controls.shortcut("burst"))+"   Power surge",Vector2(c.x,size.y-64),24,PAPER,1,TEXT,5)


func _stamp(x: float) -> void:
	var slide := smoothstep(0.0,.22,minf(souvenir_time,3.4-souvenir_time))
	var p := Vector2(x-196,24-14*(1.0-slide)).round()
	box(Rect2(p+Vector2(2,5),Vector2(392,91)),SHADOW,14)
	box(Rect2(p,Vector2(392,91)),CREAM,14,4)
	var source := Rect2(stamp%4*192,stamp/4*192,192,192)
	draw_texture_rect_region(STAMPS,Rect2(p+Vector2(7,7),Vector2(76,76)),source)
	words(Finds.NAMES[stamp],p+Vector2(94,28),26,INK)
	words("+"+Career.dollars(Finds.VALUES[stamp]),p+Vector2(369,28),23,TEAL,2)
	words("Souvenir %d / 12    ·    %s  Guide"%[souvenir_count,"View" if is_pad else Controls.shortcut("journal")],p+Vector2(94,61),21,TEAL)


func _site(x: float) -> void:
	var base := Vector2(x-166,33)
	var pos := base+Vector2(0,17)
	words(Places.NAMES[site],pos,25,PAPER,0,TEXT,5)
	words("%d%%  ·  +%s"%[floori(site_progress*100),Career.dollars(Places.AWARDS[site])],pos+Vector2(332,0),23,GOLD,2,TEXT,5,INK)
	var track := Rect2(base+Vector2(0,41),Vector2(332,12))
	box(track,SHADOW,5)
	var portion := maxf(3,328*site_progress)
	box(Rect2(track.position+Vector2(2,2),Vector2(portion,8)),PALE,4)


func _shopping_goal() -> void:
	var p := Vector2(33,96)
	var price := book.price(book.target)
	var need := book.shortfall()
	var label := "%s to go"%Career.dollars(need) if need else "Ready at shack"
	var amount := 1.0-float(need)/price
	var tint := PALE if need==0 else GOLD
	words(Catalog.wanted(book),p,23,PAPER,0,TEXT,5)
	words(label,p+Vector2(305,0),22,tint,2,TEXT,5)
	box(Rect2(p+Vector2(-1,18),Vector2(308,13)),SHADOW,5)
	if amount>0.0:
		box(Rect2(p+Vector2(1,20),Vector2(maxf(3.0,amount*304),9)),tint,3)


func _bin() -> void:
	var p := Vector2(36,size.y-49)
	var amount := 100 if book.fullness()>=1.0 else mini(99,roundi(fill*100))
	var value := Career.dollars(book.appraise())
	words("BIN   %d%%" % amount,p+Vector2(0,-35),25,PAPER,0,TEXT,5)
	words(value,p+Vector2(228,-36),26,GOLD,2,TEXT,5)
	box(Rect2(p-Vector2(2,2),Vector2(232,22)),SHADOW,6)
	if fill>0.006:
		box(Rect2(p+Vector2(2,2),Vector2(maxf(3.0,224*fill),14)),GOLD if fill<0.98 else Color("ff9153"),4)
	if book.levels[4]>0:
		var a := p-Vector2(0,83)
		words("SURGE",a,19,PAPER,0,TEXT,5)
		box(Rect2(a+Vector2(64,-5),Vector2(166,12)),SHADOW,4)
		if surge>0.02:
			box(Rect2(a+Vector2(66,-3),Vector2(162*surge,8)),PALE,3)
	if grade_time>0 and book.fullness()<1.0:
		var chip := p-Vector2(0,121 if book.levels[4]>0 else 81)
		var label := "%s   ·   $%d/m³"%[Career.SAND_NAMES[sand_grade],Career.RATES[sand_grade]]
		draw_circle(chip+Vector2(11,0),12,INK,true,-1,true)
		draw_circle(chip+Vector2(11,0),9,GRADE_COLORS[sand_grade],true,-1,true)
		words(label,chip+Vector2(31,-1),22,PAPER,0,TEXT,5)
	if thrust < 0.99:
		var a := Vector2(size.x*.5-76,size.y-103)
		box(Rect2(a,Vector2(152,11)),SHADOW,4)
		if thrust > 0.02:
			box(Rect2(a+Vector2(2,2),Vector2(148*thrust,7)),Color("92ebfb"),3)


func _waypoint() -> void:
	var pos := waypoint_at.clamp(Vector2(82,185),size-Vector2(82,175))
	var arrow := Vector2.DOWN if waypoint_at.is_equal_approx(pos) else (waypoint_at-pos).normalized()
	var p := Vector2(49,109)
	draw_circle(p,19,INK,true,-1,true)
	draw_circle(p,16,RED,true,-1,true)
	var flag := str(waypoint+1) if waypoint<6 else "?"
	words(flag,p,21,PAPER,1,DISPLAY)
	words(waypoint_text,p+Vector2(32,-2),23,PAPER,0,TEXT,5)
	if waypoint_distance<1.6:
		return
	if pos.distance_to(size*.5)<92:
		pos = size*.5-Vector2(0,122)
		arrow = Vector2.DOWN
	draw_circle(pos,18,INK,true,-1,true)
	draw_circle(pos,15,RED,true,-1,true)
	words(flag,pos,19,PAPER,1,DISPLAY)
	triangle(pos+arrow*22,arrow,7,INK)
	triangle(pos+arrow*22,arrow,5,RED)
	words("%d m"%roundi(waypoint_distance),pos-Vector2(0,36),21,PAPER,1,TEXT,5)


func _home() -> void:
	var pos := home.clamp(Vector2(88,125),size-Vector2(88,130))
	var arrow := Vector2.DOWN if home.is_equal_approx(pos) else (home-pos).normalized()
	draw_circle(pos,22,INK,true,-1,true)
	draw_circle(pos,19,GOLD,true,-1,true)
	words("$",pos,24,INK,1,DISPLAY)
	triangle(pos+arrow*26,arrow,7,GOLD)


func _prompt(key: String, label: String, tint := PAPER, offset := 71) -> void:
	var w := measure(label,25)
	var p := size * .5 + Vector2(-w*.5,offset)
	if not key.is_empty():
		var span := maxf(34,measure(key,22)+18)
		p.x -= (span+11)*.5
		p.x += keycap(p,key,tint) + 11
	words(label,p,25,tint,0,TEXT,5,Color("122937eb"))
