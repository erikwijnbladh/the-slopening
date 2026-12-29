extends RefCounted

const NAMES := ["Sundae Club","Rescue 03","The Lido","The Rind","Slow Boat","Drift Inn"]
const MODELS := ["sundae_cart","rescue_hut","pool","rind","tour_boat","drift_inn"]
const POSITIONS := [
	Vector3(-0.88,0.0,21.28),Vector3(-11.42,0.0,14.4),
	Vector3(-11.78,0.0,2.1),Vector3(12.1,0.0,8.52),
	Vector3(6.11,0.0,-16.53),Vector3(0,0,-4.67)
]
const ROTATIONS := [-14.0,27.0,0.0,-32.0,-8.0,0.0]
const AWARDS := [70,225,600,800,1250,2500]
const RADII := [2.4,3.8,5.7,4.6,5.3,8.65]
const HEIGHTS := [2.8,6.52,4.5,6.3,5.66,11.58]
const ROOMS := [
	AABB(Vector3(-7.45,0,-2.4),Vector3(5.15,9.55,4.8)),
	AABB(Vector3(2.30,0,-2.4),Vector3(5.15,9.55,4.8)),
	AABB(Vector3(-2.43,3.46,-2.895),Vector3(4.86,9.99,5.79))
]


static func in_wall(p: Vector3) -> bool:
	for room: AABB in ROOMS:
		if room.has_point(p-POSITIONS[5]):
			return true
	return false
