from kit import *

CREAM = "fff4c9"
CORAL = "f9523f"
RED = "b62c32"
MINT = "4acdc2"
JADE = "138990"
TEAL = "0c555c"
DARK = "173343"
BLACK = "172632"
GOLD = "ffb82c"
BRASS = "cc7944"
PINK = "ff8b67"
OAK = "bf7747"
BROWN = "784133"
WHITE = "fffbe8"
IRON = "879299"


def booth(m):
    # Plank floor, open counter and a window box with shutters.
    m.box((0,.062,.28),(4.83,.12,3.54),BROWN,.022)
    for i in range(19):
        x = (i-9)*.26
        m.box((x,.145,.28),(.249,.086,3.66),tint(OAK, m.rand.uniform(.91,1.12)),.012)
    for x in (-2.15,2.15):
        for z in (-1.24,1.22):
            m.box((x,1.51,z),(.20,2.94,.2),CREAM,.013)
            m.box((x,.39,z),(.244,.5,.246),JADE,.015)
            m.box((x,2.62,z),(.24,.24,.25),GOLD,.018)
        for i in range(14):
            y = .245 + i*.193
            m.box((x,y,-.28),(.142,.187,1.93),tint(MINT,m.rand.uniform(.84,1.0)),.01)
            if i<5:
                m.box((x,y,.97),(.14,.187,.72),MINT,.01)
    m.box((0,1.45,-1.23),(4.27,2.76,.115),TEAL)
    for i in range(15):
        y = .228+i*.182
        m.box((0,y,-1.217),(4.35,.174,.165),tint(JADE,m.rand.uniform(.88,1.06)),.01)
        if i<5:
            m.box((0,y,1.244),(4.25,.172,.12),tint(MINT,m.rand.uniform(.89,1.08)),.012)
    m.box((0,1.053,1.17),(4.72,.13,.69),OAK,.024)
    m.box((0,1.017,1.43),(4.68,.125,.18),CREAM,.016)
    m.box((0,2.571,1.11),(4.4,.15,.28),TEAL,.024)
    m.box((0,.281,1.303),(4.3,.085,.1),JADE,.009)
    for x in (-1.87,1.87):
        m.box((x,1.853,1.251),(.376,1.44,.084),TEAL,.018)
        for j in range(12):
            m.box((x,1.25+.111*j,1.323),(.34,.10,.045),JADE,.01,rot(18))
    # A shallow standing-seam roof, rain gutters and edge capping.
    m.box((0,2.881,0),(4.97,.146,3.34),TEAL,.018,rot(-5))
    for j in range(14):
        x = (j-6.5)*.352
        m.box((x,2.988,0),(.055,.065,3.38),JADE,.012,rot(-5))
    m.box((0,3.035,1.68),(5.09,.212,.12),MINT,.021)
    for s in (-1,1):
        m.box((s*2.455,2.886,0),(.13,.185,3.46),CREAM,.018,rot(-5))
        m.beam((s*2.2,2.12,1.33),(s*2.22,2.34,2.14),.054,.054,CREAM,.01)
    # A sun-faded scalloped canvas awning with individual stripes.
    for i in range(15):
        x = (i-7)*.338
        color = CORAL if i%2==0 else CREAM
        m.box((x,2.686,1.769),(.34,.044,1.143),color,.012,rot(25))
        points = [(-.169,.14),(-.169,.0)]
        points += [(.169*cos(pi+j*pi/10),.135*sin(pi+j*pi/10)) for j in range(1,11)]
        points.append((.169,.14))
        m.panel(points,(x,2.316,2.29),.038,color,.008)
    for x in (-1.34,1.34):
        m.box((x,3.335,1.435),(.133,1.31,.184),BROWN,.016)
    # Painted two-colour road sign. Deep text shadows read from across the island.
    shape = [(-2.155,-.418),(2.155,-.418),(2.331,0),(2.155,.418),(-2.155,.418),(-2.331,0)]
    m.panel(shape,(0,3.595,1.62),.158,CREAM,.027)
    m.panel([(x*.973,y*.883) for x,y in shape],(0,3.595,1.7),.088,TEAL,.018)
    m.text("CASH FOR SAND",(.009,3.564,1.767),3.765,BLACK,.055)
    m.text("CASH FOR SAND",(-.016,3.612,1.807),3.765,CREAM,.058)
    for x in (-2.035,2.035):
        m.ball((x,3.594,1.771),(.086,.086,.049),GOLD)
    for side in (-1,1):
        # Colourful little gooseneck lamps on the hut.
        x = side*1.58
        m.tube([(x,3.8,1.53),(x,4.104,1.53),(x,4.16,1.72),(x,4.143,1.94),(x,4.055,2.01)],.023,TEAL)
        m.lathe((x,3.95,2.01),[(0,.155),(.053,.108),(.076,.056),(.15,.048)],GOLD)
        m.ball((x,3.954,2.01),(.091,.059,.091),WHITE)


