"""Shoot the beach inserts on the same kit as the Godot game."""
import argparse
import math
from math import sin, cos, pi
from pathlib import Path
import time

import bpy
import numpy as np
from mathutils import Vector as V, Matrix

import stage as st


def duck(take):
    sun = (-.835,.58,-1.07)
    st.sky(.818,sun)
    st.sun(sun,5.85,"ffdfa1",3.1)
    st.area((.29,.49,.43),(0,.2,0),.45,3.8,"fff1ce",.16)
    st.area((-.47,.39,.45),(0,.18,0),.42,1.12,"c7efff")
    st.area((-.35,.4,-.23),(0,.18,0),.34,3,"ffe2a8",.07)
    st.beach()
    st.prop("islet",(-35,-1,-77),(0,61,0),.8,"haze")
    st.prop("islet",(47,-1,-110),(0,-102,0),1.2,"haze")
    st.prop("sailboat",(-8.02,-.58,-18),(0,64,0),.52)
    st.prop("palm",(2.7,-.11,-2.14),(0,148,-12),.88)
    st.prop("hibiscus",(1.52,-.1,-1.74),(0,31,0),.89)
    st.prop("sunbeds_1",(-2.87,-.085,-1.39),(0,143,0),.81)
    st.prop("find_star",(-.315,.026,.067),(-16,32,14),.68)
    st.prop("find_shell",(.43,.025,-.113),(-13,15,0),.66)
    st.prop("find_shell",(-.34,.04,.32),(12,115,-9),.43)
    st.prop("beach_grass",(.592,-.05,.20),(0,157,0),.58)
    toy = st.prop("find_duck", (0,.097,0), (0,34,-8), 1, "toy")

    def frame(i):
        t = .025+.95*i/61
        eye = V((-.256+.243*t, .154+.039*t, 1.07-.43*t))
        target = (.049-.032*t, .173+.021*t, .025)
        st.lens(eye, target, 45, (.014,.19,.151), 5.2+.22*t, -3+3.7*t, i)
        r = st_smooth((i-39)/22)
        st.pose(toy, (0,.097+.013*r,0),(1.2*r*sin(i*1.78),34+4*r,-8+2*r*cos(i*.89)),1,i)
    return frame


def st_smooth(t):
    x = max(0,min(1,t))
    return x*x*(3-2*x)


