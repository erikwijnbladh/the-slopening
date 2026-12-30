extends "res://src/ui/drawing.gd"
## Match the shack's cut-paper menu and gauges. The window can be
## arbitrarily wide, so the aiming reticle lives in viewport coordinates.

signal chosen(key: String)
signal moved

const Contract := preload("res://src/orbit/contract.gd")
const Cosmos := Contract.Cosmos
const Catalog := preload("res://src/ui/catalog.gd")
const SHEET := preload("res://assets/catalog.png")
const DARK := Color("102b43")
const DEEP := Color("0d2238db")
const MINT := Color("72f8d3")
const SKY := Color("89cdf2")
const LABELS := {
	"play":"Back to work","beach":"Return to the beach","resume":"Resume",
	"tips":"Controls","report":"Orbital report","title":"Save and exit to title",
	"next":"Next assignment","extend":"Keep vacuuming","again":"Another universe","cancel":"Keep this report",
	"reset":"Start another universe","launch":"Start vacuuming","shop":"Sell & upgrade"
}
enum Page { LAUNCH, PLAY, SHOP, PAUSE, TIPS, SWALLOW, REPORT, AGAIN }

var page := Page.LAUNCH
var job: Contract
var actions: Array[String] = []
var cursor := 0
var pad := false
var toggle := false
var saved := true
var elapsed := 0.0
var feel := 1.0
var hint := ""
var hint_time := 0.0
var sale := ""
var target := ""
var active := false
var aimed := false
var on_belt := false
var score := ""
var trail := ""
var income_time := 0.0
var tip_time := 0.0
var flash := 0.0
var aperture := 0.0
var impact := Vector2.ZERO
var reticle := Vector2.ZERO
var _coin_time := 0.0


func open(state: Page) -> void:
	page = state
	cursor = 0
	actions.clear()
	match state:
		Page.SHOP:
			actions.assign(["0","1","2","3","play","beach"])
			cursor = 4
			for i in 4:
				if job.price(i)>0 and job.price(i)<=job.cash:
					cursor = i
					break
		Page.PAUSE:
			actions.assign(["resume","shop","tips","beach","title"])
			if job.cosmos.live():
				actions.erase("shop")
		Page.TIPS:
			actions.assign(["resume"])
		Page.REPORT:
			if job.complete():
				actions.assign(["beach","again","title"])
			elif job.finished:
				actions.assign(["extend","beach"])
			else:
				actions.assign(["next","beach"])
		Page.AGAIN:
			actions.assign(["cancel","reset"])
	elapsed = 0.0
	queue_redraw()


func select(idx: int) -> void:
	if idx<0 or idx>=actions.size() or cursor==idx:
		return
	cursor = idx
	moved.emit()
	queue_redraw()


func handle(e: InputEvent) -> void:
	if actions.is_empty():
		return
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel") or (
			e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT):
		chosen.emit("beach" if page==Page.REPORT else ("cancel" if page==Page.AGAIN else "resume"))
	elif page==Page.SHOP and e.is_action_pressed("use") and elapsed>.155:
		chosen.emit("play")
	elif e.is_action_pressed("ui_up",true) or e.is_action_pressed("forward",true):
		select(posmod(cursor-1,actions.size()))
	elif e.is_action_pressed("ui_down",true) or e.is_action_pressed("back",true):
		select((cursor+1)%actions.size())
	elif e.is_action_pressed("ui_left") and page==Page.SHOP and cursor>=4:
		select(4)
	elif e.is_action_pressed("ui_right") and page==Page.SHOP and cursor>=4:
		select(5)
	elif e.is_action_pressed("ui_accept"):
		chosen.emit(actions[cursor])
	elif e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
		for i in actions.size():
			if hitbox(i).has_point(e.position):
				select(i)
				if e is InputEventMouseButton:
					chosen.emit(actions[i])
				return


