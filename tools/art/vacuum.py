"""Retro handheld machines. The nozzle points down -Z in first person."""
from kit import *

CREAM = "fff4d6"
ORANGE = "ff5e2c"
MANGO = "ffbb24"
RED = "e6372b"
TEAL = "147980"
MINT = "46e0c8"
BLACK = "17212e"
INDIGO = "253a52"
RUBBER = "304052"
STEEL = "a4b9bf"
SILVER = "e4f2ee"
WHITE = "fffdf8"
BLUE = "238bca"
PURPLE = "894ebb"
BRASS = "cc752b"


def hand(m, side=1):
    """Right hand in a thick work glove around a sloped grip."""
    m.tube([(.064,-.238,.22),(.031,-.171,.119),(.019,-.108,.060)], [.06,.058,.052],
           "dc8741", sides=16, rough=.62)
    m.ball((.017,-.08,.039),(.061,.067,.058),MANGO,rot(-18),sides=18,rings=11)
    # Creases at the thumb pad and the four knuckles.
    for j in range(4):
        y = -.041-j*.022
        z = -.003+j*.011
        m.ball((-.017,y,z),(.041-.001*j,.017,.024),tint(MANGO,1.04-.029*j),rot(-14,-18,-3),sides=14)
    m.tube([(-.021,-.08,.085),(-.039,-.055,.046),(-.055,-.036,.01),(-.052,-.044,-.016)],
           [.034,.026,.021,.015], MANGO, sides=14)
    m.ball((-.056,-.045,-.012),(.016,.017,.02),MANGO)
    m.lathe((.019,-.115,.083),[(0,.045),(.032,.053),(.046,.060),(.091,.071)],MANGO,
            sides=20,axis=V((.28,-.85,.88)))
    m.pipe((.04,-.174,.145),(.044,-.188,.161),.072,CREAM,.075,20,bevel=.004)
    m.pipe((.044,-.189,.161),(.176,-.343,.297),.073,TEAL,.095,18,bevel=.008)


def label(m, name, p, color, size):
    m.text(name,p,size,color,.001,rot(-90,0,0),font="BarlowSemiCondensed-Bold")


def grip(m, held):
    m.beam((0,-.004,.012),(0,-.176,.068),.061,.059,BLACK,.012)
    m.box((0,-.036,-.018),(.049,.042,.043),RED,.007,rot(-20))
    m.box((0,-.177,.066),(.077,.024,.094),RUBBER,.009,rot(-15))
    if held:
        hand(m)


def meter(m, main=CREAM):
    # The gauge needle is a separate moving part in the game.
    p = V((0,.079,.047))
    normal = V((0,.762,.648)).normalized()
    m.lathe(p,[(-.032,.069),(-.009,.070),(.001,.065),(.007,.062),(.008,.051)],
            main,32,normal,rough=.44)
    m.ring(p+normal*.009,.051,.005,BLACK,normal,sides=36,rough=.3)
    m.pipe(p+normal*.008,p+normal*.011,.049,CREAM,sides=36)
    basis = rot(-49.61,0,0)
    for i in range(17):
        angle = math.radians(115-i*14.375)
        v = basis @ V((sin(angle), cos(angle), 0))
        color = RED if i<4 else (TEAL if i<9 else INDIGO)
        length = .010 if i%4==0 else .006
        m.box(p + normal*.012 + v*(.044-length*.5), (.0031,length,.001),
              color,0,basis @ rot(0,0,-math.degrees(angle)))
    m.text("BIN",p+normal*.013+basis @ V((0,-.022,0)),.019,INDIGO,.001,basis,font="BarlowSemiCondensed-Bold")
    m.pipe(p+normal*.012,p+normal*.019,.0065,BLACK,sides=12)
    m.ball(p+normal*.02,.004,STEEL,sides=10,rings=5)