def reverse(take):
    # A gloved hand brings the absurdly small nozzle down into shot.
    sun = (.62,.45,-.66)
    st.sky(.86,sun)
    st.sun(sun,5.1,"ffdc99",3.8)
    st.area((-.29,.54,.39),(.2,.35,-.24),.83,12.42,"fff1d2",.58)
    st.area((.05,.42,-.95),(0,.22,-.11),.71,4,"fff5df",.19)
    st.beach()
    st.prop("islet",(-43,-1,-83),(0,15,0),.93,"haze")
    st.prop("islet",(47,-1,-110),(0,-102,0),1.2,"haze")
    st.prop("palm",(-1.61,-.18,-2.16),(0,131,12),.51)
    st.prop("cash_shack",(3.43,-.56,-6.67),(0,-38,0),1.14)
    st.prop("hibiscus",(-1.34,-.03,-1.34),(0,11,0),.79)
    st.prop("sunbeds_0",(-1.94,-.09,-2.28),(0,36,0),.79)
    st.prop("find_star",(-.167,.03,-.092),(16,23,-6),.54)
    st.prop("find_shell",(.24,.041,-.183),(-8,23,3),.65)
    st.prop("find_duck",(-.205,.1,.414),(0,155,8),1,"toy")
    rig,_,_ = st.vacuum(0)
    # Loose sand drawn towards the grille. Delay the heavier grains,
    # then accelerate them along a narrowing arc into the mouth.
    rng = np.random.default_rng(116)
    grains = []
    for k in range(330):
        r = rng.uniform(.00074,.0026) * (1.75 if k%11 == 0 else 1)
        grain = st.grain_mesh("Intake",np.zeros((1,3)),np.array([r]),rng)
        start = V((rng.uniform(-.218,.08),.006,rng.uniform(.064,.395)))
        delay = 27.3+np.sqrt(rng.random())*26
        grains.append((grain,start,delay,rng.uniform(8.7,20),rng.uniform(-.037,.033),
                       rng.uniform(.042,.147),rng.uniform(0,6.28)))
    # Blade points down -Z in Godot. This close-up looks back into it.
    def frame(i):
        t = .83*i/54
        enter = st_smooth((i+9)/27)
        drop = st_smooth((i-15)/31)
        pulse = st_smooth((i-37)/15)
        axis = V((-.58-.12*t,-.47-.019*t,.73)).normalized()
        turn = st.facing(axis,-13+5*drop+sin(i*1.52)*pulse)
        intake = V((.18-.177*t+.15*(1-enter),.118+.205*(1-enter)+.105*(1-drop),
                    -.14+.295*t+.002*pulse*cos(i*2)))
        st.pose(rig,intake-axis*.536,turn,1,i)
        for obj,start,delay,duration,offset,high,phase in grains:
            t0 = (i-delay)/duration
            if t0 < 0:
                if i==-1 or i<delay<=i+1:
                    st.pose(obj,start,(0,0,0),.0001,i)
                continue
            if t0>1+1/duration:
                continue
            u = min(1,t0)
            end = intake+turn @ V((offset*.7,.009*sin(phase),.002))
            point = start.lerp(end,u**1.8)
            a = phase+u*3.47
            point += sin(pi*u)*V((.042*cos(a),high,.033*sin(a)))
            size = max(.0001,min(1,t0*9,(1-u)*10))
            st.pose(obj,point,(phase*15+u*194,phase*18,51+u*358),size,i)
        eye = V((-.041+.094*t,.146-.053*t,1.08-.423*t))
        target = V((.021-.056*t,.218-.104*t,.0+.16*t))
        focus = V((-.17,.13,.31)).lerp(intake+axis*.004,st_smooth((i-4)/18))
        st.lens(eye,target,46+10*t,focus,4.35+t*1.55,3.8-7*t,i)
    return frame


def gauge(take):
    st.sky(.51)
    st.area((.4,.69,.32),(0,.1,0),.4,7.85,"ffd59e",.6)
    st.area((-.095,.46,.54),(0,.1,0),.32,2.95,"f9faf3",.22)
    st.area((-.33,.18,-.21),(0,.1,0),.6,4.3,"59eeff",.08)
    st.area((.102,.1,-.38),(0,.1,0),.3,1.5,"ff7438",.07)
    st.plane("Back",3,3,(0,-.35,0),st.solid("08404b"))
    _, needle,_ = st.vacuum(0)
    p = V((0,.079,.047)) + V((0,.762,.648)).normalized() * .0168
    def frame(i):
        t = i/29.0
        pos = p+V((.128-.127*t,.173-.046*t,.223-.097*t))
        st.lens(pos,p,47.5+2*t,p,9.3,-17+14*t,i)
        beat = st_smooth((i-1)/18)
        bounce = max(i-14,0)
        slide = 115-226*beat-8.1*math.exp(-bounce*.08)*sin(bounce*.94)
        st.pose(needle,(0,0,0),(0,0,slide),1,i)
    return frame


SHOTS={"duck":(duck,62), "reverse":(reverse,55), "gauge":(gauge,30)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("shot",choices=SHOTS)
    parser.add_argument("out",type=Path)
    parser.add_argument("--width",type=int,default=1920)
    parser.add_argument("--samples",type=int,default=12)
    parser.add_argument("--test",nargs="+",type=int)
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True,parents=True)
    s = st.setup(args.width, args.samples, 84)
    s.render.image_settings.color_mode = 'RGB'
    setup,count = SHOTS[args.shot]
    animate = setup(args.shot)
    for i in range(-1,count+1):
        animate(i)
    for i in args.test or range(count):
        started = time.monotonic()
        path = args.out / f"{args.shot}-{i:04d}.png"
        if path.is_file() and not args.test:
            continue
        s.frame_set(i)
        s.render.filepath=str(path.resolve())
        bpy.ops.render.render(write_still=True)
        print(f"{path.name}  {time.monotonic()-started:.3f}s",flush=True)


if __name__=="__main__":
    main()
