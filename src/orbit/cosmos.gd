extends RefCounted
## Once the Sun goes in, the bag tears. Each bright knot is a collection
## of stars, then of galaxies. Clearing a knot widens the vortex itself.
## The stage and one byte per knot fit in the original save header.

enum Phase { DOCKED, MILKY_WAY, UNIVERSE, CLEAN }
const COUNTS := [0,8192,4096,0]
const NAMES := ["","Milky Way","Universe",""]
const BANDS := [0.,.0625,.164,.3125,.54,.73]
const OPENING := [.034,.044,.058,.075,.103,.154]
const LOAD := [8,12,17,25,41,68]
const SPEED := [.133,.122,.114,.10,.091,.081]
const READY := .926
const BURST := 2.71
const RECHARGE := 3.72
const LIGHT_YEARS := [
	[],
	["3,200","4,400","6,400","8,200","11,000","16,500"],
	["3 billion","4 billion","5.8 billion","7.5 billion","10 billion","15 billion"]
]

var phase := Phase.DOCKED
var taken := PackedByteArray()
var emptied := 0
var grade := 0
var time := 0.0
var first_time := 0.0


func live() -> bool:
	return phase==Phase.MILKY_WAY or phase==Phase.UNIVERSE


func progress() -> float:
	if not live():
		return float(phase==Phase.CLEAN)
	return float(emptied)/taken.size()


func ready() -> bool:
	return live() and emptied>=ceili(READY*COUNTS[phase])


func next() -> bool:
	if phase!=Phase.DOCKED and not ready():
		return false
	if phase==Phase.MILKY_WAY:
		first_time = time
	phase += 1
	emptied = 0
	grade = 0
	taken.resize(COUNTS[phase])
	taken.fill(0)
	return true


func diameter() -> String:
	return LIGHT_YEARS[phase][grade]+" light years"


func collect(ids: PackedInt32Array) -> int:
	if not live() or ready():
		return 0
	var old := emptied
	for i in ids:
		if not taken[i]:
			taken[i] = 1
			emptied += 1
	_regrade()
	return emptied-old


func _regrade() -> void:
	if not live():
		return
	var ratio := progress()
	while grade+1<BANDS.size() and ratio>=BANDS[grade+1]:
		grade += 1


func snapshot() -> Dictionary:
	return {"phase":phase,"taken":taken.duplicate(),"time":time,"first":first_time}


func restore(data: Dictionary) -> bool:
	var stage = data.get("phase")
	if not stage is int or stage<Phase.DOCKED or stage>Phase.CLEAN:
		return false
	for key in ["time","first"]:
		var t = data.get(key)
		if not t is float or not is_finite(t) or t<0. or t>=1.e10:
			return false
	if data.first>data.time or (stage<Phase.UNIVERSE and data.first!=0.):
		return false
	if stage==Phase.DOCKED and data.time!=0.:
		return false
	var marks = data.get("taken")
	if not marks is PackedByteArray or marks.size()!=COUNTS[stage]:
		return false
	var count := 0
	for flag in marks:
		if flag>1:
			return false
		count += flag
	phase = stage
	taken = marks.duplicate()
	emptied = count
	time = data.time
	first_time = data.first
	grade = 0
	_regrade()
	return true
