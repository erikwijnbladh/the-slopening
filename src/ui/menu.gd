extends "res://src/ui/drawing.gd"
## Keyboard, controller and pointer share the same ordered set of actions.
signal chosen(action: String)
signal adjusted(index: int, step: int)
signal moved

const Preferences := preload("res://src/play/preferences.gd")
const Career := preload("res://src/play/career.gd")
const LABELS := {
	"new":"Start vacuuming", "continue":"Continue", "slots":"Choose a save",
	"options":"Options", "controls":"How to play", "credits":"Credits",
	"quit":"Quit", "resume":"Resume", "map":"Island guide", "return":"Return to shack",
	"title":"Save and exit to title", "back":"Back", "stay":"Keep this save",
	"reset":"Start over", "restore":"Reset options",
	"orbit":"Launch into orbit", "beach":"Return to the beach",
	"keys":"Rebind keys", "reset_keys":"Reset keys"
}
const HOW := [
	["Look & move","Both sticks"],
	["Vacuum sand","RT"],
	["Power surge","LT"],
	["Jump / boost","A"],
	["Sprint","L stick"],
	["Crouch","B"],
	["Sell & upgrade","X"],
	["Return to shack","Hold Y"],
	["Torch","D-pad up"],
	["Island guide","View"],
	["Pause","Menu"]
]
var prefs: Preferences
var book: Career
var is_pad := false
var page := "title"
var home := "title"
var selection := 0
var rows: Array[String] = []
var slot_titles: Array[String] = ["","",""]
var slot_used: Array[bool] = [false,false,false]
var resetting := 0
var notice := ""
var settings_failed := false
var key_parent := "options"
var listening := ""
var key_error := ""
var _repeat := 0.0
var _shade: GradientTexture2D


func _ready() -> void:
	super()
	_shade = GradientTexture2D.new()
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = [Color("032831b9"),Color("03283100")]
	_shade.width = 512
	_shade.fill_from = Vector2(.01,0)
	_shade.fill_to = Vector2(.84,0)


func open(next: String) -> void:
	if next in ["title","pause"]:
		home = next
	listening = ""
	key_error = ""
	page = next
	selection = 0
	_repeat = 0.0
	rows.clear()
	match page:
		"title":
			rows.assign(["continue" if slot_used[prefs.slot] else "new","slots","options","controls","credits"])
			if book.has_hose():
				rows.insert(1,"beach" if book.orbit.active else "orbit")
			if not OS.has_feature("web"):
				rows.append("quit")
		"pause":
			rows.assign(["resume","map","return","options","controls","title"])
			if book.has_hose():
				rows.insert(1,"orbit")
		"options":
			for i in Preferences.NAMES.size():
				rows.append(str(i))
			rows.append_array(["keys","restore","back"])
		"controls":
			rows.assign(["keys","back"])
		"keys":
			for action in Controls.KEYS:
				rows.append("bind."+action)
			rows.append_array(["reset_keys","back"])
		"slots":
			for i in 3:
				rows.append("load"+str(i))
				if slot_used[i]:
					rows.append("clear"+str(i))
			rows.append("back")
		"erase":
			rows.assign(["stay","reset"])
		_:
			rows.append("back")
	show()
	queue_redraw()


func _process(dt: float) -> void:
	if not visible:
		return
	if page!="options":
		return
	_repeat -= dt
	if _repeat<=0 and selection>=0 and selection<Preferences.NAMES.size() and Preferences.MAXIMA[selection]>2:
		var step := int(Input.is_action_pressed("ui_right"))-int(Input.is_action_pressed("ui_left"))
		if step:
			adjusted.emit(selection,step)
			_repeat = .105
			queue_redraw()


func _root_point() -> Vector2:
	return (size * .5 - Vector2(394,389)).round()


func _title_pos() -> Vector2:
	return Vector2(maxf(115,size.x*.11),size.y*.5-367)


