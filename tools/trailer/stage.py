"""Cycles insert unit. Sets and product shots reuse the shipped GLB geometry.

The game kit stores linear paint and roughness/metallic in COLOR_0 and
TEXCOORD_0. Preserve the authored split normals and the Y-up shot coordinates.
"""
import json
import math
import struct
from functools import lru_cache
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector as V, Matrix

MODELS = Path(__file__).resolve().parents[2] / "assets" / "models"
S = bpy.context.scene
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def rgb(color):
    if isinstance(color, str):
        return tuple((v / 255) ** 2.2 for v in bytes.fromhex(color)) + (1,)
    return color if len(color) == 4 else (*color, 1)


def link(tree, arg, target):
    if isinstance(arg, bpy.types.NodeSocket):
        tree.links.new(arg, target)
    else:
        target.default_value = arg


def node(tree, typ, args=None, **properties):
    n = tree.nodes.new("ShaderNode" + typ)
    for k, v in properties.items():
        setattr(n, k, v)
    for k, v in (args or {}).items():
        link(tree, v, n.inputs[k])
    return n


def mix(t, a, b, weight, mode="MIX"):
    return node(t, "MixRGB", {0:weight, 1:a, 2:b}, blend_type=mode).outputs[0]


def ramp(t, arg, stops, smooth=False):
    n = node(t, "ValToRGB", {0:arg})
    r = n.color_ramp
    r.interpolation = 'EASE' if smooth else 'LINEAR'
    r.elements.remove(r.elements[-1])
    for i, (pos, col) in enumerate(stops):
        el = r.elements.new(pos) if i else r.elements[0]
        el.position, el.color = pos, rgb(col)
    return n.outputs[0]


def math_node(t, op, *args):
    return node(t, "Math", dict(enumerate(args)), operation=op).outputs[0]


def socket(t, name="Position"):
    return node(t, "NewGeometry").outputs[name]