def core(m, rank, held=True):
    main,accent = [(CREAM,ORANGE), (MANGO,INDIGO), (RED,CREAM),
                    (TEAL,MINT),(INDIGO,MANGO),(PURPLE,CREAM)][rank]
    # Two piece motor housing with rubber bumpers, panel seams, strakes & screws.
    grip(m,held)
    m.box((0,0,-.041),(.181,.157,.257),main,.041,segments=5,rough=.42)
    m.box((0,-.029,-.039),(.183,.037,.259),accent,.018,segments=3,rough=.46)
    m.box((0,.003,-.14),(.185,.156,.072),accent,.025,segments=4,rough=.4)
    for s in (-1,1):
        m.box((s*.090,.013,-.012),(.009,.058,.129),BLACK,.004)
        for i in range(8):
            m.box((s*.094,.013,-.065+i*.0154),(.009,.056,.005),RUBBER,.002,rot(18))
        for z in (.059,-.089):
            m.pipe((s*.084,.019,z),(s*.092,.019,z),.006,STEEL,sides=8)
        m.box((s*.053,.074,-.068),(.012,.009,.071),accent,.004)
    m.box((0,.080,-.077),(.082,.011,.054),BLACK,.005)
    m.box((0,.089,-.082),(.055,.016,.028),RED,.006)
    for x in (-.016,-.008,0,.008,.016):
        m.box((x,.098,-.082),(.003,.002,.021),ORANGE,.0007)
    m.box((0,.004,.094),(.115,.058,.016),RUBBER,.007)
    for j in range(4):
        m.box((0,-.013+j*.012,.102),(.092,.005,.006),BLACK,.001)
    meter(m,main)
    # Collection chamber between the engine and the removable tip.
    m.lathe((0,0,0),[(-.186,.066),(-.174,.087),(-.13,.089)],RUBBER,28,Z,rough=.58)
    m.lathe((0,0,0),[(-.315,.058),(-.296,.063),(-.191,.083),(-.18,.082)],
            "7cbac3" if rank<3 else "317285",32,Z,rough=.21,metal=.16)
    for z,r in [(-.284,.066),(-.2,.081)]:
        m.pipe((0,0,z-.004),(0,0,z+.004),r,STEEL,sides=28,rough=.26,metal=.5)
    for j in range(6):
        a = j*tau/6
        m.pipe((.065*sin(a),.065*cos(a),-.298),(.084*sin(a),.084*cos(a),-.175),.0035,
               SILVER,sides=7,rough=.25,metal=.32)
    if rank>0:
        for s in (-1,1):
            m.tube([(s*.067,.023,-.092),(s*.113,.032,-.096),(s*.122,.043,-.128),
                    (s*.109,.038,-.247),(s*.088,.022,-.302),(s*.034,.017,-.309)],
                   .011 if rank<4 else .017,accent,12,rough=.39)
        if rank>=2:
            m.box((-.073,.058,-.155),(.053,.07,.131),BLACK,.014)
            for i in range(4):
                m.box((-.073,.095,-.194+i*.023),(.035,.004,.011),MINT,.002)
        if rank>=3:
            for j in range(5):
                m.ring((0,0,-.267+.013*j),.076,.005,accent,Z,24,6,rough=.29,metal=.16)
            m.tube([(.056,.026,-.175),(.076,.109,-.175),(.048,.136,-.149),
                    (-.048,.136,-.149),(-.076,.106,-.175),(-.056,.026,-.175)],.012,RUBBER)
    m.save("motor_%d" % rank,.08,12)


def tip(m, stage):
    # Tiered nozzles use different silhouettes, throat widths and intake details.
    end = -.534
    if stage < 2:
        m.lathe(O,[(-.37,.043),(-.328,.065),(-.293,.068)],ORANGE,24,Z,rough=.39)
        m.pipe((0,0,-.456),(0,0,-.353),.033,RUBBER,.047,22,bevel=.004)
        if stage == 0:
            m.box((0,-.002,-.481),(.083,.053,.092),INDIGO,.013)
            m.box((0,-.002,-.523),(.096,.062,.025),ORANGE,.009)
        else:
            m.box((0,0,-.477),(.168,.063,.078),CREAM,.018)
            m.box((0,0,-.52),(.185,.068,.035),ORANGE,.008)
            for x in (-.064,-.047,.047,.064):
                m.box((x,.032,-.479),(.007,.004,.034),RUBBER,.002)
    elif stage < 4:
        m.lathe(O,[(-.475,.05),(-.4,.047),(-.367,.061),(-.302,.069)],STEEL,28,Z,rough=.31,metal=.66)
        for z in (-.33,-.36):
            m.ring((0,0,z),.063,.008,INDIGO,Z,28)
        w = .111 if stage==2 else .162
        m.box((0,0,-.481),(w*2,.081,.083),MANGO,.023)
        m.box((0,0,-.52),(w*2.15,.095,.044),BLACK,.011)
        for s in (-1,1):
            m.box((w*s*.75,.043,-.483),(.043,.008,.023),CREAM,.003)
    else:
        step = stage-4
        palette = (RED,RED,TEAL,TEAL,MANGO, PURPLE)
        accent = (CREAM,MANGO,MINT,MINT,BLACK,MINT)[step]
        main = palette[step]
        r = .083+step*.012
        m.lathe(O,[(-.51,r),(-.456,r),(-.39,.069),(-.308,.061)],RUBBER,28,Z,rough=.3)
        m.pipe((0,0,-.397),(0,0,-.292),.068,main,.071,24,bevel=.008)
        for j in range(3+min(2,step)):
            m.ring((0,0,-.392-j*.018),.068+(r-.068)*j*.237,.009,accent,Z,24,6)
        m.pipe((0,0,-.51),(0,0,-.463),r+.005,main,r,32,bevel=.005)
        m.ring((0,0,-.52),r,.019,BLACK,Z,32,8)
        m.ring((0,0,-.53),r+.013,.006,accent,Z,32,8)
        if step>0:
            for j in range(4+step):
                a = tau*j/(4+step)
                b = rot(0,0,j*360/(4+step))
                m.box((-sin(a)*(r+.008), cos(a)*(r+.008),-.48),(.034,.019,.082),
                      main,.006,b @ rot(-9))
                m.box((-sin(a)*(r+.016), cos(a)*(r+.016),-.494),(.017,.006,.02),
                      SILVER,.002,b)
    m.save("mouth_%d"%stage,.07,8)


def build():
    for rank in range(6):
        core(Model(),rank)
    for stage in range(10):
        tip(Model(),stage)
