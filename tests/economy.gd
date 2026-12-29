extends SceneTree
## Deterministic playthrough of the actual volume, loot and prices. This robot
## sweeps the nearest exposed columns from south to north. Its seconds are a
## pacing model, not a claim about a human's play time or a performance test.

const Sand := preload("res://src/world/sand.gd")
const Career := preload("res://src/play/career.gd")
const Places := preload("res://src/world/locations.gd")
const Resort := preload("res://src/world/resort.gd")


class Cache extends "res://src/world/finds.gd":
	func _show_if_exposed(_id: int) -> void:
		pass

	func _take(id: int) -> void:
		if kinds[id]!=TUFT:
			book.bonus += VALUES[kinds[id]]
		book.finds[id] = true


var field := Sand.new()
var money := Career.new()
var cache := Cache.new()
var resort := Resort.new()
var rng := RandomNumberGenerator.new()
var seconds := 0.0
var surge_time := 0.0
var income := 0
var pulls := 0
var collapses := 0
var total_caved := 0
var max_gap := 0
var peak := 0
var last_buy := 0
var best := 0
var hits := 0
var upgrades := 0
var policy := 0
var start: int
var previous := Vector2(0,25)


func _initialize() -> void:
	start = Time.get_ticks_msec()
	if OS.get_cmdline_user_args().size():
		policy = OS.get_cmdline_user_args()[0].to_int()
	rng.seed = 1234567 + policy
	field.generate()
	cache.build(money,field,null)
	resort.field = field
	resort.book = money
	resort.progress.resize(Places.POSITIONS.size())
	for i in Places.POSITIONS.size():
		resort.anchors.append(resort._sample_points(i))
	print("Volume: %.0f m³. %d items. Buying policy %d." % [field.full*Sand.PER_UNIT,cache.kinds.size(),policy])
	for j in 45000:
		var col := _target()
		if col<0 or field.cleared()>=Career.FINAL_AT:
			break
		var highest := _top(field.columns[col])
		var p := Vector3((col%Sand.ROW-1)*Sand.STEP-Sand.HALF,highest*Sand.STEP,(col/Sand.ROW-1)*Sand.STEP-Sand.HALF)
		var dist := previous.distance_to(Vector2(p.x,p.z))
		seconds += maxf(0,(dist-money.reach()*.78)/(5.3+money.levels[3]))
		previous = Vector2(p.x,p.z)
		var surge := money.pulse_radius()>0 and seconds>=surge_time and money.fullness()<.60
		var r := money.pulse_radius() if surge else money.radius()
		if surge:
			surge_time = seconds+10-money.levels[4]
			money.bursts+=1
		var depth := field.initial_height(p)-p.y
		var center := p+Vector3.UP*(.108-r*(.27 if surge else .10))
		var amount := field.scoop(center,r)
		assert(amount>0,"A visible surface sample must yield a cut")
		money.add_sand(amount,depth)
		cache.sweep(center,r)
		if field.fallen.size()>0:
			cache.collapsed()
			total_caved += field.fallen_units
			collapses += 1
		resort.after_cut(p,r if field.fallen.is_empty() else 70.0)
		field.dirty.clear()
		seconds += money.interval()*1.45
		hits+=1
		pulls+=1
		if money.fullness()>=1:
			_sale()
		if j%800==0:
			print("  Bite %d, %.1f%% (%d ms)"%[j,100*field.cleared(),Time.get_ticks_msec()-start])
		assert(field.full-field.mass==money.sold+money.sand_units)
	if money.sand_units>0:
		_sale()
	print("FINAL %.1f%%, %d upgrades, %d sales, %d hits, %d surges, %d collapses (%.1f m³), %d sites, %d souvenirs, $%d earned. Longest gap %d sales, most hits/bin %d. Model %.1f minutes. CPU %dms."%[
		100*field.cleared(),upgrades,money.sales,hits,money.bursts,collapses,total_caved*Sand.PER_UNIT,
		money.stamps.size(),cache.count_special(),income,max_gap,peak,seconds/60.0,Time.get_ticks_msec()-start])
	print("Levels ",money.levels,". Cash left $",money.cash)
	cache.free()
	resort.free()
	quit(0 if field.cleared()>=Career.FINAL_AT and money.stamps.size()>=4 else 1)


func _top(mask: int) -> int:
	var height := 0
	while mask>1:
		height += 1
		mask >>= 1
	return height


func _target() -> int:
	if hits<1:
		return 85+Sand.ROW*155
	var here := Vector2i(((previous+Vector2.ONE*Sand.HALF)/Sand.STEP).round())+Vector2i.ONE
	var chosen := -1
	var score := 0.0
	var spread := 1.0+money.radius()*3
	for trial in 14:
		var x := here.x+rng.randi_range(-ceili(spread),ceili(spread))
		var z := here.y+rng.randi_range(-ceili(spread),ceili(spread))
		var col := x+z*Sand.ROW
		if col<=0 or col>=Sand.PLANE or field.columns[col]==0:
			continue
		var s := _top(field.columns[col])+rng.randf_range(.1,2.4)
		if s>score:
			chosen = col
			score = s
	if chosen<0:
		var distance := INF
		for i in Sand.PLANE:
			if not field.columns[i]:
				continue
			var d := Vector2i(i%Sand.ROW,i/Sand.ROW).distance_squared_to(here)
			if d<distance:
				distance = d
				chosen = i
	return chosen


func _sale() -> void:
	var gained := money.sell()
	income += gained
	var purchases := []
	for j in 12:
		var aim := -1
		var weight := -1.0
		for i in 5:
			var price := money.price(i)
			if price<0 or money.cash<price:
				continue
			var bias: float = [[1.6,1.4,1.2,.72,.83],[3.6,.68,1.6,.56,1.28],[.82,2.8,.85,1.24,.55]][policy][i]
			var score := bias/price
			if score>weight:
				weight=score
				aim=i
		if aim < 0:
			break
		assert(money.buy(aim))
		purchases.append(Career.PARTS[aim])
		upgrades+=1
		max_gap = maxi(max_gap,money.sales-last_buy)
		last_buy = money.sales
	peak = maxi(peak,pulls)
	var walk := previous.distance_to(Vector2(5,26))/5.1
	seconds += 3.8+1.5*purchases.size()+(walk if money.levels[3]==0 else .7)
	if purchases or money.sales%12==0:
		print("%3d %5.2fm  %6.2f%%  $%5d  %3d hits  %s  %s" % [money.sales,seconds/60.0,field.cleared()*100,gained,pulls,money.levels,purchases])
	pulls = 0
