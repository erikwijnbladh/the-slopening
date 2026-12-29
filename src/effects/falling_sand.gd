extends Node3D
## Show the actual detached surfaces on large cave-ins. Each piece pivots
## around its own center, tumbles under gravity and curves into the intake.
const LIMIT := 160
var pieces: Array[Shard] = []


class Shard:
	var node: MeshInstance3D
	var center: Vector3
	var spin: Vector3
	var velocity: Vector3
	var age: float
	var life: float


func scatter(meshes: Array[Mesh], rng: RandomNumberGenerator) -> void:
	for mesh in meshes:
		if pieces.size()>=LIMIT:
			break
		var shard := Shard.new()
		shard.node = MeshInstance3D.new()
		shard.node.mesh = mesh
		shard.center = mesh.get_aabb().get_center()
		shard.spin = Vector3(rng.randfn(),rng.randfn(),rng.randfn()).limit_length(2.5)
		shard.velocity = Vector3(rng.randfn(),-.58,rng.randfn())*.77
		# The lower stories move first.
		shard.age = -maxf(0.0,shard.center.y*.009)-rng.randf_range(0,.068)
		shard.life = rng.randf_range(1.09,1.43)
		pieces.append(shard)
		add_child(shard.node)


func clear() -> void:
	for part in pieces:
		part.node.hide()
		part.node.queue_free()
	pieces.clear()


func tick(dt: float, mouth: Vector3) -> void:
	for i in range(pieces.size()-1,-1,-1):
		var part := pieces[i]
		part.age += dt
		if part.age<=0:
			continue
		var t := part.age/part.life
		if t>=1:
			part.node.hide()
			part.node.queue_free()
			pieces.remove_at(i)
			continue
		var point := part.center+part.velocity*part.age+Vector3.DOWN*4.9*part.age**2
		point.y = maxf(.35,point.y)
		var pull := smoothstep(.19,1,t)
		var size := (1.0-smoothstep(.04,1,t))*minf(1.0,point.distance_to(mouth)*.245)
		var basis_at := Basis.from_euler(part.spin*part.age**1.6).scaled(Vector3.ONE*maxf(.001,size))
		# Mesh vertices are in island coordinates. Rotate the offset as
		# well so the pivot stays at the center instead of the island origin.
		part.node.transform = Transform3D(basis_at,point.lerp(mouth,pull)-basis_at*part.center)
