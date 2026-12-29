"""Stage the upgrade catalogue for tools/catalog.gd. Only the atlas ships."""
import kit
from vacuum import *


def nozzle(i):
    # The game's view down the barrel never sees the intake grille.
    m = Model()
    if i < 4:
        w = (.076,.163,.208,.314)[i]
        h = .039 if i < 2 else .064
        z = (-.536,-.539,-.544,-.544)[i]
        m.box((0,0,z),(w,h,.009),BLACK,.004)
        count = round(w/.022)
        for j in range(1,count):
            m.box((w*(j/count-.5),0,z-.004),(.006,h,.006),RUBBER,.002)
        for s in (-1,1):
            m.box((0,h*s*.48,z-.004),(w,.004,.006),STEEL,.001)
    else:
        r = .083+.012*(i-4)
        m.pipe((0,0,-.52),(0,0,-.526),r,BLACK,sides=36)
        for j in range(8):
            m.box((0,0,-.528),(r*1.85,.009,.006),RUBBER,.002,rot(0,0,22.5*j))
        m.ring((0,0,-.53),r*.57,.005,STEEL,sides=32)
        m.pipe((0,0,-.53),(0,0,-.538),r*.28,BLACK,r*.22,24)
        m.ball((0,0,-.538),(.014,.014,.006),MANGO)
    tip(m,i)


PALETTE = [(MANGO,ORANGE), (TEAL,MINT), (RED,CREAM), (INDIGO,MANGO), (PURPLE,MINT)]


