"""Physical Saturn reflection in the duck's curved sunglasses.

Only glossy rays see the little solar system. The model tracks the reflection
direction of the right-hand lens, moving into view when the duck turns back.
All geometry uses stage.py's Y-up camera coordinates.
"""
import math
from math import cos, sin, tau

import numpy as np
from mathutils import Vector as V, Matrix

import stage as st
from inserts import st_smooth as ease


def mirror(center, parent):
    # A shallow spherical cap clipped to a rounded rectangular frame.
    vertices = []
    faces = []
    angle = math.radians(center*58)
    w, h, curve = .084, .062, .403
    rows, cols = 14, 22
    for j in range(rows+1):
        for i in range(cols+1):
            x = w * (2*i/cols-1)
            y = h * (2*j/rows-1)
            edge = max(0,abs(y)-h+.019)
            x *= 1-(.019-math.sqrt(max(0,.019**2-edge**2)))/w
            z = .066-(x*x+y*y)/(2*curve)
            vertices.append((center+x*cos(angle)-y*sin(angle),y*cos(angle)+x*sin(angle),z))
            index = len(vertices)-1
            if i and j:
                faces.append((index-cols-2,index-cols-1,index,index-1))
    mat, tree, out = st.fresh("Blue mirror")
    st.lit(tree,out,st.rgb("112737"),.044,.79,**{"Coat Weight":.35,"Coat Roughness":.038})
    return st.add_obj("Polarised",st.geometry("Lens",vertices,faces,mat,True),parent)


def hidden(name, vertices, faces, colors, mat, parent):
    mesh = st.geometry(name,vertices,faces,mat,True)
    st.vertex_color(mesh,"reflect",colors)
    obj = st.add_obj(name,mesh,parent)
    obj.visible_camera = obj.visible_diffuse = obj.visible_shadow = False
    obj.visible_transmission = obj.visible_volume_scatter = False
    return obj


def stripes(parent, mat):
    n, m = 128, 88
    faces, verts, paint = [], [], []
    sun = V((.28,.88,-.36)).normalized()
    for j in range(m+1):
        lat = math.pi*(j/m-.5)
        height = sin(lat)
        a = sin(height*23.4)+.48*cos(height*44.2)
        b = .5+.5*min(1,max(-1,a))
        color = np.array((1.,.345+.466*b,.113+.355*b))
        if abs(height)>.71:
            color = color*.54+np.array((.147,.265,.32))
        if .09 < height < .155 or -.435 < height < -.342:
            color = color*.5+np.array((.031,.057,.11))
        for i in range(n):
            angle = tau*i/n
            p = V((cos(lat)*sin(angle),height,cos(lat)*cos(angle)))
            verts.append(tuple(p))
            tilt = p.dot(sun)
            light = (.21+.90*ease((tilt+.17)/.79))*(1.+.13*sin(j*.989))
            atmosphere = max(0.,1.-abs(p.z))**4
            c = light*color+(.08+.538*atmosphere)*np.array((.36,.665,1.))
            paint.append((*c,1.))
            if j:
                k, q = j*n+i, j*n+(i+1)%n
                faces.append((k-n,q-n,q,k))
    hidden("Gas giant",verts,faces,paint,mat,parent)
    verts, faces, paint = [], [], []
    for inside, outside, color in [(1.13,1.25,"79bbd6"),(1.27,1.44,"ffe3a1"),
                                   (1.45,1.61,"fff3cc"),(1.69,1.79,"d88143"),
                                   (1.81,1.86,"ffda91")]:
        for i in range(n+1):
            a = tau*i/n
            light = .81+.22*cos(a+.72)
            for radius in (inside,outside):
                verts.append((radius*sin(a),0,radius*cos(a)))
                paint.append(tuple(c*light for c in st.rgb(color)))
            k = len(verts)-1
            if i:
                faces.append((k-3,k-1,k,k-2))
    hidden("Ice rings",verts,faces,paint,mat,parent)


def pinpricks(parent, mat):
    rng = np.random.default_rng(2160)
    verts, faces, colors = [], [], []
    for j in range(63):
        x,y = rng.uniform((-7.51,-3.09),(3.43,3.09))
        tint = st.rgb("bddfff" if j%3 else "ffe8bd")
        radius = rng.uniform(.024,.06) * (1.7 if j%6==0 else .58)
        k = len(verts)
        for i in range(8):
            a = tau*i/8
            r = radius*(.41 if i%2 else 1.91)
            verts.append((x+r*sin(a),y+1.23*r*cos(a),-1.42))
            colors.append(tint)
        faces.append(tuple(range(k,k+8)))
    hidden("Starlight",verts,faces,colors,mat,parent)


def rig(shades):
    mirror(.11,shades)
    mirror(-.11,shades)
    mat, tree, out = st.fresh("Last light")
    if hasattr(mat,"cycles"):
        mat.cycles.emission_sampling = 'NONE'
    color = st.node(tree,"VertexColor",layer_name="reflect").outputs[0]
    paint = st.node(tree,"Emission",{"Color":color,"Strength":1.})
    st.link(tree,paint.outputs[0],out)
    space = st.add_obj("Through the looking glass")
    stripes(space,mat)
    pinpricks(space,mat)

    def follow(i, eye, phase=None):
        moment = i if phase is None else phase
        world = shades.parent.parent.matrix_basis @ shades.parent.matrix_basis @ shades.matrix_basis
        p = world @ V((.11,0,.066))
        n = (world.to_3x3() @ st.Z).normalized()
        cam = (V(eye)-p).normalized()
        ray = (2*n.dot(cam)*n-cam).normalized()
        horizontal = world.to_3x3() @ st.X
        right = (horizontal-ray*ray.dot(horizontal)).normalized()
        up = ray.cross(right)
        # Match the game's tilted rings. The reflected miniature has real
        # parallax between the two lenses and between the globe and rings.
        roll = math.radians(24.6-.046*(moment-105))
        basis = Matrix((right,up,ray)).transposed() @ Matrix.Rotation(roll,3,"Z")
        basis = basis @ Matrix.Rotation(.337,3,"X")
        amount = ease((moment-73)/40)
        dx = 1.86*(1-ease((moment-71)/34))-.024-.041*ease((moment-108)/39)
        dy = .105*(1-amount)-.003+.011*sin(moment*.068)
        distance = .438
        st.pose(space,p+(ray+right*dx+up*dy)*distance,basis,distance*(.0001+.208*ease((moment-71)/17)),i)
        value = paint.inputs["Strength"]
        value.default_value = (22.7+2.48*amount)*ease((moment-77)/22)
        value.keyframe_insert("default_value",frame=i)

    return follow
