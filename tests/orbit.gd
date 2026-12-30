extends SceneTree
## The actual vacuum and economy. The pilot works down each column before
## moving on, hits the surge on cooldown and trades when the bin fills up.
const Contract := preload("res://src/orbit/contract.gd")
const Drill := preload("res://src/orbit/drill.gd")
const Grid := preload("res://src/orbit/grid.gd")
var job := Contract.new()
var drill := Drill.new(job)
var elapsed := 0.0
var charge := 1.0
var start := 0.0
var first := true
var shopping := [0,1,2,3]
var detail := false
var visits := 0
var last_purchase := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	detail = "log" in args
	if "cheapest" in args:
		shopping = [1,3,2,0]
	test_counter()
	test_sales()
	test_picks()
	test_restore()
	job.entered = true
	job.active = true
	for body in Contract.NAMES.size():
		simulate(body)
		assert(job.relics==body+1)
		assert(job.finished==(body==Contract.Body.SUN))
	test_restore()
	print("Vacuumed the whole solar route in %d pulls and %d sales. %.1f scripted minutes."%[job.pulls,job.sales,elapsed/60])
	quit()


func test_counter() -> void:
	var test := Contract.new()
	assert(test.progress_text()=="0.0%")
	var last := test.progress_text()
	for i in 30:
		test.take_tile(i,1)
		var label := test.progress_text()
		assert(label!=last and label in test.save_label())
		if i==0:
			assert(label=="0.003%")
		last = label
	test.removed = Contract.FINISH-1
	assert(not test.final_pull() and test.progress_text()=="93.9%")
	test.removed += 1
	assert(test.final_pull() and test.progress_text()=="94.0%")


func test_sales() -> void:
	var test := Contract.new()
	assert(test.next_upgrade()==29)
	test.take_tile(0,1)
	assert(test.auto_sell()==0 and test.cargo==1)
	# With the first four parts installed it takes multiple bins to buy
	# the next part. On the exact price boundary the choice is manual.
	test.ranks.assign([1,1,1,1])
	assert(test.next_upgrade()==164)
	for i in range(1,test.capacity()):
		test.take_tile(i,1)
	assert(test.auto_sell()==83 and test.cash==83 and test.cargo==0)
	assert(not test.auto_sell())
	test.cash = 81
	for i in range(test.capacity(),2*test.capacity()):
		test.take_tile(i,1)
	assert(not test.auto_sell() and test.cash==81 and test.pay==83)
	assert(test.sell()==83 and test.buy(Contract.Part.BIN))
	test.ranks.assign(Contract.TIER_LIMIT)
	for i in range(200,201+test.capacity()):
		test.take_tile(i,1)
	assert(test.next_upgrade()==-1 and test.auto_sell()==641)
	assert(test.cash==641 and test.cargo==0)
	for id in Grid.COUNT:
		for layer in Contract.STRATA:
			test.take_tile(id,1)
	assert(test.final_pull() and test.auto_sell()==0)
	assert(test.settle() and test.next_upgrade()>0)


func test_picks() -> void:
	var sea := drill.grid.nearest(Grid.at_degrees(8,-164))
	var at := drill.grid.axes[sea]
	assert(not drill.aim(at*3,at))
	assert(not drill.aim(at*3,at.cross(Vector3.UP).normalized()))
	for i in 3:
		assert(drill.aim(at*3,-at) and drill.target==sea)
		assert(is_equal_approx(drill.point.length(),Contract.RADII[i]))
		assert(drill.pull(false)==Contract.RATES[0][i])
		assert(drill.rake==PackedInt32Array([sea]))
	assert(drill.aim(at*3,-at) and drill.target!=sea)
	assert(job.take_tile(sea,1)==0 and job.removed==3)
	assert(not job.buy(0))
	assert(job.sell()==7 and job.cash==7 and job.sell()==0)
	assert(not job.buy(-1) and not job.buy(4))
	test_restore()
	job = Contract.new()
	drill = Drill.new(job)


func test_restore() -> void:
	var save := job.snapshot()
	var copy := Contract.new()
	assert(copy.restore(save))
	assert(copy.removed==job.removed and copy.snapshot()==save)
	for key in save:
		var bad := save.duplicate()
		bad[key] = null
		assert(not copy.restore(bad))
	for invalid in [{"body":3},{"depth":PackedByteArray()},{"times":[-3]},
			{"orientation":Quaternion(NAN,0,0,1)},{"ranks":[40,0,0,0]},
			{"zoom":1.1},{"elapsed":-1.0},{"cargo":-1}]:
		var bad := save.duplicate()
		bad.merge(invalid,true)
		assert(not copy.restore(bad))
	save.depth[17] = 4
	assert(not copy.restore(save))
	assert(job.depth[17]<=3)


