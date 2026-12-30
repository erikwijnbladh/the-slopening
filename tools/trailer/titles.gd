## Transparent title and optical glints. Stage in the same design units and
## typefaces as src/ui/drawing.gd. Render at twice the delivery scale.
extends SceneTree

const Drawing := preload("res://src/ui/drawing.gd")
const LENGTH := 150
var args := OS.get_cmdline_user_args()
var viewport := SubViewport.new()


class Lettering extends Drawing:
	var frame := 0
	var vertical := false

	func reveal(start:float,duration:float) -> float:
		var u:=clampf((frame-start)/duration,0,1)-1
		return 1+2.32*u*u*u+1.32*u*u


	func punch(start:float) -> float:
		var t:=maxf(0,frame-start)
		return sin(t*.63)*exp(-t*.205)


	func stage(at:Vector2,s:Vector2,turn:float=0,slide:=Vector2.ZERO) -> void:
		var a:=.021*sin((frame-6.0)/27)-.114
		var b:=a+deg_to_rad(turn)
		var unit:=1.795+.015*sin(frame/19.0)
		var p:=Vector2(492,519)+Vector2(0,6.6*sin(frame/19.0))
		if vertical:
			unit=1.891+.023*sin(frame/19.0)
			p=Vector2(494,519)+Vector2(0,6.6*sin(frame/19.0))
		var pos:=p+((at+slide-Vector2(216,141))*unit).rotated(a)-(at*unit*s).rotated(b)
		draw_set_transform(pos,b,unit*s)


	func _draw() -> void:
		var sun:=Vector2(368,73)
		if frame>4:
			var rise:=reveal(4,17)
			stage(sun,Vector2.ONE*rise,-46*(1-rise)+frame*.27)
			for i in 12:
				var d:=Vector2.from_angle(i*TAU/12)
				draw_line(sun+d*74,sun+d*94,INK,15,true)
				draw_line(sun+d*74,sun+d*94,GOLD,8,true)
			draw_circle(sun,68,INK,true,-1,true)
			draw_circle(sun,61,GOLD,true,-1,true)
			draw_circle(sun,48,Color("ffab30"),true,-1,true)

		if frame>0:
			var show_this:=reveal(0,10)
			stage(Vector2(65,39),Vector2.ONE*show_this,-19*(1-show_this),Vector2(-97,-22)*(1-show_this))
			draw_rect(Rect2(7,15,113,51),RED)
			words("THIS",Vector2(65,39),43,CREAM,1,DISPLAY,6,INK)

		for i in 2:
			if frame<=3+10*i:
				continue
			var start:=3+10*i
			var pop:=reveal(start,13)
			var pos:=Vector2(0,125+i*126)
			var swing:=punch(30)
			var s:=Vector2(1+swing*.031,1-swing*.047)*pop
			stage(pos+Vector2(213,0),s,(1-pop)*(-11.0+19.5*i),Vector2(-204+i*168,54+i*75)*(1-pop))
			var line:="BEACH" if i==0 else "SUCKS"
			words(line,pos+Vector2(4,12),149,RED,0,DISPLAY,22,INK)
			words(line,pos+Vector2(1,7),149,RED,0,DISPLAY,12,INK)
			words(line,pos,149,CREAM if i==0 else GOLD,0,DISPLAY,10,INK)
		draw_set_transform(Vector2.ZERO)
		# A quick catchlight on the shades and on the two enamel edges.
		if vertical:
			spark(Vector2(280,1012),35,14,54)
			spark(Vector2(628,1001),38,11,30)
			spark(Vector2(818,188),23,18,53)
			spark(Vector2(576,767),48,14,44)
			spark(Vector2(735,1027),54,11,45)
			spark(Vector2(120,387),57,13,39)
			spark(Vector2(309,1493),65,16,32)
			return
		spark(Vector2(1291,312),37,16,56)
		spark(Vector2(1735,391),42,11,30)
		spark(Vector2(876,728),30,16,55)
		spark(Vector2(956,658),33,12,29)
		spark(Vector2(142,347),27,21,49)
		spark(Vector2(779,205),47,20,45)
		spark(Vector2(825,438),68,23,36)
		spark(Vector2(143,827),98,22,39)
		spark(Vector2(1002,840),121,17,28)
		spark(Vector2(1478,344),119,12,34)


	func spark(p:Vector2,when:int,span:int,radius:float) -> void:
		var k:=(frame-when)*2.0/span
		if absf(k)>=1:
			return
		var pts:=PackedVector2Array()
		var r:=radius*(1-k*k)
		for j in 40:
			var a:=j*TAU/40
			pts.append(p+r*Vector2(.65*cos(a)**3,sin(a)**3).rotated(.37*k+.16))
		draw_colored_polygon(pts,Color("fffeeb"))
		draw_circle(p,r*.092,Color.WHITE,true,-1,true)


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	if args.is_empty() or DirAccess.make_dir_recursive_absolute(args[0])!=OK:
		push_error("Specify a writable output directory")
		quit(1)
		return
	var proof:=args.has("proof")
	var vertical:=args.has("phone")
	var extent:=Vector2i(1080,1920) if vertical else Vector2i(1920,1080)
	viewport.size=extent if proof else extent*2
	viewport.size_2d_override=extent
	viewport.size_2d_override_stretch=true
	viewport.disable_3d=true
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var art:=Lettering.new()
	art.vertical=vertical
	viewport.add_child(art)
	var printed:=0
	var keys:=[0,5,11,16,23,29,37,48,70,97,119,145]
	if vertical:
		keys=[0,5,11,16,20,23,26,29,31,35,37,44,48,52,54,60,65,69]
	for i in (71 if vertical else LENGTH):
		if proof and not i in keys:
			continue
		art.frame=i
		art.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var file:=args[0].path_join("title-%04d.png"%i)
		var img:=viewport.get_texture().get_image()
		if not proof:
			img.resize(extent.x,extent.y,Image.INTERPOLATE_LANCZOS)
		if img.save_png(file)!=OK:
			push_error("Could not save "+file)
			quit(1)
			return
		printed+=1
	print("Printed ",printed," title frames")
	quit()
