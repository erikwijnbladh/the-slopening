extends SceneTree
## Shoot through both fields from the actual default view. This uses the
## same cone, cadence and surge limits as the player. Aiming here is instant.
const Job := preload("res://src/orbit/contract.gd")
const Cosmos := Job.Cosmos
const Field := preload("res://src/orbit/constellation.gd")
var job := Job.new()
var clock := 0.
var total := 0


func _initialize() -> void:
	assert(not job.extend() and not job.complete())
	job.active = true
	job.entered = true
	for body in 3:
		job.depth.fill(Job.STRATA)
		job.removed = Job.TOTAL
		job.stage_time = 1.
		job.elapsed += 1.
		assert(job.settle())
	assert(not job.complete() and job.finished)
	var old := job.snapshot()
	old.erase("cosmos")
	assert(job.restore(old))
	assert(job.cosmos.phase==Cosmos.Phase.DOCKED)
	for stage in [Cosmos.Phase.MILKY_WAY,Cosmos.Phase.UNIVERSE]:
		assert(job.extend() and job.cosmos.phase==stage)
		assert(not job.extend())
		var sky := job.cosmos
		sky.emptied = 1
		assert(job.progress_text() in ["0.012%","0.024%"])
		assert(job.progress_text() in job.save_label())
		sky.emptied = ceili(sky.taken.size()*Cosmos.READY)-1
		assert(not sky.ready() and job.progress_text()=="92.5%")
		sky.emptied += 1
		assert(sky.ready() and job.progress_text()=="92.6%")
		sky.emptied = 0
		harvest()
	assert(job.extend() and job.complete() and not job.extend())
	assert(job.cosmos.first_time>0. and job.cosmos.time>job.cosmos.first_time)
	assert(not job.cosmos.live() and job.cosmos.progress()==1.)
	round_trip()
	print("Deep space verified with %d pulls and %.1f seconds of suction."%[total,clock])
	quit()


func round_trip() -> void:
	var save := job.snapshot()
	var copy := Job.new()
	assert(copy.restore(save) and copy.snapshot()==save)
	assert(copy.cosmos.emptied==job.cosmos.emptied and copy.cosmos.grade==job.cosmos.grade)
	if job.cosmos.live():
		save.cosmos.taken[0] = 2
		assert(not copy.restore(save) and job.cosmos.taken[0]<=1)
	for invalid in [{"time":-1.0},{"phase":4},{"taken":PackedByteArray([0])},
			{"time":INF},{"time":null},{"first":job.elapsed+12.}]:
		var broken := job.snapshot()
		broken.cosmos.merge(invalid,true)
		assert(not copy.restore(broken) and copy.snapshot()==job.snapshot())


func harvest() -> void:
	var sky := job.cosmos
	var field := Field.new(sky)
	var eye := job.orientation.inverse()*Vector3.BACK*3.08
	var line := (Vector3.ZERO-eye).normalized()
	var limit := sky.taken.size()
	assert(field.points.size()==limit and field.colors.size()==limit and field.widths.size()==limit)
	var twin := Field.new(sky)
	assert(twin.points==field.points and twin.colors==field.colors)
	assert(not field.aim(eye,-line) and not field.pull())
	assert(not field.aim(eye,eye.normalized().cross(Vector3.UP).normalized(),true))
	round_trip()
	var grades := 0
	var hits := 0
	var first := clock
	var pos := 0
	while not sky.ready():
		while sky.taken[pos]:
			pos = (pos+1)%limit
		line = (field.points[pos]-eye).normalized()
		var burst := job.charge>=1.
		var grade := sky.grade
		assert(field.aim(eye,line,burst))
		assert(not sky.taken[field.aim_id] and field.rake.has(pos))
		var amount := field.pull()
		assert(amount==field.rake.size() and sky.taken[pos] and amount>0)
		assert(amount<=Cosmos.LOAD[grade]*(6 if burst else 1))
		assert(field.pull()==0)
		var t: float = Cosmos.SPEED[sky.grade]
		if burst:
			job.charge = 0.
		clock += t
		job.elapsed += t
		sky.time += t
		job.stage_time += t
		job.charge = minf(1.,job.charge+t/Cosmos.RECHARGE)
		hits += 1
		if grade!=sky.grade:
			round_trip()
			grades += 1
			var target := field.next_target(eye,line)
			assert(target>=0 and not sky.taken[target])
			assert(field.aim(eye,(field.points[target]-eye).normalized()))
			assert(not sky.diameter().is_empty())
		assert(hits<=limit)
	assert(grades==Cosmos.BANDS.size()-1)
	assert(sky.taken.count(1)==sky.emptied and sky.progress()>=Cosmos.READY)
	assert(not sky.collect(PackedInt32Array([0])))
	total += hits
	print("%s · %d groups · %d pulls · %.1fs"%[Cosmos.NAMES[sky.phase],sky.emptied,hits,clock-first])
	round_trip()
