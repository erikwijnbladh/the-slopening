extends Node3D
## At the bottom of the dust bag, a single grain of sand.
## Zoom in far enough and the beach is right there on top of it.

const Art := preload("res://src/world/art.gd")
const Mascot := preload("res://src/effects/mascot.gd")
const NOISE := preload("res://assets/noise.png")
var duck: MeshInstance3D
var shades := MeshInstance3D.new()
var paint := ShaderMaterial.new()
var _rest := Vector3.ZERO
var _angle := 0.


func _ready() -> void:
	paint.shader = preload("res://assets/shaders/vacuum.gdshader")
	paint.set_shader_parameter("hand",false)
	paint.set_shader_parameter("noise_tex",NOISE)
	paint.set_shader_parameter("daylight",1.24)
	var island := Art.add(self,"globe_cove",Vector3(.0,-.091,.0),-12.,.9)
	island.material_override = paint
	island.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var chip := MeshInstance3D.new()
	chip.mesh = _sand()
	chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chip.material_override = paint
	add_child(chip)
	duck = Art.add(self,"find_duck",Vector3(.112,.155,.224),-29.,1.16)
	duck.material_override = paint
	duck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	duck.add_child(shades)
	Mascot.fit_glasses(shades,paint)
	_rest = shades.position
	_angle = shades.rotation.x
	hide()


func _sand() -> ArrayMesh:
	# Facets with a crooked girdle and a small cluster of darker inclusions.
	var rng := RandomNumberGenerator.new()
	rng.seed = 871343
	var levels := [[-.065,.495],[-.194,.523],[-.398,.402],[-.5,.146],[-.524,.0]]
	var prev := PackedVector3Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in levels.size():
		var ring := PackedVector3Array()
		for j in 11:
			var a := TAU*j/11.+row*.155
			var r: float = levels[row][1]*rng.randf_range(.882,1.103)
			var p := Vector3(cos(a)*r,-.51,sin(a)*r*.945)
			if row<4:
				p.y = levels[row][0]+rng.randf_range(-.033,.033)
			ring.append(p)
		if row>0:
			for j in 11:
				var k := (j+1)%11
				var tint := Color("ffcb73").lerp(Color("b6511d"),rng.randf_range(.015,.417)+.119*row)
				var rgb := tint.srgb_to_linear()
				st.set_color(rgb)
				st.set_uv(Vector2(.308,.13))
				# The final ring is a single point. One triangle closes
				# each wedge and keeps the underside watertight.
				st.add_vertex(prev[j])
				st.add_vertex(ring[k])
				st.add_vertex(prev[k])
				if row<4:
					st.set_color(rgb.lightened(.084))
					st.add_vertex(prev[j])
					st.add_vertex(ring[j])
					st.add_vertex(ring[k])
		prev = ring
	st.generate_normals()
	return st.commit()


func tick(elapsed: float, movement: float) -> void:
	visible = elapsed>=1.563
	if not visible:
		return
	var approach := smoothstep(2.19,3.376,elapsed)
	var growth := lerpf(.016,1.176,approach*approach)
	scale = Vector3.ONE*growth
	rotation = Vector3(.195+.073*cos(elapsed*1.94)*movement,
			(.43*sin(1.47*elapsed)-2.94*(1.-approach))*movement,-.121+.087*movement*sin(elapsed*1.66))
	position = Vector3(.0,.018+.033*sin(elapsed*2.7)*movement,0.)
	var drop := smoothstep(3.43,3.768,elapsed)
	var t := maxf(0.,elapsed-3.768)
	var hit := exp(-t*7.)*sin(t*22.)
	duck.rotation = Vector3(.078+.11*hit*movement,-.5+.109*sin(2.5*elapsed)*movement,.073)
	shades.visible = elapsed>3.44
	shades.position = _rest+Vector3.UP*(.83*(1.-drop)+.058*absf(hit)*movement)
	shades.rotation = Vector3(_angle-.141*hit,0.,-.23*(1.-drop)+.091*hit)
