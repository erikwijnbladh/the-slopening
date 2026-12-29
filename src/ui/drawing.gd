extends Control
## Canvas units are relative to a 1600 × 900 viewport. Expand keeps the
## controls inside the shorter edge on ultrawide and taller displays.

const Controls := preload("res://src/play/controls.gd")
const DISPLAY := preload("res://assets/fonts/Anton-Regular.ttf")
# The installed OS fonts need not contain the shop and map arrows.
const TEXT := preload("res://assets/fonts/interface.tres")
const INK := Color("123340")
const SHADOW := Color("101e27c9")
const CREAM := Color("fff7db")
const PAPER := Color("fffbea")
const GOLD := Color("ffce40")
const RED := Color("ee5137")
const TEAL := Color("007f83")
const PALE := Color("bbefdf")
const VEIL := Color("08293699")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func measure(s: String, px: int, font: Font = TEXT) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func words(s: String, p: Vector2, px: int, color: Color = PAPER, align := 0, font: Font = TEXT, outline := 0, edge := SHADOW) -> void:
	# align 0, 1, 2 = left, centre, right. The origin is at mid height.
	var at := p + Vector2(-0.5 * align * measure(s,px,font), (font.get_ascent(px)-font.get_descent(px))*0.5)
	at = at.round()
	if outline:
		draw_string_outline(font, at + Vector2(0,1.8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, edge)
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func box(rect: Rect2, color: Color, radius := 6, line := 0, edge := INK) -> void:
	var shape := StyleBoxFlat.new()
	shape.bg_color = color
	shape.set_corner_radius_all(radius)
	if line:
		shape.set_border_width_all(line)
		shape.border_color = edge
	draw_style_box(shape, rect)


func keycap(p: Vector2, key: String, tint := PAPER, px := 22) -> float:
	var w := maxf(measure(key,px)+18,px+12)
	box(Rect2(p.x,p.y-17,w,38), INK, 7)
	box(Rect2(p.x+1,p.y-17,w-2,34), tint, 7, 2)
	words(key,p+Vector2(w*.5,-1),px,INK,1)
	return w


func coin(p: Vector2, radius: float) -> void:
	draw_circle(p+Vector2(0,2),radius+2,SHADOW,true,-1,true)
	draw_circle(p,radius,Color("d98026"),true,-1,true)
	draw_circle(p-Vector2(0,2),radius-1,GOLD,true,-1,true)
	draw_arc(p-Vector2(0,2),radius-4,-PI,0,20,Color("ffe994"),2.4,true)
	words("$",p-Vector2(0,2),int(radius*1.25),Color("9e4f1b"),1,DISPLAY)


func triangle(p: Vector2, dir: Vector2, extent: float, color: Color) -> void:
	var s := dir * extent
	draw_colored_polygon([p+s,p-s*0.68+s.orthogonal()*.76,p-s*.36,p-s*.68-s.orthogonal()*.76],color)


func stripe(rect: Rect2) -> void:
	draw_rect(rect,RED)
	for i in floori(rect.size.x / 34.0):
		var p := rect.position+Vector2(i*34.0,0)
		var lower := Vector2(7.0,rect.size.y)
		draw_colored_polygon([p,p+Vector2(16,0),p+Vector2(16,0)+lower,p+lower],CREAM)


func logo(compact := false) -> void:
	# Beach hut lettering, with a dimensional painted edge and a little sun.
	var sun := Vector2(368,73)
	for i in 12:
		var d := Vector2.from_angle(i*TAU/12)
		draw_line(sun+d*74,sun+d*94,INK,15,true)
		draw_line(sun+d*74,sun+d*94,GOLD,8,true)
	draw_circle(sun,68,INK,true,-1,true)
	draw_circle(sun,61,GOLD,true,-1,true)
	draw_circle(sun,48,Color("ffab30"),true,-1,true)
	if compact:
		draw_rect(Rect2(1,-23,196,86),RED)
		words("THIS",Vector2(99,16),72,CREAM,1,DISPLAY,8,INK)
	else:
		draw_rect(Rect2(7,15,113,51),RED)
		words("THIS",Vector2(65,39),43,CREAM,1,DISPLAY,6,INK)
	for j in 2:
		var text := "BEACH" if j==0 else "SUCKS"
		var pos := Vector2(0,125+j*126)
		words(text,pos+Vector2(4,12),149,RED,0,DISPLAY,22,INK)
		words(text,pos+Vector2(1,7),149,RED,0,DISPLAY,12,INK)
		words(text,pos,149,CREAM if j==0 else GOLD,0,DISPLAY,10,INK)
