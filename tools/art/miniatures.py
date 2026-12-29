"""Toy-size landmarks for the part of the game with the 12,742 km beach."""
from kit import *
from shop import CREAM, CORAL, RED, MINT, JADE, TEAL, DARK, BLACK, GOLD, OAK, BROWN, WHITE, IRON


def town():
    m = Model()
    for x, z, height, paint in [(-.22,-.06,.48,JADE),(.13,-.13,.77,"88c5ea"),
                                  (.026,.106,.994,"62a7d6"),(.265,.118,.33,CORAL),
                                  (-.176,.181,.35,CREAM)]:
        m.box((x,height*.49,z),(.177,height*1.08,.177),paint,.011)
        m.box((x,height*1.028,z),(.203,.039,.203),WHITE,.006)
        for i in range(1,int((height-.04)/.097)):
            m.box((x,i*.097+.034,z),(.182,.033,.182),DARK if i%2 else TEAL)
        if height>.8:
            m.box((x,height+.098,z),(.094,.124,.091),WHITE)
            m.pipe((x,height+.1,z),(x,height+.347,z),.015,GOLD,.004,6)
            m.ball((x,height+.334,z),.031,CORAL,sides=7,rings=4)
    m.save("globe_city",.143,4)


def mountains():
    m=Model()
    for x,z,h,r in [(-.281,-.17,.54,.35),(.22,.07,.63,.391),(-.13,.18,.87,.434)]:
        m.lathe((x,0,z),[(-.21,r*1.29),(h*.637,r*.398),(h*.94,r*.114)],
                "78616a",6,smooth=False)
        m.lathe((x,0,z),[(h*.588,r*.483),(h*.808,r*.285),(h,.019)],"fffbe6",
                6,smooth=False)
    m.save("globe_range",.31,4)


def cloud():
    m = Model()
    for x,y,z,r in [(-.34,.009,.061,.14),(-.16,.038,-.014,.193),
                    (.057,.091,.022,.268),(.294,.029,.041,.158),(.398,-.006,.026,.084)]:
        m.ball((x,y,z),(r,.62*r,.7*r),WHITE,sides=9,rings=5)
    m.save("globe_cloud",.11,4)


def pines():
    m=Model()
    for x,z,h,paint in [(-.19,-.13,.77,"27934e"),(.176,-.068,.66,"146d58"),
                        (-.049,.137,.522,"47b14f")]:
        m.pipe((x,-.016,z),(x,h*.53,z),.044,BROWN,.036,6)
        for i in range(2):
            m.lathe((x,0,z),[((.18+i*.245)*h,(.32-i*.051)*h),
                              ((.74+i*.26)*h,.012)],tint(paint,1+i*.36),7,smooth=False)
    m.save("globe_pines",.13,5)


def pyramid():
    m = Model()
    for x,z,h in [(-.2,-.12,.668),(.246,.161,.56),(-.385,.261,.306)]:
        for i in range(9):
            side = h*(1.025-i*.111)
            m.box((x,(.04+i*.105)*h,z),(side,.12*h,side),
                  tint("db8234",.9+.034*i))
        m.lathe((x,0,z),[(h*.9,.142*h),(h*1.12,.011)],GOLD,4,smooth=False)
    m.save("globe_pyramid",.167,6)


def arch():
    m=Model()
    def leg(t):
        return .32-.327*sin(t*1.54)
    for i in range(4):
        m.place(rotation=rot(y=90*i))
        for j in range(5):
            a,b = leg(j*.20),leg(j*.20+.20)
            c = "db693c" if (j%2) else "f39150"
            m.beam((a,j*.2,a),(b,(j+1)*.2,b),.082-j*.008,.082-j*.008,c)
            m.beam((a,j*.2,a),(-b,(j+1)*.2,b),.036,.036,"904638")
    m.place()
    for level,size in [(.22,.54),(.512,.268),(.976,.14)]:
        m.box((0,level,0),(size,.046,size),GOLD)
    m.pipe((0,.948,0),(0,1.238,0),.027,"cc4b3b",.004,8)
    m.ball((0,1.207,0),.035,WHITE,sides=6,rings=3)
    m.save("globe_arch",.14,4)


def cove():
    m = Model()
    m.ball((0,0,0),(.68,.104,.62), "52ced2",sides=16,rings=5)
    m.ball((0,.056,0),(.57,.118,.52), "ffce6d",sides=18,rings=5)
    for i in range(10):
        x = -.04 + i*.027
        m.pipe((x,.161+.06*i,-.126),(x+.028,.225+.06*i,-.126),.043,OAK,.037,7)
    for j in range(9):
        a = j*2.4
        m.ball((.219+.182*cos(a),.761+.061*sin(j*3),-.126+.182*sin(a)),
               (.266,.035,.092),"30ad56" if j%2 else "77ce34",rot(0,-math.degrees(a),12-j*3),7,4)
    m.box((-.197,.24,.14),(.241,.192,.189),WHITE)
    m.box((-.197,.319,.14),(.311,.086,.238),CORAL)
    m.box((-.197,.254,.251),(.153,.092,.032),DARK)
    for j in range(3):
        m.box((-.292+.095*j,.354,.175),(.045,.039,.189),CREAM)
    m.save("globe_cove",.178,6)


def satellite():
    m = Model()
    for sign in (-1,1):
        m.pipe(O,(.465*sign,0,0),.033,GOLD,sides=7)
        m.box((.339*sign,0,0),(.383,.046,.273),GOLD,.008)
        for i in range(3):
            for j in range(2):
                m.box(((.222+i*.12)*sign,0,(j-.5)*.123),(.113,.051,.114),
                      "2b4284" if i%2 else "5e8ae0")
    m.box(O,(.259,.262,.248),WHITE,.039)
    m.pipe((0,-.179,0),(0,.164,0),.152,GOLD,sides=8)
    m.lathe((0,.126,0),[(0,.04),(.067,.098),(.118,.218)],CREAM,12)
    m.pipe((0,.19,0),(0,.31,0),.025,CORAL,.012,8)
    m.ball((0,.321,0),.034,CORAL,sides=7,rings=4)
    m.save("globe_sat",.14,5)


def build():
    for item in (town,mountains,cloud,pines,pyramid,arch,cove,satellite):
        item()