func hitbox(index: int) -> Rect2:
	var mid := (size*.5).round()
	match page:
		Page.SHOP:
			if index<4:
				return Rect2(mid+Vector2(-398,-178+index*105),Vector2(796,96))
			return Rect2(mid+Vector2(-397+(index-4)*404,271),Vector2(390,65))
		Page.PAUSE:
			return Rect2(mid+Vector2(-243,-146+index*81),Vector2(486,65))
		Page.TIPS:
			return Rect2(mid+Vector2(-218,241),Vector2(436,65))
		Page.REPORT:
			return Rect2(mid+Vector2(-239,96+index*81),Vector2(478,63))
		Page.AGAIN:
			return Rect2(mid+Vector2(-240,2+index*85),Vector2(480,63))
	return Rect2()


func alert(text: String, seconds := 2.4) -> void:
	hint_time = seconds
	hint = text


func collect(count: int, gain: int, text: String, at: Vector2, big: bool) -> void:
	score = "+"+Contract.money(gain)
	_coin_time = .36
	impact = at
	if not text.is_empty():
		trail = text
		income_time = 1.34
	elif big or count>=55:
		trail = "%s pieces"%Contract.commas(count)
		income_time = .96
	flash = 1.0 if big else .64


func collect_stars(amount: int, nearby: bool, big: bool) -> void:
	var unit := "clusters" if nearby else "galaxies"
	if amount==1:
		unit = "cluster" if nearby else "galaxy"
	impact = reticle
	score = "+%d %s"%[amount,unit]
	_coin_time = .34
	flash = 1.0 if big else .64


func tick(dt: float) -> void:
	elapsed += dt
	if page==Page.PLAY:
		hint_time = maxf(0,hint_time-dt)
		tip_time = maxf(0,tip_time-dt)
		flash = maxf(0,flash-dt*3.94)
		_coin_time = maxf(0,_coin_time-dt)
		income_time = maxf(0,income_time-dt)
	queue_redraw()


func _draw() -> void:
	if not job:
		return
	if page==Page.LAUNCH:
		_wipe()
	elif page==Page.PLAY:
		if job.cosmos.live():
			_stars()
		else:
			_hud()
	elif page==Page.SWALLOW:
		_climax()
	elif page==Page.SHOP:
		_shop()
	else:
		_dialogue()
	if not saved and page!=Page.LAUNCH:
		words("Could not save your game",Vector2(size.x*.5,34),24,GOLD,1,TEXT,6,DARK)


func _wipe() -> void:
	var fade := 1.-smoothstep(.0,.49,elapsed)
	draw_rect(Rect2(Vector2.ZERO,size),Color(.96,.96,.78,fade))
	if feel>=.9:
		# Hide the scale change from the model island to its miniature
		# on the globe in the bloom of the ignition.
		var sparkle := smoothstep(2.76,2.966,elapsed)*(1.-smoothstep(3.,3.337,elapsed))
		if sparkle>0.:
			draw_rect(Rect2(Vector2.ZERO,size),Color(.97,.98,.851,sparkle))
	if elapsed<.65:
		return
	var alpha := smoothstep(.65,1.3,elapsed)*(1.-smoothstep(4.21,4.76,elapsed))
	words("SAME VACUUM.",Vector2(size.x*.5,size.y-157),54,Color(CREAM,alpha),1,DISPLAY,8,Color(INK,alpha))
	if elapsed>1.82:
		var second := alpha*smoothstep(1.82,2.1,elapsed)
		words("LONGER HOSE.",Vector2(size.x*.5,size.y-94),59,Color(GOLD,second),1,DISPLAY,8,Color(INK,second))
	words("A   Skip" if pad else "Enter   Skip",size-Vector2(32,34),23,PAPER,2,TEXT,4)


