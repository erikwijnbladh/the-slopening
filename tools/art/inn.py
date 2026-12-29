"""Colour-blocked Art Deco motor hotel with a walk-in lobby."""
from kit import *
from shop import CREAM,CORAL,MINT,OAK,BROWN,GOLD,JADE,DARK,TEAL,RED,PINK,WHITE,IRON,BLACK

SHELL = "ffbda0"
ROSE = "f26d62"
SALT = "9eecd9"
BLUE = "27607b"


def hotel(m):
    # The wings have open-air galleries and painted doors.
    for sign in (-1,1):
        cx = sign * 4.875
        m.box((cx,4.775,0),(5.15,9.55,4.8),SHELL,.075)
        m.box((cx,9.54,.31),(5.57,.35,5.91),CREAM,.08)
        m.box((cx,9.79,.31),(5.47,.172,5.804),ROSE,.047)
        m.box((cx,9.162,.19),(5.363,.11,5.13),JADE)
        for floor in range(3):
            y = .11 + floor*3.144
            m.box((cx,y,.41),(5.32,.194,5.86),CREAM,.032)
            m.box((cx,y-.047,3.349),(5.326,.095,.073),JADE)
            m.box((cx,y+.48,2.411),(5.12,.728,.043),ROSE)
            for x in (sign*2.636,sign*7.213):
                m.pipe((x,y,3.041),(x,y+3.16,3.041),.108,CREAM,sides=10)
                m.pipe((x,y+.19,3.041),(x,y+.534,3.041),.138,MINT,sides=10)
            for j in range(2):
                dx = cx + sign*(j*2.15-1.6)
                m.box((dx,y+1.231,2.435),(1.003,2.31,.136),CREAM,.019)
                m.box((dx,y+1.156,2.506),(.865,2.177,.072),TEAL if j else JADE,.014)
                m.ball((dx+.306,y+1.218,2.569),.061,GOLD,sides=8,rings=4)
                for k in range(5):
                    m.box((dx,y+1.78+k*.061,2.559),(.598,.037,.04),MINT)
                m.box((dx+sign*.995,y+1.597,2.434),(.944,1.399,.155),CREAM)
                m.box((dx+sign*.995,y+1.597,2.502),(.853,1.278,.086),BLUE)
                m.box((dx+sign*.995,y+1.591,2.565),(.038,1.255,.02),SALT)
                m.box((dx+sign*.995,y+1.176,2.565),(.839,.025,.02),SALT)
                m.box((dx+sign*.995,y+.879,2.599),(1.039,.091,.336),CREAM)
                m.box((dx+sign*.982,y+1.497,-2.43),(1.523,1.482,.143),CREAM)
                m.box((dx+sign*.982,y+1.497,-2.516),(1.382,1.335,.084),TEAL)
                m.box((dx+sign*.982,y+1.498,-2.577),(.06,1.32,.041),SALT)
                m.box((dx+sign*.982,y+2.285,-2.622),(1.754,.18,.836),ROSE,0,rot(-12))
            m.box((sign*7.445,y+1.589,0),(.137,1.51,2.352),CREAM)
            m.box((sign*7.521,y+1.59,0),(.044,1.357,2.24),TEAL)
            m.box((sign*7.577,y+1.59,0),(.069,1.394,.082),CREAM)
            for k in range(4):
                m.box((7.616*sign,y+2.253+k*.126,.073),(.393,.041,2.59),MINT)
            if floor==0:
                continue
            for k in range(15):
                m.box((cx+(k-7)*.354,y+.619,3.281),(.056,1.055,.052),JADE)
            m.box((cx,y+1.169,3.286),(5.27,.086,.091),TEAL)
            m.box((cx,y+.357,3.286),(5.27,.052,.086),TEAL)
    # Stepped tower and glazed vertical ribs.
    m.box((0,8.456,0),(4.86,9.992,5.79),MINT,.091)
    m.box((0,8.531,2.91),(2.45,8.982,.141),TEAL)
    m.box((0,8.531,-2.91),(2.45,8.982,.141),TEAL)
    for s in (-1,1):
        for i in range(-2,3):
            m.box((i*.512,8.818,s*3.049),(.138,9.105,.192),CREAM,.016)
        for y in range(5,14):
            m.box((0,y,s*3.078),(2.551,.104,.094),JADE)
        for k in range(4):
            m.box((s*1.854,10.451+.392*k,2.943),(.916,.238,.136),ROSE)
    for i,c in enumerate((JADE,CREAM,ROSE)):
        m.box((0,13.245+.227*i,0),(5.281+.38*i,.23,5.95+.32*i),c,.035)
    for s in (-1,1):
        m.box((s*1.25,14.67,.11),(.171,2.31,.155),TEAL)
        m.pipe((s*2.292,13.57,.087),(s*2.292,15.557,.087),.065,CREAM)
        m.ball((s*2.291,15.532,.087),.18,CORAL)
    # The sun crown can be seen over the original dune.
    m.pipe((0,15.32,.01),(0,15.32,.39),1.978,CREAM,sides=40,bevel=.047)
    m.pipe((0,15.32,.31),(0,15.32,.455),1.845,GOLD,sides=40,bevel=.032)
    m.ring((0,15.32,.208),2.028,.116,ROSE,Z,40,9)
    for j in range(15):
        a = (j-7)*pi/14
        direction = V((sin(a),cos(a),0))
        m.beam(V((0,15.32,.035))+direction*2.178,
               V((0,15.32,.035))+direction*(2.84 if j%2 else 2.606),.133,.118,GOLD,.029)
    m.box((0,15.181,.588),(7.63,1.719,.291),TEAL,.124,segments=4)
    m.text("DRIFT INN",(.046,15.132,.79),6.93,BLACK,.22)
    m.text("DRIFT INN",(0,15.224,.915),6.93,CREAM,.21)
    # Porte-cochère, reception counter and bank of brass key hooks.
    m.box((0,3.478,1.218),(5.736,.288,8.403),CREAM,.072)
    m.box((0,3.69,1.218),(5.987,.173,8.625),CORAL,.054)
    m.box((0,3.921,1.218),(5.852,.285,8.443),CREAM,.042)
    m.box((0,3.825,5.478),(3.776,.851,.195),CORAL,.041)
    m.text("CHECK IN",(0,3.848,5.602),3.314,CREAM,.063)
    for x in (-2.383,2.383):
        for z in (4.791,2.637):
            m.pipe((x,0,z),(x,3.481,z),.181,CREAM,sides=14)
            m.pipe((x,0,z),(x,.58,z),.216,MINT,sides=14)
            m.pipe((x,3.04,z),(x,3.39,z),.23,GOLD,sides=14)
    m.box((0,1.673,-2.272),(4.691,3.35,.204),TEAL)
    m.box((0,.042,.237),(4.8,.115,5.296),CREAM,.021)
    for j in range(9):
        m.box((0,.113,-1.899+j*.47),(4.663,.024,.232),SALT)
    m.box((0,.602,-.947),(3.625,1.109,.832),OAK,.049)
    m.box((0,1.219,-.948),(3.839,.155,.981),BROWN,.021)
    m.box((0,.798,-.491),(2.156,.471,.084),CREAM,.023)
    m.text("RECEPTION",(0,.808,-.425),1.873,RED,.031)
    m.box((0,2.104,-2.046),(3.941,1.686,.171),BROWN,.036)
    for j in range(3):
        for i in range(11):
            x = (i-5)*.341
            y = 1.601+.506*j
            m.box((x,y,-1.924),(.292,.402,.074),OAK)
            m.pipe((x,y+.127,-1.919),(x,y+.127,-1.839),.027,GOLD,sides=6)
            if (i*3+j)%7:
                m.box((x,y-.024,-1.843),(.109,.246,.035),[CREAM,CORAL,MINT][j],.012,rot(0,0,(i%3-1)*11))
    m.box((0,2.065,-2.419),(3.116,1.479,.145),CREAM,.042)
    m.text("NO VACANCY",(0,2.09,-2.512),2.65,RED,.032,rot(0,180))
    m.save("drift_inn",.89,10)


def build():
    hotel(Model())
