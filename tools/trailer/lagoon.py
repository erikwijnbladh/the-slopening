"""Title shot at sea level with an animated surface and floating props."""

from math import cos, exp, sin

import bpy
import numpy as np
from mathutils import Vector as V

import inserts
from inserts import st_smooth as ease
import stage as st


def sea_paint():
    m, t, dest = st.fresh("Reef")
    p = st.socket(t)
    h = st.node(t,"SeparateXYZ",{0:p})
    depth = st.math_node(t,"MULTIPLY",h.outputs['Z'],-.092)
    # Patches of darker reef and warm light under the shallows.
    reef = st.node(t,"TexNoise",{"Vector":p, "Scale":.27, "Detail":1.28}).outputs[0]
    distance = st.math_node(t,"ADD",depth,st.math_node(t,"MULTIPLY",reef,.32))
    color = st.ramp(t,distance,[(0,"39d3cf"),(.18,"08b7b1"),(.38,"009baf"),
                                (.52,"077796"),(.79,"075881"),(1,"054374")],True)
    wave = st.node(t,"TexNoise",{"Vector":p,"Scale":.87,"Detail":3.55,"Roughness":.64}).outputs[0]
    fine = st.node(t,"TexNoise",{"Vector":p,"Scale":5.5,"Detail":2.35,"Roughness":.43}).outputs[0]
    caustic = st.node(t,"TexVoronoi",{"Vector":p,"Scale":4.3},feature="DISTANCE_TO_EDGE")
    line = st.ramp(t,caustic.outputs[0],[(.011,(.22,.22,.22)),(.096,(0,0,0))],True)
    light = st.mix(t,color,line,st.math_node(t,"MULTIPLY",wave,.63),"ADD")
    bumps = st.math_node(t,"ADD",wave,st.math_node(t,"MULTIPLY",fine,.14))
    normal = st.node(t,"Bump",{"Height":bumps,"Strength":.38,"Distance":.044}).outputs[0]
    st.lit(t,dest,light,.115,.008,Normal=normal,IOR=1.298)
    return m


def swell(x, z, t):
    # Several wave trains, each in a different direction, plus the wake.
    y = .0054*np.sin(10.4*x+14.2*z-t*4.86)
    y += .0057*np.sin(-5.4*x+19*z+t*5.7)
    y += .0027*np.sin(21.54*x+37*z-t*6.4+.68*np.cos(13.71*x+t))
    y += .0072*np.sin(2.84*x+3.89*z-t*1.93)
    r = np.hypot(x-.225,z)
    y += .0046*np.sin((r-.21)*117-t*8.15)*np.exp(-7*(r-.215).clip(0,100))
    return y


def water():
    n,k = 185,157
    # Nearly one millimetre per sample at the ring, open sea to the horizon.
    x,z = np.meshgrid(np.linspace(-1,1,n),np.linspace(-1,1,k))
    x = x*.936 + 3.65*x**5 + x**15*34
    z = z*.64 + 2.88*z**5 + z**15*34
    y = swell(x,z,0)
    v = np.stack((x,y,z),axis=-1).reshape((-1,3))
    ids = np.arange(n*k).reshape((k,n))[:-1,:-1].ravel()
    f = np.stack((ids,ids+n,ids+n+1,ids+1),axis=1)
    mat = sea_paint()
    mesh = st.geometry("Waves",v.tolist(),f.tolist(),mat,True)
    surface = st.add_obj("Water",mesh)
    sub = surface.modifiers.new("Surface","SUBSURF")
    sub.levels = sub.render_levels = 1
    st.plane("Far sea",270,220,(0,-.047,-218),mat)

    def update(i):
        # Update one small mesh per frame instead of caching an ocean.
        v[:,1] = swell(x,z,i/30).ravel()
        mesh.vertices.foreach_set("co",np.asarray(v,dtype=np.float32).reshape(-1))
        mesh.update()

    return update


def buoy(at):
    """Reuse the game's ice-cream float. Stow the duck in the middle."""
    st.prop("float",(0,-.003,0),(0,17,0),.341,"toy",parent=at)
    duck = st.add_obj("Cap'n",parent=at)
    st.prop("find_duck",mat="toy",parent=duck)
    shades = st.prop("find_glasses",mat="toy",parent=duck)
    return duck, shades