func _climax() -> void:
	var mid := Vector2(size.x*.5,size.y*.86)
	if job.cosmos.live():
		if elapsed<1.19:
			words("ONE LAST SUCK",mid,57,GOLD,1,DISPLAY,8,DARK)
		elif job.cosmos.phase==Cosmos.Phase.UNIVERSE:
			if 1.7<elapsed and elapsed<3.36:
				words("ONE GRAIN LEFT.",mid,46,CREAM,1,DISPLAY,7,DARK)
			elif elapsed>=3.88:
				words("WELCOME BACK.",mid,54,GOLD,1,DISPLAY,7,DARK)
		return
	if elapsed<1.38:
		words("ONE LAST SUCK",mid,57,GOLD,1,DISPLAY,8,DARK)
	elif elapsed<3.22:
		words("FOUND THE CORE",mid,43,CREAM,1,DISPLAY,6,DARK)


func _binding(action: String, controller: String) -> String:
	return controller if pad else Controls.shortcut(action)


func _hud() -> void:
	var cash := Contract.money(job.cash)
	coin(Vector2(52,52),23)
	words(cash,Vector2(86,49),44,GOLD,0,DISPLAY,6,DARK)
	var next := job.next_upgrade()
	var remaining := next-job.cash-job.pay
	var status := "All upgrades fitted"
	if next>0:
		status = "Upgrade available" if remaining<=0 else Contract.money(remaining)+" to next upgrade"
	words(status,Vector2(39,94),25,MINT if remaining<=0 else CREAM,0,TEXT,5,DARK)
	var title: String = Contract.NAMES[job.body].to_upper()
	words(title,Vector2(size.x-39,46),42,CREAM,2,DISPLAY,6,DARK)
	var pct := minf(100,floorf(job.progress()*1000.)*.1)
	words("%.1f%% SUCKED"%pct,Vector2(size.x-39,94),28,MINT,2,DISPLAY,5,DARK)
	var left := Vector2(39,size.y-126)
	box(Rect2(left-Vector2(16,23),Vector2(334,131)),DEEP,15)
	words("BIN",left+Vector2(3,0),25,PAPER,0,DISPLAY)
	words("%d%%"%int(job.fullness()*100),left+Vector2(57,0),26,GOLD,0,DISPLAY)
	words(Contract.money(job.pay),left+Vector2(299,0),25,GOLD,2,DISPLAY)
	var bar := Rect2(left+Vector2(3,25),Vector2(296,16))
	box(bar,Color("253e57"),6)
	var fill := bar.size.x*job.fullness()
	if fill>0:
		box(Rect2(bar.position,Vector2(fill,16)),RED if job.fullness()>=1 else GOLD,6)
	words(Contract.commas(job.diameter())+" km nozzle",left+Vector2(3,73),24,CREAM)
	if job.pulse()>0:
		var q := left-Vector2(0,67)
		box(Rect2(q-Vector2(16,23),Vector2(334,53)),DEEP,13)
		var key := keycap(q+Vector2(2,2),_binding("burst","LT"),MINT,19)
		words("Surge",q+Vector2(key+12,1),22,MINT)
		box(Rect2(q+Vector2(154,-5),Vector2(145,15)),Color("344965"),6)
		if job.charge>.0:
			box(Rect2(q+Vector2(154,-5),Vector2(145*job.charge,15)),MINT,6)
	var mid := Vector2(size.x*.5,0)
	if job.final_pull():
		_prompt(Vector2(mid.x,size.y-52),_binding("vacuum","RT"),"Swallow the core",GOLD)
	elif job.fullness()>=1.0:
		var top := "Bin full!" if job.cargo==job.capacity() else "Overfilled!"
		_prompt(Vector2(mid.x,size.y-52),_binding("use","X"),top+" Sell & upgrade",GOLD)
	else:
		var line := "Spin with left stick   ·   Aim with right" if pad else "Spin with %s %s %s %s   ·   Aim with mouse"%[
				Controls.shortcut("forward"),Controls.shortcut("left"),Controls.shortcut("back"),Controls.shortcut("right")]
		if hint_time>0.0:
			line = hint
		elif not aimed and job.removed>8 and not on_belt:
			line = "Tap %s to find more"%_binding("return","Y")
		elif job.pulls==0 or tip_time>0:
			line = "%s %s to vacuum   ·   %s to zoom"%[
					"Tap" if toggle else "Hold",_binding("vacuum","RT"),_binding("jump","A")]
		elif job.body==Contract.Body.SUN and elapsed<14:
			line = "Bright flares recharge your surge"
		elif job.body==Contract.Body.SATURN and elapsed<14:
			line = "Aim at the rings for a bonus"
		elif elapsed>18.0:
			line = ""
		if line:
			words(line,Vector2(mid.x,size.y-89),23,CREAM,1,TEXT,5,DARK)
		if next>0:
			_prompt(Vector2(mid.x,size.y-41),_binding("use","X"),"Sell & upgrade",GOLD if remaining<=0 else PAPER)
	_feedback()