def fresh(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    dest = node(t, "OutputMaterial").inputs["Surface"]
    return m, t, dest


def lit(t, dest, color, rough=.52, metal=0, **kwargs):
    n = node(t, "BsdfPrincipled", {"Base Color":color, "Roughness":rough,
                                 "Metallic":metal, **kwargs})
    link(t, n.outputs[0], dest)
    return n


@lru_cache(None)
def solid(color, rough=.54, metal=0):
    m, t, dest = fresh(str(color))
    lit(t, dest, rgb(color), rough, metal)
    return m


@lru_cache(None)
def paint(kind):
    m, t, dest = fresh(kind)
    col = node(t, "VertexColor", layer_name="paint").outputs[0]
    props = node(t, "VertexColor", layer_name="finish").outputs[0]
    split = node(t, "SeparateXYZ", {0:props})
    if kind == "toy":
        lit(t, dest, col, .315, .022, **{"Coat Weight":.28, "Coat Roughness":.155})
    elif kind == "motor":
        lit(t, dest, col, math_node(t, "MULTIPLY", split.outputs[0], .79), split.outputs[1],
            **{"Coat Weight":.23, "Coat Roughness":.19})
    elif kind == "haze":
        lit(t, dest, mix(t, col, rgb("84c3d6"), .44), .82)
    else:
        lit(t, dest, col, split.outputs[0], split.outputs[1])
    return m


def add_obj(name, objdata=None, parent=None):
    o = bpy.data.objects.new(name, objdata)
    S.collection.objects.link(o)
    o.parent = parent
    return o


def geometry(name, verts, faces, mat, smooth=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    if mat:
        data.materials.append(mat)
    if smooth:
        data.polygons.foreach_set('use_smooth', np.ones(len(data.polygons), dtype=bool))
    return data


def vertex_color(mesh, name, data):
    attr = mesh.color_attributes.new(name, 'FLOAT_COLOR', 'POINT')
    attr.data.foreach_set("color", np.ascontiguousarray(data, dtype=np.float32).reshape(-1))


@lru_cache(None)
def glb(key, kind):
    raw = (MODELS / f"{key}.glb").read_bytes()
    length = struct.unpack_from("<I", raw, 12)[0]
    js = json.loads(raw[20:20+length])
    offsets = [28+length+v.get('byteOffset', 0) for v in js['bufferViews']]
    def floats(i, width):
        return np.frombuffer(raw, '<f4', js["accessors"][i]['count']*width, offsets[i]).reshape((-1,width))
    pos, norms, finish, color = floats(0,3), floats(1,3), floats(2,2), floats(3,4)
    indices = np.frombuffer(raw, '<u4', js['accessors'][4]['count'], offsets[4]).reshape((-1,3))
    data = geometry(key, pos.tolist(), indices.tolist(), paint(kind), True)
    data.normals_split_custom_set_from_vertices(norms.tolist())
    vertex_color(data, "paint", color)
    values = np.ones_like(color)
    values[:,:2] = finish
    vertex_color(data, "finish", values)
    return data


def pose(obj, position, rot=(0,0,0), size=1, frame=None):
    obj.location = position
    if isinstance(rot, Matrix):
        obj.rotation_euler = rot.to_euler("XYZ", obj.rotation_euler)
    else:
        obj.rotation_euler = tuple(map(math.radians, rot))
    obj.scale = (size,)*3 if isinstance(size,(float,int)) else size
    if frame is not None:
        for field in ("location", "rotation_euler", "scale"):
            obj.keyframe_insert(field, frame=frame)
    return obj


def prop(key, at=(0,0,0), turn=(0,0,0), size=1, mat="paint", parent=None):
    return pose(add_obj(key, glb(key, mat), parent), at, turn, size)


def facing(delta, bank=0):
    # Hold the horizon with +Y up, camera and vacuum both point down -Z.
    back = -V(delta).normalized()
    right = Y.cross(back).normalized()
    return Matrix((right,back.cross(right),back)).transposed() @ Matrix.Rotation(math.radians(bank),3,'Z')


def lens(eye, target, mm, focus=None, stop=3.5, bank=0, frame=None):
    cam = S.camera
    d = cam.data
    d.lens = mm
    d.dof.aperture_fstop = stop
    if isinstance(focus, (float, int)):
        d.dof.focus_distance = focus
    else:
        d.dof.focus_distance = (V(focus or target)-V(eye)).dot((V(target)-V(eye)).normalized())
    if frame is not None:
        d.keyframe_insert("lens", frame=frame)
        d.dof.keyframe_insert("focus_distance", frame=frame)
        d.dof.keyframe_insert("aperture_fstop", frame=frame)
    return pose(cam, eye, facing(V(target)-V(eye), bank), 1, frame)


def area(at, target, size, power, color, height=None):
    light = bpy.data.lights.new("Softbox", "AREA")
    light.shape = 'RECTANGLE' if height else 'DISK'
    light.size = size
    if height:
        light.size_y = height
    light.energy, light.color = power, rgb(color)[:3]
    return pose(add_obj("Softbox",light), at, facing(V(target)-V(at)))


def sun(at, energy=4.2, color="ffe3b5", degrees=5):
    light = bpy.data.lights.new("Sun", "SUN")
    light.energy, light.color = energy, rgb(color)[:3]
    light.angle = math.radians(degrees)
    return pose(add_obj("Sun",light), at, facing(-V(at)))


def setup(width, samples, letterbox=0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    global S
    S = bpy.context.scene
    r = S.render
    r.engine = "CYCLES"
    r.threads_mode = "FIXED"
    r.threads = 4
    r.fps = 30
    r.use_persistent_data = True
    r.resolution_x = width
    r.resolution_y = width*9//16
    r.resolution_percentage = 100
    r.image_settings.file_format = 'PNG'
    r.image_settings.compression = 12
    if letterbox:
        r.use_border = True
        r.border_min_y = letterbox / 1080.0
        r.border_max_y = 1 - r.border_min_y
    r.use_motion_blur = True
    r.motion_blur_shutter = .43
    c = S.cycles
    c.samples = samples
    c.use_denoising = True
    c.denoising_prefilter = "FAST"
    c.denoising_quality = "BALANCED"
    c.use_adaptive_sampling = False
    c.use_light_tree = False
    c.max_bounces = 2
    c.glossy_bounces = 1
    c.diffuse_bounces = 1
    c.caustics_reflective = False
    c.caustics_refractive = False
    c.sample_clamp_indirect = 3
    c.sample_clamp_direct = 16
    c.seed = 783
    c.filter_width = 1.24
    S.view_settings.view_transform = "Khronos PBR Neutral"
    S.view_settings.look = "None"
    S.view_settings.exposure = -.53
    S.world = bpy.data.worlds.new("Sea air")
    S.world.use_nodes = True
    S.camera = add_obj("Camera", bpy.data.cameras.new("Camera"))
    S.camera.data.sensor_width = 36
    S.camera.data.clip_start = .008
    S.camera.data.clip_end = 750
    S.camera.data.dof.use_dof = True
    S.camera.data.dof.aperture_blades = 8
    return S


def plane(name, w, length, at, mat):
    verts = [(-w,0,-length),(-w,0,length),(w,0,length),(w,0,-length)]
    return pose(add_obj(name,geometry(name,verts,[(0,1,2,3)],mat)),at)


def sky(strength=1.15, sun_dir=(-.85,.56,-.92)):
    t = S.world.node_tree
    t.nodes.clear()
    d = node(t, 'VectorMath', {0:node(t,'TexCoord').outputs['Normal'], 1:(-1,-1,-1)}, operation='MULTIPLY').outputs[0]
    h = node(t, "SeparateXYZ", {0:d}).outputs["Y"]
    h = math_node(t,"ADD",h,.03)
    base = ramp(t,h,[(0,(.82,1.27,1.67)),(.108,(.225,1.18,2.43)),(.24,(.035,.74,2.25)),
                   (.65,(.041,.46,1.5)),(1,(.035,.255,.88))])
    shape = node(t,"VectorMath",{0:d,1:(2.5,8,2.5)},operation="MULTIPLY").outputs[0]
    noise = node(t, "TexNoise", {"Vector":shape, "Scale":1.85, "Detail":4.3}).outputs[0]
    clouds = ramp(t,noise,[(.52,(0,0,0)),(.63,(1,1,1))], True)
    intensity = ramp(t,h,[(.025,(0,0,0)),(.115,(1,1,1)),(.55,(.4,.4,.4))])
    c = mix(t,base,(3.4,3.55,3.24,1),math_node(t,"MULTIPLY",clouds,intensity))
    to_sun = node(t,"VectorMath",{0:d,1:V(sun_dir).normalized()},operation="DOT_PRODUCT").outputs['Value']
    glare = ramp(t,to_sun,[(.8,(0,0,0)),(.935,(.44,.32,.11)),(.99,(1.4,1.12,.61)),(.9993,(7,5.5,2.7)),(.9995,(22,20,19))])
    c = mix(t,c,glare,1,"ADD")
    indirect = mix(t,rgb("b5daff"),c,.21)
    ray = node(t,"LightPath")
    show = math_node(t,"MAXIMUM",ray.outputs['Is Camera Ray'],ray.outputs['Is Glossy Ray'])
    color = mix(t,indirect,c,show)
    bg = node(t,"Background", {"Color":color,"Strength":strength})
    link(t,bg.outputs[0],node(t,"OutputWorld").inputs[0])


def water(depth, shore):
    m,t,dest = fresh("Lagoon")
    p = socket(t)
    z = node(t,"SeparateXYZ",{0:p}).outputs['Z']
    scale = node(t,"VectorMath",{0:p,1:(.67,1,2.7)},operation="MULTIPLY").outputs[0]
    n = node(t, "TexNoise", {"Vector":scale,"Scale":.78,"Detail":3.55,"Roughness":.54}).outputs[0]
    distance = math_node(t,"MULTIPLY",-.048,math_node(t,"ADD",z,-shore))
    d = math_node(t,"ADD",distance,math_node(t,'MULTIPLY',.11,n))
    reef = ramp(t,d,[(0,"74faed"),(.18,"30e2d3"),(.41,"009eab"),(.8,"037d98"),(1,"036a9d")])
    foam = ramp(t,d,[(0,(1,1,1)),(.063,(.91,.91,.91)),(.074,(.14,.14,.14)),(.092,(0,0,0))])
    surface = mix(t, reef,rgb("f2ffff"),foam)
    normal = node(t,"Bump",{"Height":n,"Strength":.55,"Distance":.113}).outputs[0]
    lit(t,dest,surface,.182,.03,Normal=normal,IOR=1.225)
    return plane("Sea",260,258,(0,depth,-209),m)


def sand():
    m,t,dest=fresh("Sunlit sand")
    p = socket(t)
    n = node(t, "TexNoise", {"Vector":p,"Scale":381,"Detail":2.35,"Roughness":.51}).outputs[0]
    stripes = node(t,"TexWave",{"Vector":p, "Detail":3, "Distortion":5, "Scale":2.21,
                                 "Detail Scale":1.55},bands_direction="Z").outputs["Fac"]
    base = ramp(t,n,[(.1,"b27839"),(.4,"dc9e53"),(.59,"ffd98e"),(.75,"fff5df")])
    color = mix(t, base, rgb("f9d991"),math_node(t,"MULTIPLY",stripes,.32))
    height = math_node(t,"ADD",n,math_node(t,"MULTIPLY",stripes,.21))
    bump = node(t,"Bump",{"Height":height,"Strength":.26,"Distance":.0017}).outputs[0]
    lit(t,dest,color,.78,Normal=bump)
    return m


def grain_mesh(name, centers, size, rng):
    n = len(centers)
    # Irregular sugar-like quartz. Accents catch the sun at grazing angles.
    v = np.array([[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1],
                  [-1,1,-1],[1,1,-1],[1,1,1],[-1,1,1]])
    f = np.array([[0,1,2,3],[7,6,5,4],[4,5,1,0],[5,6,2,1],[6,7,3,2],[7,4,0,3]])
    faces = (np.arange(n)[:,None,None]*8+f).reshape((-1,4))
    local = v[None,:,:] * rng.uniform(.72,1.2,(n,8,3))
    rotations = rng.normal(size=(n,3,3))
    q,_ = np.linalg.qr(rotations)
    verts = (centers[:,None,:]+(local @ q)*size[:,None,None]).reshape((-1,3))
    data = geometry(name,verts.tolist(),faces.tolist(),paint("grain"))
    palette = np.array([rgb(h) for h in ["f7c476","fce4b5","d18b51","fbcc7c","fff4db","b46e40"]])
    col = palette[rng.choice(len(palette),n,p=[.31,.2,.11,.235,.12,.025])]
    vertex_color(data, "paint", np.repeat(col,8,axis=0))
    paint_data = np.ones_like(col)
    paint_data[:,0] = rng.uniform(.17,.61,n)
    paint_data[:,1] = rng.uniform(0,.35,n)
    vertex_color(data,"finish",np.repeat(paint_data,8,axis=0))
    return add_obj(name, data)


def beach(shore=-2.9, depth=-.24, center=(0,0)):
    # Low rings of sand, ripples and a gently sloping waterline.
    x0,z0 = center
    def field(x,z):
        radius = np.hypot(x-x0,z-z0)
        disturbed = .027*np.exp(-((radius-.196)/.084)**2)
        ripples = .005*np.cos(20*z+6*x+.65*np.sin(x*11))
        mild = .021*np.sin(4*x-1.6*z) * np.sin(z*3-.8)
        return (disturbed+ripples+mild+.045*np.sin(x*5+.75*z)*np.minimum(.7,radius)
                +np.minimum(0,z-shore+depth*3)/3.0 + .008*np.sin(46*x-14*z)*np.exp(-radius*7))
    n,k = 210,180
    x_axis = np.linspace(-1,1,n)
    z_axis = np.linspace(-1,1,k)
    x,z = np.meshgrid(x0+x_axis*1.93+(x_axis**7)*12,
                      z0+z_axis*2.08+(z_axis**5)*max(-shore,2.6))
    v = np.stack((x,field(x,z),z),axis=-1).reshape((-1,3))
    ids = np.arange(n*k).reshape((k,n))[:-1,:-1].ravel()
    f = np.stack((ids,ids+n,ids+n+1,ids+1),axis=1)
    add_obj("Sand",geometry("Sand",v.tolist(),f.tolist(),sand(),True))
    rng = np.random.default_rng(59)
    for count,span in ((8600,.76),(4700,.345)):
        x = rng.uniform(-span,span,count)+x0
        z = rng.uniform(-span,span,count)+z0
        pos = np.stack((x,field(x,z)-.00046,z),axis=-1)
        grain_mesh("Grains",pos,rng.uniform(.00044,.0021,count),rng)
    water(depth,shore)


def shape(name,verts,faces,mat,parent,at,angle=(0,0,0)):
    o = add_obj(name,geometry(name,verts,faces,mat),parent)
    return pose(o,at,angle)


def box(name,at,size,color,parent=None,bevel=0,rough=.44):
    a,b,c = V(size)*.5
    verts = [(x,y,z) for z in (-c,c) for y in (-b,b) for x in (-a,a)]
    faces = [(4,5,7,6),(0,2,3,1),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)]
    o = shape(name,verts,faces,solid(color,rough),parent,at)
    if bevel:
        edge = o.modifiers.new("Edge", 'BEVEL')
        edge.width, edge.segments = bevel, 3
        edge.harden_normals = True
    return o


def disc(name,at,radius,thick,color,parent,axis="Z"):
    v = []
    n = 48
    for z in (-thick/2,thick/2):
        v.extend([(radius*math.cos(2*i*math.pi/n),radius*math.sin(2*i*math.pi/n),z) for i in range(n)])
    f = [(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    f.extend([tuple(reversed(range(n))),tuple(range(n,n*2))])
    return shape(name,v,f,solid(color),parent,at,(90,0,0) if axis=="Y" else (0,0,0))


def vacuum(tier, clip=False):
    """Assemble the handheld, from public game meshes at 1:1 scale."""
    rig = add_obj(f"Vacuum {tier}")
    prop(f"motor_{(tier+1)//2}",mat="motor",parent=rig)
    prop(f"mouth_{tier}",mat="motor",parent=rig)
    hub = add_obj("Meter",parent=rig)
    pose(hub,V((0,.079,.047))+V((0,.762,.648)).normalized()*.0168,(-49.61,0,0))
    needle = add_obj("Needle",parent=hub)
    box("Indicator",(0,.018,0),(.0045,.043,.0016),"f92713",needle,.00032)
    needle.rotation_euler.z = math.radians(115)
    if tier<4:
        w,h = [(.076,.043),(.163,.045),(.208,.066),(.311,.065)][tier]
        z = [-.5359,-.5385,-.5429,-.5429][tier]
        box("Lip",(0,-.002,z),(w,h,.002),"263545",rig,.00058)
        box("Intake",(0,-.002,z-.00135),(w-.005,h-.006,.0014),"050c15",rig,.00031)
        for i in [-2,-1,0,1,2]:
            box("Fin",(i*w*.154,-.002,z-.002),(w*.013,h-.004,.0015),"21303c",rig)
    else:
        radius = .083+(tier-4)*.012
        for i,col in enumerate(("662b2d","341f28","10202e","061320")):
            disc("Intake",(0,0,-.514-.0012*i),radius*(.875-.119*i),.0014,col,rig)
    spring = None
    if clip:
        stand = add_obj("Foot",parent=rig)
        stand.location=(-.004,.095,-.082)
        for r,h,lift,col in [(.024,.01,.004,"303952"),(.019,.005,.01,"ffa720")]:
            disc("Clip",(0,lift,0),r,h,col,stand,"Y")
        spring = add_obj("Spring",parent=stand)
        spring.location.y=.009
        for i in range(3):
            disc("Pin",(0,.006+i*.006,0),.009,.003,"bfc5c3",spring,"Y")
        disc("Pin",(0,.017,0),.005,.033,"485366",spring,"Y")
        prop("find_duck",(.001,.046,-.002),(0,-71,-4),.193,"toy",parent=spring)
    return rig,needle,spring
