extends Resource
## The 10,242 vertices of a subdivided icosahedron are the tile centres.
## The dual cells have almost equal areas and no seam or pole singularity.
## Tile IDs are part of the save format. The same baked mesh and adjacency
## table drive every orbit. Per-player depths belong to the contract.

const COUNT := 10242
const EDGE := 0.037
const ATLAS := 128
const MAP := preload("res://assets/earth.res")
const PATH := "res://assets/globe.res"

@export var axes := PackedVector3Array()
@export var adjacent: Array[PackedInt32Array] = []
@export var land := PackedByteArray()
@export var mesh: ArrayMesh
static var _shared: Resource
static var _texture: ImageTexture


static func shared():
	if not _shared:
		_shared = load(PATH)
	return _shared


static func relief() -> ImageTexture:
	# The climb and the playable planet sample the same map. One copy
	# keeps coastlines aligned and avoids a second mip chain and upload.
	if not _texture:
		var mip := MAP.duplicate() as Image
		mip.generate_mipmaps()
		_texture = ImageTexture.create_from_image(mip)
	return _texture


static func at_degrees(latitude: float, longitude: float) -> Vector3:
	var h := deg_to_rad(latitude)
	var a := deg_to_rad(longitude)
	return Vector3(cos(h)*sin(a),sin(h),cos(h)*cos(a))


static func uv(at: Vector3) -> Vector2:
	return Vector2(.5+atan2(at.x,at.z)/TAU,.5-asin(clampf(at.y,-1,1))/PI)


static func terrain(at: Vector3) -> Color:
	var p := uv(at)
	return MAP.get_pixel(posmod(int(p.x*2048),2048),clampi(int(p.y*1024),0,1023))


func nearest(at: Vector3, start := -1) -> int:
	# Greedy walk on a convex triangulation. Most consecutive pointer
	# positions are on the same tile or one of its six neighbours.
	var best := maxi(start,0)
	var score := axes[best].dot(at)
	if start<0 or score<.8:
		for i in 12:
			var dot := axes[i].dot(at)
			if dot>score:
				score = dot
				best = i
	while true:
		var prev := best
		for i in adjacent[prev]:
			var dot := axes[i].dot(at)
			if dot>score:
				score = dot
				best = i
		if prev==best:
			return best
	return -1


static func texel(id: int) -> Vector2:
	return Vector2((id%ATLAS)+.5,(id/ATLAS)+.5)/float(ATLAS)
