"""Macro match cuts. Use the same materials, motion blur and lens as inserts."""

from math import cos, exp, pi, radians, sin

import bpy
import numpy as np
from mathutils import Vector as V

import inserts
from inserts import st_smooth as ease
import stage as st


def wings():
    """Soft light from the sky, two gold edges and a moving strip reflection."""
    st.sky(.27,(-.84,.12,.43))
    st.area((-.48,.6,-.64),(0,0,-.3),.91,9.1,"ffe5ce",.39)
    st.area((-.14,.72,.01),(0,0,-.15),.77,5.5,"addbff",.17)
    st.area((.12,.032,.44),(0,0,-.153),.42,8.2,"ffb745")
    st.area((.53,.042,-.497),(0,0,-.374),.66,11.3,"54faff",.095)
    st.area((-.18,-.36,-.58),(0,0,-.31),.48,1.3,"ff592a",.057)
    st.area((0,-.04,-.96),(0,0,-.42),.22,.78,"77d9ff",.57)
    key = st.area((-.38,.14,-.24),(0,0,-.22),.063,1.6,"c7ffff",.37)
    return key


def cyclorama():
    """Continuous submerged-blue photographic sweep and floating motes."""
    m, tree, dest = st.fresh("Sweep")
    p = st.socket(tree)
    length = st.node(tree,"VectorMath",{0:p,1:(.26,1.18,.46)},operation="MULTIPLY").outputs[0]
    offset = st.node(tree,"VectorMath",{0:length,1:(-.52,-.094,-.147)},operation="ADD").outputs[0]
    height = st.node(tree,"VectorMath",{0:offset},operation="LENGTH").outputs["Value"]
    color = st.ramp(tree,height,[(.25,"42d6e2"),(.6,"096585"),(.885,"042d44"),(1,"031622")],True)
    glow = st.node(tree,"Emission", {"Color":color, "Strength":1.1})
    st.link(tree,glow.outputs[0],dest)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1.86,location=(0,0,-.3))
    bg = bpy.context.object
    bg.data.materials.append(m)
    bg.visible_shadow = False
    bg.visible_glossy = False
    bg.visible_diffuse = False
    rng = np.random.default_rng(59)
    for k in range(3):
        dust = st.grain_mesh("Dust",rng.uniform((.2,-.44,-.7),(.94,.43,.65),(420,3)),
                             rng.uniform(.00055,.0036,420),rng)
        st.pose(dust,(0,-.1,0),(0,0,0),1,-1)
        st.pose(dust,(-.036*k,.13+.07*k,.08*k),(0,7,0),1,65)


def rotor(rig, rank):
    """The camera sees the inside of a part hidden from the player's side."""
    radius = .083+.012*(rank-4)
    fan = st.add_obj("Impeller",parent=rig)
    fan.location.z = -.519
    st.disc("Throat",(0,0,.001),radius*.74,.001,"05131f",fan)
    for k in range(10):
        angle = k*pi*.2
        blade = st.add_obj("Blade root",parent=fan)
        blade.rotation_euler.z = angle
        verts = []
        for j in range(7):
            u = j/6
            r = (.107+.617*u)*radius
            a = .89*u-.37*u*u
            for turn in (a,a+.284+.25*(1-u)):
                verts.append((r*cos(turn),r*sin(turn),-.001-.004*u-.002*(turn-a)))
        faces = [(j,j+1,j+3,j+2) for j in range(0,12,2)]
        metal = st.solid("25404f",.37,.54)
        o = st.add_obj("Blade",st.geometry("Blade",verts,faces,metal),blade)
        edge = o.modifiers.new("Depth","SOLIDIFY")
        edge.thickness = .00043
    st.disc("Hub",(0,0,-.002),.148*radius,.004,"333544",fan)
    st.disc("Axle",(0,0,-.0046),.089*radius,.002,"142433",fan)
    return fan