func _rect(key: String) -> Rect2:
	var index := rows.find(key)
	if page=="title":
		return Rect2(_title_pos()+Vector2(-12,336+index*(58 if rows.size()>6 else 62)),Vector2(421,54))
	if page=="pause":
		return Rect2(_root_point()+Vector2(127,144+index*(75 if rows.size()>6 else 87)),Vector2(534,64))
	var offset := _root_point()
	if key=="back":
		if page in ["keys","controls"]:
			return Rect2(offset+Vector2(410,695),Vector2(244,56))
		return Rect2(offset+Vector2(290,695),Vector2(208,56))
	if key=="keys" and page=="options":
		return Rect2(offset+Vector2(108,620),Vector2(274,50))
	if key=="restore":
		return Rect2(offset+Vector2(406,620),Vector2(274,50))
	if key in ["keys","reset_keys"]:
		return Rect2(offset+Vector2(134,695),Vector2(244,56))
	if page=="keys":
		return Rect2(offset+Vector2(45,150+index*39),Vector2(698,37))
	match page:
		"options":
			return Rect2(offset+Vector2(45,99+index*51),Vector2(698,47))
		"slots":
			var id := int(key.right(1))
			if key.begins_with("clear"):
				return Rect2(offset+Vector2(579,209+id*147),Vector2(145,53))
			return Rect2(offset+Vector2(50,179+id*147),Vector2(510 if slot_used[id] else 688,113))
		"erase":
			return Rect2(offset+Vector2(165,407+index*91),Vector2(458,68))
	return Rect2()


func _select(idx: int) -> void:
	if selection!=idx:
		selection = idx
		if idx>=0:
			moved.emit()
		queue_redraw()


func handle(event: InputEvent) -> void:
	if not listening.is_empty():
		_capture_key(event)
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_back()
		return
	if event.is_action_pressed("ui_up",true) or event.is_action_pressed("forward",true):
		_select(posmod(maxi(0,selection)-1,rows.size()))
	elif event.is_action_pressed("ui_down",true) or event.is_action_pressed("back",true):
		_select((selection+1)%rows.size())
	elif event.is_action_pressed("ui_accept"):
		_use(1)
	elif page=="options" and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		_repeat = .39
		if selection>=0 and selection<Preferences.NAMES.size():
			_use(-1 if event.is_action_pressed("ui_left") else 1)
	elif event is InputEventMouse:
		var index := -1
		for i in rows.size():
			if _rect(rows[i]).has_point(event.position):
				index = i
				break
		if index>=0 and (event is InputEventMouseMotion or event.pressed):
			_select(index)
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT:
				_back()
			elif index>=0 and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				if page=="options" and index<Preferences.NAMES.size():
					var down: bool = event.button_index==MOUSE_BUTTON_WHEEL_DOWN or (event.button_index==MOUSE_BUTTON_LEFT and event.position.x < _rect(rows[index]).get_center().x+154)
					_use(-1 if down else 1)
				elif event.button_index==MOUSE_BUTTON_LEFT:
					_use(1)