func _stars() -> void:
	var sky := job.cosmos
	var title: String = Cosmos.NAMES[sky.phase].to_upper()
	words(title,Vector2(size.x-39,46),42,CREAM,2,DISPLAY,6,DARK)
	var pct := minf(100,floorf(sky.progress()*1000.)*.1)
	words("%.1f%% SUCKED"%pct,Vector2(size.x-39,94),28,MINT,2,DISPLAY,5,DARK)
	var left := Vector2(39,size.y-135)
	box(Rect2(left-Vector2(16,23),Vector2(350,140)),DEEP,15)
	words("NOZZLE",left+Vector2(3,0),25,PAPER,0,DISPLAY)
	words(sky.diameter(),left+Vector2(310,1),24,GOLD,2)
	var level := sky.grade
	var end: float = Cosmos.READY if level+1>=Cosmos.BANDS.size() else Cosmos.BANDS[level+1]
	var fraction := clampf(inverse_lerp(Cosmos.BANDS[level],end,sky.progress()),0.,1.)
	for i in Cosmos.BANDS.size():
		var at := left+Vector2(3+52*i,26)
		box(Rect2(at,Vector2(45,12)),Color("344965"),4)
		var fill := 1. if i<level else (fraction if i==level else 0.)
		if fill>0.:
			box(Rect2(at,Vector2(45*fill,12)),GOLD,4)
	var key := keycap(left+Vector2(2,80),_binding("burst","LT"),MINT,19)
	words("Surge",left+Vector2(key+12,79),22,MINT)
	box(Rect2(left+Vector2(154,72),Vector2(154,15)),Color("344965"),6)
	if job.charge>.0:
		box(Rect2(left+Vector2(154,72),Vector2(154*job.charge,15)),MINT,6)
	var mid := Vector2(size.x*.5,size.y-55)
	if sky.ready():
		_prompt(mid,_binding("vacuum","RT"),"Swallow the rest",GOLD)
	elif hint_time>0:
		_tag(mid,hint,GOLD)
	elif not aimed:
		_prompt(mid,_binding("return","Y"),"Find more",PAPER)
	elif elapsed<9. or tip_time>0.:
		_tag(mid,"Vacuum more to widen the nozzle",CREAM)
	if saved:
		var count := Contract.commas(sky.emptied)
		var unit := "clusters" if sky.phase==Cosmos.Phase.MILKY_WAY else "galaxies"
		if sky.emptied==1:
			unit = "cluster" if sky.phase==Cosmos.Phase.MILKY_WAY else "galaxy"
		words(count+" "+unit,Vector2(37,49),35,GOLD,0,DISPLAY,6,DARK)
	_feedback()


func _feedback() -> void:
	var mid := Vector2(size.x*.5,0)
	if saved and income_time>0.0:
		_tag(Vector2(mid.x,60),trail,MINT)
	elif saved and target:
		_tag(Vector2(mid.x,60),target,PAPER)
	if _coin_time>0.0:
		var p := impact-Vector2(0,50+(.36-_coin_time)*104.*feel)
		p = p.clamp(Vector2(152,121),size-Vector2(152,130))
		words(score,p,27,Color(GOLD,minf(1.,_coin_time*9.)),1,DISPLAY,4,DARK)
	_sight()