def lagoon(take):
    vertical = take == "buoy"
    if vertical:
        render = st.S.render
        render.resolution_y = render.resolution_x * 16 // 9
        render.use_border = False
        st.S.camera.data.sensor_fit = 'VERTICAL'
        st.S.camera.data.sensor_height = 36
    sun = (-.315,.338,-1.24)
    st.sky(1.02,sun)
    st.sun(sun,5.67,"ffe8b7",2.84)
    st.area((.37,.63,.6),(.2,.15,0),.6,6.42,"ffd9a8",.47)
    st.area((-.14,.42,.49),(.2,.15,0),.43,2.4,"dbfbff",.48)
    st.area((.61,.39,-.24),(.2,.19,0),.085,3.8,"fff5c3",.32)
    st.area((.23,.69,-.38),(.2,.19,0),.42,3.08,"fee6c2",.08)
    advance = water()
    st.prop("islet",(-30,-.45,-61),(0,22,0),.68,"haze")
    st.prop("islet",(32.4,-.48,-55),(0,-51,0),.78,"haze")
    st.prop("islet",(-8,-.38,-76),(0,-28,0),.31,"haze")
    boat = st.prop("sailboat",(.26,-.1,-13),(0,-61,1),.124,"paint")
    st.prop("reef",(2.83,-.17,-4.41),(0,11,0),.94,"paint")
    st.prop("palm",(2.51,-.14,-3.69),(0,166,10),.28)
    st.prop("hibiscus",(2.26,-.01,-3.12),(0,-8,0),.36)
    st.prop("palm",(-1.85,-.54,-2.62),(0,4,-9),.29)
    floatie = st.add_obj("The last survivor")
    duck, shades = buoy(floatie)

    def frame(i):
        # Keep the cadence of the waves and the impact of the shades.
        # In the short, the turn towards the camera begins much earlier.
        u = i/149.0
        t = i/30.0
        drift = .84*ease((i+12)/72)+.16*u
        # The glasses drop on the sting and rebound against the beak.
        fall = ease((i-13)/18) if vertical else ease((i-20)/11)
        high = 1.12 if vertical else .413
        bounce = exp(-.213*max(0,i-31))*sin(max(0,i-31)*.684)
        nod = sin(2.79*t)
        at = V((.215+.0085*sin(t*2.7),.015+.009*nod+.0032*sin(7.5*t)-.018*bounce,
                -.025+.013*cos(t*2.09)))
        roll = -3.2*cos(t*2.4)-.94*sin(6.37*t)
        st.pose(floatie,at,(1.92+2.5*nod+5.9*bounce,2.3*sin(t),roll),1,i)
        tilt = 6.1+2.2*sin(3.13*t)+5.7*bounce
        turn = -43+17.1*ease((i-45)/51)-6.4*ease((i-96)/42)
        if vertical:
            turn = -40+14.1*ease((i-21)/27)-6.4*ease((i-50)/20)
        st.pose(duck,(.009,.143+.0031*sin(3.38*t),.004),(tilt,turn,2.57+3.8*nod),1,i)
        st.pose(shades,(0,.107+high*(1-fall)+.017*abs(bounce),.157+.052*(1-fall)),
                (-2.4-18*(1-fall)-4.5*bounce,0,-13*(1-fall)+6.2*bounce),.636,i)
        st.pose(boat,(-3.92+.83*u,-.053+.021*sin(t*1.9),-12.31),(1.2,-61,4*nod),.157,i)
        eye = V((.056-.11*drift,.089+.142*drift,1.485-.195*drift))
        center = V((-.013,.191-.027*drift,0))
        if vertical:
            # Frame the duck below the wordmark in the portrait camera.
            eye = V((.14-.104*drift,.133+.102*drift,1.486-.177*drift))
            center = V((.183,.344-.017*drift,0))
            st.lens(eye,center,42.2+.67*drift,at+V((-.061,.223,.126)),7.8,
                    -2.57+4.18*drift-.72*sin(t*1.27),i)
            return
        st.lens(eye,center,47.9+1.93*drift,at+V((-.061,.223,.126)),7.1,
                -2.57+4.18*drift-.72*sin(t*1.27),i)

    bpy.app.handlers.frame_change_pre.append(lambda scene, *args: advance(scene.frame_current_final))
    return frame


if __name__ == "__main__":
    inserts.SHOTS = {"lagoon":(lagoon,150),"buoy":(lagoon,71)}
    inserts.main()