def counter(m):
    # Kettle-shaped inlet with a broad lip, foot pedal and a cast brass dollar.
    m.box((-.89,.7,1.68),(1.2,1.019,.628),RED,.076)
    m.box((-.89,.243,1.67),(1.273,.15,.72),DARK,.038)
    m.box((-.89,.734,1.737),(1.111,.968,.596),CORAL,.065)
    m.box((-.89,.353,2.016),(.586,.164,.174),BLACK,.024)
    m.box((-.89,.355,2.116),(.435,.065,.09),GOLD,.015)
    m.text("$",(-.89,.792,2.072),.325,CREAM,.044)
    for x in (-1.324,-.456):
        for y in (.481,1.075):
            m.ball((x,y,2.032),(.038,.038,.023),BRASS,sides=8)
    m.lathe((-.89,1.129,1.613),[(0,.382),(.193,.382),(.38,.599),(.45,.613),
                                (.447,.545),(.28,.399),(.19,.317),(.034,.32)],GOLD,
            sides=32,close=True,bevel=.014)
    m.pipe((-.89,1.22,1.613),(-.89,1.295,1.613),.342,BLACK,sides=24)
    m.ring((-.89,1.573,1.613),.579,.052,CREAM,Y,sides=32)
    # Register, keyboard, little receipt, six-pack of soft drinks and service bell.
    m.box((.82,1.198,1.186),(1.056,.191,.687),DARK,.032)
    m.box((.82,1.267,1.19),(.95,.113,.628),CREAM,.023)
    m.box((.82,1.588,1.109),(.914,.56,.58),CREAM,.059)
    m.box((.82,1.584,1.389),(.813,.451,.08),DARK,.03)
    m.box((.82,1.591,1.433),(.74,.363,.04),TEAL,.018)
    m.text("UPGRADES",(.82,1.608,1.466),.635,"9ef9a5",.01)
    m.box((.82,1.255,1.557),(.769,.083,.234),IRON,.013,rot(12))
    for j in range(8):
        for k in range(2):
            m.box((.54+j*.081,1.302+.017*k,1.588-.086*k),(.067,.041,.067),
                  CORAL if j==7 else CREAM,.008,rot(12))
    m.box((.746,1.881,1.08),(.44,.07,.111),DARK,.014)
    m.box((.746,2.01,1.095),(.348,.25,.016),WHITE,0,rot(-12))
    for i in range(4):
        m.box((.73,2.076-.034*i,1.064+i*.007),(.239,.008,.01),TEAL)
    m.lathe((.089,1.113,1.213),[(0,.13),(.044,.12),(.053,.106),(.121,.08),(.137,.031)],GOLD,
            sides=16,metal=.38,rough=.37)
    m.pipe((.089,1.225,1.213),(.089,1.304,1.213),.026,BRASS)
    m.ball((.089,1.3,1.213),(.042,.012,.042),GOLD)
    m.box((.729,.706,1.333),(1.512,.412,.097),CREAM,.018)
    m.text("WALK-INS WELCOME",(.727,.71,1.39),1.324,RED,.012)
    # Interior details
    for i in (0,1):
        x = -1.162+2.32*i
        for y in (.98,1.71,2.32):
            m.box((x,y,-.942),(1.772,.072,.44),OAK,.014)
            for s in (-.619,.619):
                m.beam((s+x,y-.24,-1.084),(s+x,y-.044,-.796),.047,.048,BROWN)
        for j,c in enumerate((GOLD,CORAL,WHITE,TEAL,RED,GOLD)):
            m.lathe((x-.59+.216*j,1.727,-.92),[(0,.068),(.242,.068),(.289,.031),(.381,.03)],
                    c,sides=9,rough=.32)
            m.pipe((x-.59+.216*j,1.8,-.92),(x-.59+.216*j,1.904,-.92),.071,CREAM,sides=9)
        for j,c in enumerate((GOLD,WHITE)):
            m.box((x-.4+.83*j,1.245,-.952),(.661,.45,.391),c,.021)
            m.box((x-.4+.83*j,1.461,-.952),(.683,.085,.41),TEAL,.013)
            m.box((x-.4+.83*j,1.29,-.74),(.186,.063,.029),IRON,.008)


def build():
    m = Model()
    booth(m)
    counter(m)
    m.save("cash_shack", .44, 12)