def bin_tank(level):
    m = Model()
    color,trim = PALETTE[(level-1)%5]
    h = .45+level*.045
    r = .26+.015*level
    # Deep enamel vessel with a black rubber foot, screw lid and side locks.
    m.lathe(O,[(0,r*.79),(.07,r*.86),(h-.06,r),(h,r*.93)],color,40,bevel=.014)
    m.pipe(O,(0,.083,0),r*.88,RUBBER,sides=32,bevel=.018)
    m.pipe((0,h-.084,0),(0,h+.016,0),r+.028,trim,sides=36,bevel=.019)
    m.pipe((0,h,0),(0,h+.067,0),r,RUBBER,r*.9,36,bevel=.011)
    m.ring((0,h+.07,0),r*.75,.013,STEEL,Y,32)
    for s in (-1,1):
        m.box((s*r, h-.05,0),(.096,.216,.122),RUBBER,.016)
        m.box((s*(r+.046),h-.05,0),(.029,.125,.095),STEEL,.01)
    if level <= 4:
        m.tube([(-r*.57,h,0),(-r*.52,h+.157,0),(-r*.38,h+.191,0),
                (r*.38,h+.191,0),(r*.52,h+.157,0),(r*.57,h,0)],.034,STEEL,14)
        m.pipe((-r*.43,h+.19,0),(r*.43,h+.19,0),.049,trim,bevel=.009)
    else:
        # A ribbed intake elbow feeds the tall tanks.
        m.pipe((0,h,0),(0,h+.132,0),.151,STEEL,sides=24,bevel=.012)
        bend = [(0,h+.13,0),(0,h+.22,0),(.043,h+.28,0),(.119,h+.303,0),
                (r+.06,h+.303,0),(r+.16,h+.254,0),(r+.213,h+.152,0),
                (r+.213,.32,0),(r+.174,.214,0),(r+.09,.19,0),(r*.73,.19,0)]
        m.tube(bend,.1,BLACK,18)
        for j in range(6):
            m.ring((r+.213,h-.076*j,0),.099,.012,trim,Y,20)
        m.pipe((r*.73,.19,0),(r+.106,.19,0),.127,trim,sides=20,bevel=.013)
    if level >= 8:
        # Twin auxiliary bottles behind the main tank.
        for s in (-1,1):
            pos = V((s*(r+.105),.035,-.265))
            m.lathe(pos,[(0,.137),(.04,.165),(h-.02,.165),(h+.1,.102)],trim,24,bevel=.015)
            for y in (.16,h-.18):
                m.ring(pos+Y*y,.166,.024,INDIGO,Y)
            m.pipe(pos+Y*h,pos+Y*(h+.16),.076,STEEL,sides=16)
            m.pipe(pos+Y*(h+.15),pos+Y*(h+.19),.114,RED,sides=12,bevel=.008)
    # A big numbered plate carries the series mark.
    m.box((0,h*.5,r*.9),(r*1.31,r*.77,.058),CREAM,.026,rot(6))
    m.text("Nº "+str(level).zfill(2),(0,h*.5,r*.9+.032),r*.99,INDIGO,.012,rot(6))
    for j in range(min(3,level//3)):
        m.ring((0,.112+j*.04,0),r*(.88+j*.005),.014,trim,Y,32)
    m.save("bin_%d"%level)


def turbine(level):
    m = Model()
    color,trim = PALETTE[level-1]
    depth = .46+.14*level
    m.pipe((0,0,-depth),(0,0,-.07),.32,color,.43,36,bevel=.043)
    m.pipe((0,0,-depth-.073),(0,0,-depth+.04),.343,BLACK,sides=32,bevel=.024)
    for j in range(level+1):
        z = -.275-j*.103
        m.ring((0,0,z),.43-.11*abs(z)/depth,.027,trim,Z,32)
    m.pipe((0,0,-.175),O,.46,color,sides=40,bevel=.02)
    m.pipe(O,(0,0,.013),.407,BLACK,sides=40)
    m.ring((0,0,.015),.439,.035,STEEL,Z,40)
    for i in range(5+level):
        b = rot(0,0,i*360/(level+5))
        m.panel([(-.06,.08),(-.045,.22),(.049,.373),(.169,.322),(.083,.212),(.067,.08)],
                (0,0,.042),.044,SILVER,.008,b @ rot(0,-17))
    m.lathe(O,[(.008,.156),(.087,.156),(.12,.128),(.159,.033)],trim,24,Z)
    m.pipe((0,0,.157),(0,0,.17),.041,RUBBER,sides=6)
    for s in (-1,1):
        m.box((s*.178,-.394,-depth*.57),(.107,.181,depth*.7),RUBBER,.021)
        m.box((s*.178,-.498,-depth*.57),(.181,.05,depth*.76),STEEL,.017)
    if level >= 2:
        for i in range(level-1):
            a = (i-1)*.52+.87
            b = rot(0,0,-math.degrees(a))
            m.tube([b @ V(p) for p in [(0,.3,-depth+.084),(0,.44,-depth+.09),
                    (0,.51,-depth+.172),(0,.51,-.261),(0,.46,-.208),(0,.36,-.208)]],
                   .039,trim if i%2 else STEEL,14)
    m.save("motor_part_%d"%level)


def boots(level):
    m = Model()
    color,trim = [(MANGO,ORANGE),(TEAL,MINT),(RED,CREAM),(PURPLE,MINT)][level-1]
    for s in (-1,1):
        m.place((s*.27,.079*s,-.14*s),rot(0,s*7,s*3))
        m.box((0,.152,0),(.404,.302,.68),color,.105,segments=5)
        m.box((0,.315,-.142),(.411,.516,.414),color,.088,rot(-5),segments=4)
        m.box((0,.566,-.165),(.466,.159,.468),trim,.064,segments=4)
        m.box((0,.635,-.165),(.357,.055,.359),BLACK,.026)
        m.box((0,.633,-.165),(.284,.071,.282),RUBBER,.032)
        for j in range(3):
            m.box((0,.299+j*.075,.14-j*.031),(.263,.036,.105),CREAM,.016,rot(-14))
        m.box((0,.055,0),(.462,.118,.731),RUBBER,.057,segments=4)
        m.box((0,.105,0),(.459,.049,.731),trim,.021,segments=3)
        if level<=2:
            for z in ([0] if level==1 else [-.183,.183]):
                path = [(.134*cos(j*tau/16),-j*.0051,.134*sin(j*tau/16)+z) for j in range(65)]
                m.tube(path,.025,STEEL,10,rough=.34,metal=.19)
            m.box((0,-.337,0),(.425,.072,.67),trim,.034)
            for j in range(5):
                m.box((0,-.385,-.254+j*.127),(.429,.062,.105),BLACK,.021)
        else:
            for z in (-.175,.166):
                m.lathe((0,0,z),[(-.243,.17),(-.179,.158),(-.092,.114),(0,.154)],INDIGO,28)
                for j in range(level-1):
                    m.ring((0,-.2+j*.051,z),.167-j*.016,.021,trim,Y)
                m.pipe((0,-.254,z),(0,-.237,z),.133,ORANGE,sides=24)
            for x in (-.203,.203):
                m.panel([(-.16,.302),(.112,.208),(.307,.496),(.036,.4)],
                        (x,0,0),.051,trim,.012,rot(0,90))
    m.save("boots_%d"%level)


def surge(level):
    m = Model()
    color,trim = [(RED,MANGO),(TEAL,MINT),(INDIGO,MANGO),(PURPLE,MINT)][level-1]
    r = .31+.037*level
    m.pipe(O,(0,.792,0),r,color,sides=36,bevel=.068)
    for h in (.06,.741):
        m.pipe((0,h-.062,0),(0,h+.062,0),r+.051,INDIGO,sides=36,bevel=.027)
        m.ring((0,h,0),r+.051,.018,STEEL,Y,36)
    for s in (-1,1):
        m.pipe((s*.211,.764,0),(s*.211,.886,0),.103,STEEL,sides=16,bevel=.015)
        m.pipe((s*.211,.874,0),(s*.211,.923,0),.111,RED if s<0 else BLACK,sides=8)
        m.box((s*.211,.923,0),(.117,.008,.027),WHITE)
        if s<0:
            m.box((s*.211,.923,0),(.027,.008,.117),WHITE)
        m.tube([(s*r*.77,.673,0),(s*(r+.116),.673,0),(s*(r+.172),.609,0),
                (s*(r+.172),.21,0),(s*(r+.111),.144,0),(s*r*.74,.144,0)],.06,RUBBER,16)
        for j in range(3+level*2):
            m.ring((s*(r+.172),.406+(j-1-level)*.035,0),.063,.014,trim,Y,20)
    m.pipe((0,.4,r*.75),(0,.4,r+.014),.249,CREAM,sides=36)
    m.pipe((0,.4,r+.011),(0,.4,r+.024),.207,INDIGO,sides=32)
    m.panel([(.008,.173),(-.128,-.021),(-.015,-.021),(-.046,-.175),
             (.129,.032),(.019,.032),(.056,.173)],(0,.4,r+.04),.035,trim,.006)
    m.save("surge_%d"%level)


def build():
    previous = kit.OUT
    kit.OUT = BASE / "build" / "catalog"
    kit.OUT.mkdir(parents=True,exist_ok=True)
    (kit.OUT / ".gdignore").touch()
    try:
        for rank in range(6):
            core(Model(),rank,held=False)
        for i in range(10):
            nozzle(i)
        for fn,levels in ((bin_tank,11),(turbine,5),(boots,4),(surge,4)):
            for tier in range(1,levels+1):
                fn(tier)
    finally:
        kit.OUT = previous