def arms(take):
    rank, offset = {"leaf":(4,0),"pump":(5,15),"bug":(6,30)}[take]
    key = wings()
    cyclorama()
    rig, needle, spring = st.vacuum(rank, True)
    fan = rotor(rig,rank)

    def frame(i):
        j = i + offset
        t = j/60
        move = .53*t+.47*ease((t-.18)/.77)
        ramp = ease((j-42)/18)
        bang = max(0,i)
        shake = exp(-.28*bang)*sin(.64*bang)
        v = V((0,.003*shake,-.009*shake))
        st.pose(rig,v,(1.6+2.7*shake,.9*shake,-.32+3*shake),1,i)
        st.pose(spring,(0,.009,0),(-19*shake,0,4*sin(j*.5)),1,i)
        st.pose(needle,(0,0,0),(0,0,71+3*sin(j*1.1)),1,i)
        st.pose(fan,(0,0,-.519),(0,0,-.128*j*j),1,i)
        theta = radians(87.2-85*move-2.2*ramp)
        center = V((0,.009*(1-ramp),-.213-.278*move-.034*ramp))
        radius = 1.142-.347*move-.594*max(0,(j-43)/17)**2.32
        eye = center+V((-sin(theta)*radius,.115-.186*move+.071*ramp,-cos(theta)*radius))
        focus = V((-.061*(1-ramp),.015*(1-move),-.334-.196*min(1,move*1.72)))
        st.lens(eye,center,47.5-2.1*t,focus,7+4*move,-12.7+24*move-11.3*ramp,i)
        point = V((-.38,.28-.26*t,.3-1.21*t))
        st.pose(key,point,st.facing(V((0,0,-.27))-point),1,i)

    return frame


def mascot(take):
    """From the teal pinstripe to a close up at eye level with the souvenir."""
    vertical = take == "spring"
    if vertical:
        render = st.S.render
        render.resolution_y = render.resolution_x * 16 // 9
        render.use_border = False
        st.S.camera.data.sensor_fit = "VERTICAL"
        st.S.camera.data.sensor_height = 32
    sun = (.68,.86,-1)
    st.sky(.94,sun)
    st.sun(sun,4.7,"ffdc99",3.9)
    st.area((-.24,.29,.26),(0,.12,-.07),.64,2.1,"fff1cf",.48)
    st.area((.39,.18,-.24),(0,.15,-.08),.53,2.2,"68f2ff",.15)
    st.area((-.16,.18,-.41),(0,.14,-.05),.39,2.0,"ffd589",.072)
    st.water(-1.54,-2)
    st.prop("islet",(-16,-1.67,-41),(0,7,0),.7,"haze")
    st.prop("islet",(37,-1.5,-11),(0,50,0),1,"haze")
    st.prop("palm",(-1.48,-1.66,-3.15),(0,8,-9),.61)
    st.prop("palm",(2.25,-1.66,-4.7),(0,-51,14),.54)
    rig,_,spring = st.vacuum(9,True)

    def frame(i):
        t = i/34.0
        bounce = exp(-.09*max(0,i-5))*sin(.53*max(0,i-5))
        st.pose(rig,(0,0,0),(0,0,0),1,i)
        st.pose(spring,(0,.009,0),(16*bounce,0,13*bounce),1,i)
        p = V((-.003,.161,-.077))
        theta = -.398-.216*t
        d = .305-.158*ease(t)
        eye = p+V((sin(theta)*d,.056-.079*ease(t),cos(theta)*d))
        target = p+V((-.009+.005*t,-.017+.023*ease(t*1.22),0))
        focus = p+V((-.023,.004,.014))
        lens = 49.8-3.85*t
        if vertical:
            target.x -= .0043*ease((t-.32)/.67)
            lens *= 1-.286*ease((t-.24)/.76)
        st.lens(eye,target,lens,focus,8.2,-11.2+7*ease(t),i)

    return frame


if __name__ == "__main__":
    inserts.SHOTS = {"leaf":(arms,15),"pump":(arms,15),"bug":(arms,31),"mascot":(mascot,35),
                     "spring":(mascot,35)}
    inserts.main()