func _sight() -> void:
	var pos := reticle
	var col := MINT if active and aimed else (PAPER if aimed else Color("ffffff77"))
	var r := maxf(12.,aperture)+5.*flash*feel
	draw_arc(pos,r,0,TAU,82,DARK,5.,true)
	draw_arc(pos,r,0,TAU,82,col,2.1,true)
	draw_circle(pos,4.,DARK,true,-1,true)
	draw_circle(pos,2.65,col,true,-1,true)
	for j in 4:
		var a := j*PI*.5+elapsed*(1.9 if active else .32)*feel
		var point := Vector2.from_angle(a)
		draw_line(pos+point*(r-5.),pos+point*(r+6.),DARK,5.,true)
		draw_line(pos+point*(r-5.),pos+point*(r+6.),col,2.8,true)


func _prompt(center: Vector2, key: String, label: String, tint: Color) -> void:
	var width := measure(label,25)+maxf(34,measure(key,20)+18)+43
	var rect := Rect2(center-Vector2(width/2,24),Vector2(width,50))
	box(rect,DEEP,12)
	var w := keycap(rect.position+Vector2(9,26),key,tint,20)
	words(label,rect.position+Vector2(22+w,24),25,tint)


func _tag(center: Vector2, label: String, tint: Color) -> void:
	var width := measure(label,26)+46
	box(Rect2(center-Vector2(width*.5,26),Vector2(width,52)),DEEP,20)
	words(label,center,26,tint,1)


func _card(dims: Vector2, title: String, shade := TEAL) -> Vector2:
	draw_rect(Rect2(Vector2.ZERO,size),Color("010b2366"))
	var p := (size*.5-dims*.5).round()
	box(Rect2(p+Vector2(6,11),dims),SHADOW,21)
	box(Rect2(p,dims),CREAM,20,5)
	box(Rect2(p+Vector2(5,5),Vector2(dims.x-10,96)),shade,15)
	draw_rect(Rect2(p+Vector2(5,71),Vector2(dims.x-10,32)),shade)
	stripe(Rect2(p+Vector2(5,94),Vector2(dims.x-10,10)))
	words(title,p+Vector2(dims.x*.5,46),46,GOLD,1,DISPLAY,5,INK)
	return p


func _dialogue() -> void:
	var p: Vector2
	match page:
		Page.PAUSE:
			p = _card(Vector2(612,582),"ON A BREAK")
			words("Your beach and orbit share one save.",p+Vector2(306,551),22,TEAL,1)
		Page.TIPS:
			var cosmic := job.cosmos.live()
			p = _card(Vector2(730,706),"DEEP SPACE" if cosmic else "HOW TO VACUUM A WORLD")
			var tips := [
				["Aim","Right stick" if pad else "Mouse"],
				["Spin the world","Left stick" if pad else "%s %s %s %s or drag middle mouse"%[
						Controls.shortcut("forward"),Controls.shortcut("left"),Controls.shortcut("back"),Controls.shortcut("right")]],
				["Vacuum",_binding("vacuum","RT")],
				["Zoom",_binding("jump","A") if pad else _binding("jump","A")+" or scroll"],
				["Find more material",_binding("return","Y")],
				["Power surge",_binding("burst","LT")],
				["Sell & upgrade",_binding("use","X")]
			]
			if cosmic:
				tips[1][0] = "Spin the sky"
				tips[6] = ["Widen the nozzle","Automatic"]
			for i in tips.size():
				words(tips[i][0],p+Vector2(44,149+i*49),26,INK)
				words(tips[i][1],p+Vector2(685,149+i*49),25,TEAL,2)
			draw_dashed_line(p+Vector2(39,477),p+Vector2(688,477),INK,2,8)
			var tip := "The bag tore. No more trips to sell." if cosmic else "Vacuum the same spot to get to the good stuff."
			var goal := "Clear 92.6% to swallow the rest." if cosmic else "Clear 94% to pull out the core."
			words(tip,p+Vector2(365,511),25,INK,1)
			words(goal,p+Vector2(365,549),25,TEAL,1)
		Page.REPORT:
			_summary()
		Page.AGAIN:
			p = _card(Vector2(601,444),"GO AGAIN?")
			words("Start from Earth with the small nozzle.",p+Vector2(300,144),26,INK,1)
			words("Your beach and souvenirs stay put.",p+Vector2(300,181),25,TEAL,1)
	_buttons(0)


