## Buy every item from the real counter with an exact budget. Match the
## displayed product, picture and stats to the part that was fitted.
extends SceneTree

const Game := preload("res://src/main.gd")
const Career := Game.Career
const Shop := Game.Shop
const Catalog := Shop.Catalog
var failed := 0
var used := {}


func _initialize() -> void:
	call_deferred("go")


func verify(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed += 1


func check_product(shop: Shop, part: int, tier: int) -> void:
	var name: String = Catalog.PRODUCTS[part][tier]
	var copy: String = Catalog.COPY[part][tier]
	var tile := Catalog.region(part,tier)
	verify(not used.has(tile),name+" has its own picture")
	used[tile] = true
	verify(not name.is_empty() and not copy.is_empty(),name+" has a description")
	verify(shop.measure(name.to_upper(),44,Shop.DISPLAY)<=Shop.CARD.x-32,name+" title fits")
	verify(shop.measure(copy,24)<=Shop.CARD.x-32,name+" caption fits")
	verify(shop.measure(name,23)+shop.measure("Ready at shack",22)<296,name+" fits under the cash counter")
	verify(Rect2i(Vector2i.ZERO,Shop.SHEET.get_size()).encloses(tile),name+" inside sheet")
	var stats := Catalog.stats(shop.book,part,tier)
	verify(stats.size()==4,name+" has two labeled stats")
	for i in 2:
		verify(shop.measure(stats[2*i],34,Shop.DISPLAY)<183,name+" numbers fit")
		verify(shop.measure(stats[2*i+1],20)<183,name+" units fit")


func go() -> void:
	var game := Game.new()
	game.testing = true
	root.add_child(game)
	var shop := game.shop
	var book := game.book
	game.enter_shop()
	for glyph in "→³·…°":
		verify(Shop.TEXT.has_char(glyph.unicode_at(0)),"Bundled text font covers "+glyph)
	shop.selected = Shop.NAMES.size()
	verify(shop.preview()==Vector2i.ZERO,"Leaving shows starter gear")
	check_product(shop,0,0)
	shop.selected = 0
	verify(Catalog.stats(book,0,1)==["73 cm","CUT WIDTH","4.56 m","REACH"],"First upgrade numbers")
	var accept := InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	shop.handle(accept)
	verify(book.levels[0]==0 and book.target==0 and book.shortfall()==15,"Track an unaffordable part")
	shop.handle(accept)
	verify(book.target==-1,"Select again to stop tracking")
	shop.handle(accept)
	var next := InputEventAction.new()
	next.action = "ui_down"
	next.pressed = true
	shop.handle(next)
	verify(shop.preview()==Vector2i(1,1) and shop.message.is_empty(),"Moving clears a stale shortfall")
	shop.handle(accept)
	verify(book.target==1 and Catalog.wanted(book)=="The Pail","Switch to another tracked upgrade")
	book.cash = 2
	book.bonus = 9
	verify(book.shortfall()==1,"Include cash and unsold finds")
	var saved := book.to_dict()
	var loaded := Career.new()
	verify(loaded.load_dict(saved) and loaded.target==1,"Remember the target between trips")
	saved.target = Career.PARTS.size()
	verify(not loaded.load_dict(saved),"Reject out-of-range target")
	saved.erase("target")
	verify(loaded.load_dict(saved) and loaded.target==-1,"Older beaches have no target")
	game.resume()
	book.bonus += 6
	game.enter_shop()
	verify(book.shortfall()==0 and shop.selected==1,"Highlight the tracked bin even with nozzle money")
	for part in Career.PARTS.size():
		var count: int = Career.COSTS[part].size()
		for tier in range(1,count+1):
			book.cash = book.price(part)
			shop.selected = part
			var item := Vector2i(part,tier)
			verify(shop.preview()==item,"Next item "+str(item))
			check_product(shop,part,tier)
			var before := Catalog.stats(book,part,tier)
			if tier%2:
				# Click without a preceding motion event.
				shop.selected = Shop.NAMES.size()
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				click.position = shop.origin()+shop._row(part).get_center()
				shop.handle(click)
			else:
				shop.handle(accept)
			verify(book.cash==0 and book.levels[part]==tier,"Purchased "+str(item))
			verify(shop.preview()==item and shop.spent==part and shop.bump>0,"Just fitted "+str(item))
			if tier==1 and part==0:
				verify(book.target==1 and book.shortfall()==12,"Buying a different part keeps the goal")
			if tier==1 and part==1:
				verify(book.target==-1,"Buying the goal stops tracking")
				shop.handle(accept)
				verify(book.target==-1,"Double click cannot track the next tier by accident")
			verify(Catalog.stats(book,part,book.levels[part])==before,"Stats match after fitting")
			shop._process(Shop.BUMP_TIME+.01)
			verify(shop.preview()==Vector2i(part,mini(tier+1,count)),"Next preview after fitting "+str(item))
		shop.handle(accept)
		verify(shop.preview()==Vector2i(part,count) and book.levels[part]==count,"Keep final item")
	verify(used.size()==34,"All 33 upgrades plus the stock vacuum")
	verify(Catalog.stats(book,4,4)==["12.60 m","BLAST WIDTH","6 s","RECHARGE"],"Final surge uses fitted nozzle")
	verify(Catalog.stats(book,0,9)[2]=="%.2f m"%book.reach(),"Final nozzle uses fitted motor")
	game.prefs.values[6] = 0
	game.prefs.apply(game,false,false)
	verify(shop.motion==0,"Still motion setting disables the purchase bounce")
	print("Shop previews: ",failed," failures.")
	quit(1 if failed>0 else 0)