func shop() -> void:
	var amount := job.sell()
	assert(amount>0)
	var purchases := []
	for i in 14:
		var chosen := -1
		for p in shopping:
			if job.price(p)<=0 or job.price(p)>job.cash:
				continue
			if chosen<0 or (shopping[0]==1 and job.price(p)<job.price(chosen)):
				chosen = p
		if chosen<0:
			break
		purchases.append(Contract.PARTS[chosen])
		assert(job.buy(chosen))
	assert(not purchases.is_empty())
	visits += 1
	last_purchase = job.progress()
	if detail:
		print("  %.2f%% · %d pulls · %d sales · $%dM · %s · balance %d"%[
				job.progress()*100,job.pulls,job.sales,amount,str(purchases),job.cash])
	if first:
		first = false
		assert(not purchases.is_empty() and elapsed<15)
	elapsed += 2.2+purchases.size()*.95


func trade_if_full() -> void:
	if job.fullness()>=1 and not job.final_pull():
		var before := job.pay
		assert(not drill.pull(false) and job.pay==before)
		var gain := job.auto_sell()
		if gain==0:
			shop()
		else:
			assert(gain==before and not job.cargo and not job.pay)


func simulate(body: int) -> void:
	start = elapsed
	var pulls := job.pulls
	var sales := job.sales
	var before := visits
	var ranks := job.ranks.duplicate()
	assert(job.body==body and job.removed==0 and job.fullness()==0.0)
	if body==Contract.Body.SATURN:
		# A segment behind the planet must be occluded. Aim straight down
		# through an exposed ring and test collection across the seam.
		assert(drill.aim(Vector3(0,1,3),Vector3(0,-1,-4.5).normalized()))
		assert(drill.target>=0 and drill.ring==-1)
		for i in Contract.RINGS:
			var at := Drill.ring_at(i)
			if not job.rings[i]:
				assert(drill.aim(at+Vector3.UP*2,Vector3.DOWN))
				assert(drill.ring==i and drill.pull(i==0)>0)
				elapsed += job.interval()
				trade_if_full()
		assert(job.rings.count(1)==Contract.RINGS)
		assert(not drill.aim(Drill.ring_at(0)+Vector3.UP*2,Vector3.DOWN))
		test_restore()
	var id := 0
	var max_pieces := 0
	var first_sale_at := -1
	while not job.final_pull():
		while job.depth[id]>=Contract.STRATA:
			id = (id+1)%Grid.COUNT
		var axis := drill.grid.axes[id]
		assert(drill.aim(axis*3,-axis) and drill.target==id)
		var pulse := job.pulse()>0 and charge>=1
		var previous := job.removed
		var paid := drill.pull(pulse)
		assert(paid>0 and job.removed-previous==drill.rake.size())
		max_pieces = maxi(max_pieces,drill.rake.size())
		if pulse:
			charge = 0.0
		charge = minf(charge+job.interval()/job.recharge(),1.0)
		elapsed += job.interval()
		trade_if_full()
		if first_sale_at<0 and job.sales>sales:
			first_sale_at = job.pulls-pulls
		if job.pulls%487==0:
			test_restore()
		if job.depth[id]>=Contract.STRATA:
			elapsed += .2
		assert(job.pulls<60000)
	test_restore()
	assert(job.next_upgrade()==-1 and last_purchase>.50 and last_purchase<.93)
	assert(visits-before<=14)
	job.stage_time = elapsed-start
	job.elapsed = elapsed
	assert(job.settle())
	assert(not job.settle())
	print("%s · %d pulls to sale · %.1f min · %d pulls · %d visits · %d auto · last part %.1f%% · %s → %s · saved $%dM · peak %d pieces"%[
			Contract.NAMES[body],first_sale_at,(elapsed-start)/60.0,job.pulls-pulls,
			visits-before,job.sales-sales-(visits-before)-1,last_purchase*100,str(ranks),str(job.ranks),job.cash,max_pieces])
	for i in Contract.PARTS.size():
		assert(job.price(i)!=0)
	assert(max_pieces>520 and first_sale_at<240)
	test_restore()
