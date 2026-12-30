## Portrait cameras for the short. Record the world and the hand in a tall
## window so the lens can keep both the find and the intake in view.
extends "res://tools/trailer/beach.gd"


class Counter extends "res://src/ui/shop.gd":
	# Use the live shop's row, book, sale text and animated product card.
	# Place the two parts one above the other for the vertical cut.
	var source

	func _draw() -> void:
		if not source or not source.visible:
			return
		book = source.book
		income = source.income
		message = source.message
		selected = source.selected
		spent = source.spent
		bump = source.bump
		motion = source.motion
		draw_rect(Rect2(Vector2.ZERO,size),VEIL)
		var unit := size.x/900.0
		draw_set_transform(Vector2(51,242)*unit,0,Vector2.ONE*unit)
		box(Rect2(3,10,WIDTH,271),SHADOW,20)
		box(Rect2(0,0,WIDTH,271),CREAM,20,5,INK)
		box(Rect2(5,5,WIDTH-10,104),TEAL,15)
		draw_rect(Rect2(5,77,WIDTH-10,30),TEAL)
		stripe(Rect2(5,95,WIDTH-10,10))
		words("UPGRADES",Vector2(31,47),45,CREAM,0,DISPLAY)
		var dollars := Career.dollars(book.cash)
		coin(Vector2(WIDTH-64-measure(dollars,39,DISPLAY),48),19)
		words(dollars,Vector2(WIDTH-32,48),39,PAPER,2,DISPLAY)
		var info := "Sand and finds sold   +"+Career.dollars(income)
		words(info if message.is_empty() else message,Vector2(32,128),23,TEAL)
		_item(0)
		# The poster uses its own absolute transform on the 720 by 1280 canvas.
		_poster(Vector2(360,750))


var counter := Counter.new()
var layer := CanvasLayer.new()


func player_view(fov:=69.0) -> void:
	super.player_view(fov)
	p.hand.position = Vector3(-.081,-.106,-.168)


func go() -> void:
	root.content_scale_size = Vector2i(720,1280)
	await super.go()


func snap(key:String, frame:int) -> void:
	if key=="buy":
		if frame==0:
			root.add_child(layer)
			layer.layer=25
			layer.add_child(counter)
			counter.set_process(false)
			counter.source=game.shop
			game.shop.modulate.a=0.0
		counter.show()
		counter.queue_redraw()
	elif key=="shack":
		if frame>=33:
			return
		cam.fov=83-2.8*frame/32.0
	elif key=="first":
		if frame<6 or frame>=60:
			return
	elif key=="sweeper":
		counter.hide()
		game.shop.modulate.a=1.0
		if frame>=40:
			return
	elif key=="boat":
		if frame>52:
			return
		p.camera.fov=79.0
		p.hand.position=Vector3(-.113,-.128,-.207)
	elif key=="tunnel":
		if frame<26:
			return
		p.camera.fov=76.0
		p.hand.position=Vector3(-.104,-.123,-.183)
	elif key=="returning":
		if frame<73:
			return
		cam.fov=71.0
	else:
		return
	await super.snap(key,frame)