func _summary() -> void:
	var all_done := job.complete()
	var title := "UNIVERSE CLEAN" if all_done else ("BAG RUPTURED" if job.finished else "JOB COMPLETE")
	var p := _card(Vector2(666,729),title)
	var names := Contract.NAMES.duplicate()
	var objects := Contract.REMAINS.duplicate()
	var times := job.times.duplicate()
	if all_done:
		names.append_array(["Milky Way","Universe"])
		objects.append_array(["Stardust","One grain of sand"])
		times.append(job.cosmos.first_time)
		times.append(job.cosmos.time-job.cosmos.first_time)
	for i in names.size():
		var y := 141+i*45 if all_done else 171+i*68
		var done := i<times.size()
		words(names[i] if done else "???",p+Vector2(54,y),28,INK,0,DISPLAY)
		words(objects[i] if done else "Waiting",p+Vector2(247,y),25,TEAL if done else INK)
		words(Contract.duration(times[i]) if done else "—",p+Vector2(608,y),26,INK,2)
	var rule := 352 if all_done else 365
	draw_dashed_line(p+Vector2(54,rule),p+Vector2(612,rule),INK,2,8)
	if all_done:
		words("Time in space   ·   "+Contract.duration(job.elapsed),p+Vector2(333,379),22,INK,1)
		words("Unlocked shades for your duck!",p+Vector2(333,419),27,TEAL,1)
	else:
		var line: String = "Capacity now unlimited." if job.finished else "Next up   ·   "+Contract.NAMES[job.body]
		words(line,p+Vector2(333,410),29,TEAL,1)


func _buttons(start: int) -> void:
	for i in range(start,actions.size()):
		var key := actions[i]
		var rect := hitbox(i)
		box(Rect2(rect.position+Vector2(1,5),rect.size),INK,12)
		box(rect,GOLD if cursor==i else PAPER,10,3)
		words(LABELS[key],rect.get_center(),26,INK,1)


func _shop() -> void:
	var p := _card(Vector2(866,757),"ORBITAL UPGRADES",DARK)
	coin(p+Vector2(60,153),20)
	words(Contract.money(job.cash),p+Vector2(93,149),36,INK,0,DISPLAY)
	words(sale,p+Vector2(825,151),25,TEAL,2)
	for i in Contract.PARTS.size():
		var r := hitbox(i)
		var at := r.position
		var on := i==cursor
		var cost := job.price(i)
		var available := cost>0 and cost<=job.cash
		box(r,GOLD if on else PAPER,12,4 if on else 2,INK)
		var region := Rect2(Catalog.region(i if i<3 else 4,1+job.body))
		draw_texture_rect_region(SHEET,Rect2(at+Vector2(5,11),Vector2(111,72)),region)
		words(Contract.PARTS[i],at+Vector2(129,27),29,INK,0,DISPLAY)
		words(job.description(i),at+Vector2(129,66),24,TEAL if not on else INK)
		var price := Rect2(at+Vector2(541,18),Vector2(231,60))
		var panel := TEAL if available else (DARK if cost>0 else Color("e6e1ca"))
		box(price,panel,9)
		var label := Contract.money(cost) if cost>0 else "Fitted"
		words(label,price.get_center(),27,CREAM if cost>0 else INK,1)
	_buttons(4)
