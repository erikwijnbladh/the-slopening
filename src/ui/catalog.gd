extends RefCounted
## The sheet starts with the stock vacuum, followed by every shop tier in
## Career order. Use the same stats the player and the suction beam use.

const Career := preload("res://src/play/career.gd")
const Player := preload("res://src/play/player.gd")
const Part := Career.Part
const TILE := Vector2i(480,304)
const SIDES := 6

const PRODUCTS := [
	Career.TOOLS,
	["","The Pail","Lunchbox","Carry-on","Laundry Day","The Hopper","Overhead Bin",
		"Garage Sale","The Duplex","Bulk Order","Freight Class","The Landfill"],
	["","Desk Fan","Hair Dryer","Outboard","The Cyclone","Jet Engine"],
	Career.BOOTS,
	["","Static Shock","Power Cut","Brownout","Blackout"]
]
const COPY := [
	["Great for one cracker.","Check under the cushions.","Finds the other one.",
		"Garage sold separately.","Trees have been warned.","Keep away from pools.",
		"Burrows in seconds.","For indoor use only.","Boarding group one.",
		"Do not point at the moon."],
	["","Shovel sold separately.","May contain shells.","Fits under your seat.",
		"Check the pockets first.","Takes sand to go.","Mind your head.",
		"Fits the garage too.","Two bins. One landlord.","No need for a second trip.",
		"Allow six weeks for delivery.","Visible from space."],
	["","Blows in reverse.","Dries hair at fifty paces.","Boat sold separately.",
		"Has its own weather.","Cleared for takeoff."],
	["","Skip the walk home.","The air counts as ground.","Please land between flights.",
		"Goodbye, gravity."],
	["","A little extra pull.","The lights might flicker.","Sorry, neighbours.",
		"Who needs streetlights?"]
]


static func wanted(book: Career) -> String:
	return PRODUCTS[book.target][book.levels[book.target]+1] if book.target>=0 else ""


static func region(part: int, tier: int) -> Rect2i:
	var index := tier
	for i in part:
		index += Career.COSTS[i].size()
	return Rect2i(Vector2i(index%SIDES,index/SIDES)*TILE,TILE)


static func stats(book: Career, part: int, tier: int) -> Array:
	match part:
		Part.NOZZLE:
			return ["%d cm"%roundi(200*Career.RADII[tier]),"CUT WIDTH",
				"%.2f m"%book.reach(tier),"REACH"]
		Part.BIN:
			var capacity: float = Career.CAPACITY[tier]
			return [str(Career.CAPACITY[tier])+" m³","CAPACITY",
				Career.dollars(roundi(capacity*Career.RATES[0])),"FULL OF DRY SAND"]
		Part.MOTOR:
			return ["%d ms"%roundi(1000*Career.CADENCE[tier]),"CUT DELAY",
				"%.2f m"%book.reach(book.levels[Part.NOZZLE],tier),"REACH"]
		Part.BOOTS:
			var benefit: Array = [[],["Yes","RETURN TRIP"],["2","JUMPS"],
				["%.1f s"%(1.0/Player.THRUST_BURN),"JET FUEL"],["Endless","JET FUEL"]][tier]
			return ["%.2f m/s"%Player.walking_speed(tier),"WALK SPEED"] + benefit
		Part.PULSE:
			return ["%.2f m"%(book.radius()*2*Career.SURGE[tier]),"BLAST WIDTH",
				"%d s"%book.recharge(tier),"RECHARGE"]
	return []