func _capture_key(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
		listening = ""
		key_error = ""
	elif event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode if event.physical_keycode else event.keycode
		if code==KEY_BACKSPACE and listening in ["vacuum","burst"]:
			code = 0
		key_error = prefs.bind(listening,code)
		if key_error.is_empty():
			listening = ""
			chosen.emit("apply_keys")
	else:
		return
	queue_redraw()


func _use(step: int) -> void:
	if selection<0 or selection>=rows.size():
		return
	var key := rows[selection]
	if key.is_valid_int():
		adjusted.emit(int(key),step)
		queue_redraw()
	elif key=="back" or key=="stay":
		_back()
	elif key=="keys":
		key_parent = page
		chosen.emit("flip")
		open("keys")
	elif key=="reset_keys":
		prefs.keys = Controls.KEYS.duplicate()
		chosen.emit("apply_keys")
	elif key.begins_with("bind."):
		listening = key.trim_prefix("bind.")
		key_error = ""
		queue_redraw()
	elif key.begins_with("clear"):
		resetting = int(key.right(1))
		open("erase")
	elif key in ["credits","options","controls"]:
		chosen.emit("flip")
		open(key)
	elif key=="reset":
		chosen.emit("reset"+str(resetting))
	else:
		chosen.emit(key)


func _back() -> void:
	if page=="pause":
		chosen.emit("resume")
	elif page=="erase":
		open("slots")
	elif page=="keys":
		chosen.emit("flip")
		open(key_parent)
		_select(rows.find("keys"))
	elif page!="title":
		chosen.emit("flip")
		open(home)


func _draw() -> void:
	if not prefs:
		return
	if page=="title":
		_title()
		return
	draw_rect(Rect2(Vector2.ZERO,size),VEIL)
	var root := _root_point()
	if page=="pause":
		_card(root+Vector2(80,34),Vector2(628,706),"ON A BREAK")
	else:
		var titles := {"slots":"SAVE FILES","options":"OPTIONS","controls":"HOW TO PLAY","keys":"KEYBOARD","credits":"CREDITS","erase":"START OVER?"}
		if settings_failed:
			titles.options = "OPTIONS   ·   CHANGES UNSAVED"
			titles.keys = "KEYBOARD   ·   CHANGES UNSAVED"
		_card(root,Vector2(788,778),titles.get(page,""))
	match page:
		"pause":
			words("Automatic saving is on" if notice.is_empty() else notice,root+Vector2(394,699),22,TEAL,1)
		"controls":
			_how(root)
		"keys":
			_keymap(root)
		"options":
			_options()
		"credits":
			_credits(root)
		"slots":
			_slots(root)
		"erase":
			words("Start a new game in save %d?"%(resetting+1),root+Vector2(394,258),35,INK,1)
			words("This replaces your progress on that beach.",root+Vector2(394,325),25,RED,1)
	for i in rows.size():
		var key := rows[i]
		if LABELS.has(key):
			_button(_rect(key),_label(key),selection==i,key=="reset")


func _label(key: String) -> String:
	if key=="orbit" or (key=="continue" and book.orbit.active):
		if book.orbit.finished:
			return "Orbital report"
		if book.orbit.entered:
			return "Resume orbit"
	return LABELS[key]


func _card(p: Vector2, dimensions: Vector2, title: String) -> void:
	box(Rect2(p+Vector2(4,10),dimensions), SHADOW,22)
	box(Rect2(p,dimensions),CREAM,22,5,INK)
	box(Rect2(p+Vector2(5,5),Vector2(dimensions.x-10,74)),TEAL,17)
	draw_rect(Rect2(p+Vector2(5,55),Vector2(dimensions.x-10,31)),TEAL)
	stripe(Rect2(p+Vector2(5,76),Vector2(dimensions.x-10,11)))
	words(title,p+Vector2(dimensions.x*.5,40),39,PAPER,1,DISPLAY)


func _button(r: Rect2, s: String, on: bool, caution := false) -> void:
	var color := (RED if caution else GOLD) if on else PAPER
	box(Rect2(r.position+Vector2(0,4),r.size),INK,10)
	box(r,color,10,3,INK)
	words(s,r.get_center()-Vector2(0,1),29 if r.size.y>=58 else 24,PAPER if on and caution else INK,1)


func _title() -> void:
	draw_texture_rect(_shade,Rect2(Vector2.ZERO,size),false)
	draw_set_transform(_title_pos()+Vector2(-20,1),deg_to_rad(-6.0))
	logo()
	draw_set_transform(Vector2.ZERO)
	for i in rows.size():
		var key := rows[i]
		var r := _rect(key)
		var primary := i==selection
		var text := _label(key)
		if primary:
			box(r.grow(3),INK,10)
			box(r,GOLD,8)
			triangle(r.position+Vector2(28,28),Vector2.RIGHT,10,INK)
		words(text,r.position+Vector2(51,26),33 if primary else 31,INK if primary else CREAM,0,TEXT,0 if primary else 6)
	var footer := notice if not notice.is_empty() else "Save %d   ·   "%(prefs.slot+1)+slot_titles[prefs.slot]
	words(footer,Vector2(38,size.y-32),21,CREAM,0,TEXT,5)
	words("v"+str(ProjectSettings.get_setting("application/config/version")),size-Vector2(38,32),19,CREAM,2,TEXT,5)


func _options() -> void:
	for i in Preferences.NAMES.size():
		var r := _rect(str(i))
		var p := r.position
		var focused := selection==i
		if focused:
			box(r,GOLD,6)
		words(Preferences.NAMES[i],p+Vector2(16,23),24,INK)
		words(prefs.label(i),p+Vector2(503,23),24,INK if focused else TEAL,1)
		for s in [-1,1]:
			var pt := p+Vector2(504+s*162,23)
			draw_circle(pt,16,INK,true,-1,true)
			triangle(pt,Vector2(s,0),8,CREAM)


func _keymap(p: Vector2) -> void:
	var hint := "Select an action, then press a key. Assigned keys swap."
	if listening:
		hint = "Press a key   ·   Esc to cancel"
		if listening in ["vacuum","burst"]:
			hint += "   ·   Backspace to clear"
	if not key_error.is_empty():
		hint = key_error
	words(hint,p+Vector2(394,119),22,TEAL if key_error.is_empty() else RED,1)
	for i in Controls.KEYS.size():
		var action := rows[i].trim_prefix("bind.")
		var rect := _rect(rows[i])
		var on := i==selection
		if on or i%2==0:
			box(rect,GOLD if on else PAPER,6)
		words(Controls.LABELS[action],rect.position+Vector2(15,18),22,INK)
		var label := "Press a key…" if action==listening else Controls.key_name(prefs.keys[action])
		words(label,rect.position+Vector2(677,18),22,INK if on else TEAL,2)


func _how(p: Vector2) -> void:
	words("Vacuum up the dune. Sell your haul at the striped shack.",p+Vector2(394,126),26,TEAL,1)
	words("Buy bigger tools and uncover the island buried underneath.",p+Vector2(394,163),24,INK,1)
	for j in 3:
		words(["Action","Keyboard & mouse","Controller"][j],p+Vector2(60+237*j,223),23,RED)
	var movement := PackedStringArray()
	for action in ["forward","left","back","right"]:
		movement.append(Controls.shortcut(action))
	var compact := "".join(movement).length()==4
	var walk := "Mouse + "+("".join(movement) if compact else " / ".join(movement))
	var labels := [walk,"Left click","Right click",Controls.shortcut("jump"),Controls.shortcut("sprint"),
		Controls.shortcut("crouch"),Controls.shortcut("use"),"Hold "+Controls.shortcut("return"),
		Controls.shortcut("light"),Controls.shortcut("journal"),"Esc"]
	for action in ["vacuum","burst"]:
		if prefs.keys[action]:
			labels[1 if action=="vacuum" else 2] += " / "+Controls.shortcut(action)
	for i in HOW.size():
		if i%2==0:
			box(Rect2(p+Vector2(45,243+i*38),Vector2(698,37)),PAPER,4)
		for j in 3:
			var label: String = labels[i] if j==1 else HOW[i][j / 2]
			var px := mini(22,floori(220*22.0/maxf(1,measure(label,22))))
			words(label,p+Vector2(60+237*j,260+i*38),px,INK)


func _slots(p: Vector2) -> void:
	words("Each file keeps a separate island.",p+Vector2(394,128),25,TEAL,1)
	for i in rows.size():
		var key := rows[i]
		var r := _rect(key)
		if key=="back":
			continue
		var id := int(key.right(1))
		if key.begins_with("load"):
			box(r,GOLD if selection==i else PAPER,10,2)
			words("Save %d"%(id+1),r.position+Vector2(24,36),31,INK,0,DISPLAY)
			words(slot_titles[id],r.position+Vector2(24,81),24,TEAL)
		elif key.begins_with("clear"):
			_button(r,"Start over",selection==i,true)


func _credits(p: Vector2) -> void:
	words("THIS BEACH SUCKS",p+Vector2(394,162),55,INK,1,DISPLAY)
	words("A very small business on a very sandy island",p+Vector2(394,229),25,TEAL,1)
	words("Version "+ProjectSettings.get_setting("application/config/version"),p+Vector2(394,269),20,TEAL,1)
	var lines := ["Made with Godot Engine 4.7 and Blender",
		"Original 3D models and procedural materials",
		"Music and sound effects created with OpenAI Sound",
		"Radio   ·   Checkout / Sunburn / Low Tide",
		"Type   ·   Anton and Barlow Semi Condensed",
		"See the included license files for attribution."]
	for i in lines.size():
		words(lines[i],p+Vector2(394,325+i*48),23,INK,1)
	words("Thanks for cleaning up.",p+Vector2(394,634),30,RED,1)
