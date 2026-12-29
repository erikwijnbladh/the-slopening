"""Lido, boat and juice stand. The sand initially covers almost all of these."""
from kit import *
from shop import CREAM,CORAL,MINT,OAK,BROWN,GOLD,JADE,DARK,TEAL,RED,PINK,WHITE,IRON,BLACK
from seaside import float_ring, chair, PALE, BERRY, WATER
from coast import frond, LEAF


def lido():
    m = Model()
    # Mosaic coping and the classic blue band around the public pool.
    for sign in (-1,1):
        m.box((sign*4.338,.527,0),(.281,1.055,6.42),MINT,.042)
        m.box((sign*4.302,1.061,0),(.488,.123,6.631),CREAM,.027)
        m.box((sign*4.456,.77,0),(.094,.147,6.398),TEAL)
        m.box((0,.537,sign*3.052),(8.604,1.072,.313),JADE,.043)
        m.box((0,1.056,sign*3.076),(8.919,.133,.45),CREAM,.029)
        m.box((0,.762,sign*3.198),(8.899,.131,.09),TEAL)
        for i in range(23):
            m.box(((i-11)*.38,.933,sign*3.212),(.346,.105,.041),
                  PINK if i%2 else CREAM,.007)
        for i in range(17):
            m.box((sign*4.467,.933,(i-8)*.379),(.041,.105,.346),
                  PINK if i%2 else CREAM,.007)
        # Curved stainless steps.
        for j in range(2):
            x = sign*(1.63+j*.771)
            m.tube([(x,.14,3.719),(x,1.535,3.719),(x,1.792,3.56),(x,1.815,3.276),
                    (x,1.74,2.966),(x,1.519,2.771),(x,.559,2.771)],.039,IRON,8,rough=.27,metal=.55)
        for j in range(4):
            m.box((sign*2.013,.228+j*.278,3.706),(.786,.076,.24),CREAM,.009)
        for j in range(8):
            m.box((sign*4.512,.383,(j-3.5)*.787),(.041,.586,.073),TEAL)
    m.box((0,.067,0),(8.649,.14,6.302),TEAL)
    # Elevated diving platform and curved grab rails.
    for x in (-3.22,-2.16):
        for z in (-2.67,-3.74):
            m.pipe((x,.061,z),(x,3.971,z),.065,CREAM,sides=8)
        m.tube([(x,3.88,-3.78),(x,4.883,-3.74),(x,5.093,-3.36),(x,5.06,-2.04),
                (x,4.87,-1.844),(x,3.966,-1.85)],.041,IRON,8)
    for i in range(12):
        m.box((-2.69,.314+i*.312,-3.76),(1.091,.066,.213),CREAM,.009)
    m.box((-2.69,3.927,-1.95),(1.326,.149,4.163),CREAM,.028)
    m.box((-2.69,4.013,-1.855),(1.299,.054,3.961),PINK,.013)
    m.box((0,.538,3.318),(2.092,.792,.14),CREAM,.049)
    m.text("LIDO",(0,.56,3.403),1.419,TEAL,.04)
    m.save("pool",.55,7)
    m = Model()
    m.ring(O,.69,.261,BERRY,Y,32,12,rough=.42)
    m.tube([(0,.041,-.696),(0,.257,-.796),(-.097,.476,-.89),(-.04,.727,-.937),
            (.107,.889,-.916)],[.232,.189,.119,.134,.186],BERRY,16,rough=.42)
    m.ball((.139,.88,-.916),(.25,.213,.214),BERRY,sides=16)
    m.ball((.385,.843,-.932),(.135,.113,.113),CREAM)
    m.ball((.486,.781,-.942),(.096,.12,.099),BLACK,rot(0,0,29))
    for sign in (-1,1):
        m.ball((.229,.945,-.92+sign*.181),.046,BLACK,sides=8)
        m.ball((sign*.899,.038,.09),(.139,.26,.41),PALE,rot(-23,0,0))
    m.ball((0,.16,.726),(.207,.191,.32),BERRY,rot(-28,0,0))
    m.save("flamingo",.31,7)


def jetty_bar():
    m = Model()
    m.box((0,.076,0),(6.761,.143,4.601),BROWN,.027)
    for i in range(19):
        m.box(((i-9)*.35,.17,0),(.336,.098,4.588),tint(OAK,m.rand.uniform(.91,1.18)),.009)
    for x in (-2.475,2.475):
        for z in (-1.543,1.03):
            m.pipe((x,.16,z),(x,3.478,z),.121,OAK,sides=9)
            for y in (.39,.461,2.726,2.787,2.848):
                m.pipe((x,y,z),(x,y+.059,z),.147,"dbb079",sides=9)
    m.box((0,.681,1.039),(5.117,1.167,.622),TEAL,.02)
    for j in range(36):
        m.pipe(((j-17.5)*.142,.214,1.388),((j-17.5)*.142,1.311,1.387),
               .074,tint("c9914b",m.rand.uniform(.82,1.09)),sides=8)
    m.box((0,1.349,1.081),(5.386,.16,1.03),BROWN,.045)
    m.box((0,1.422,1.08),(5.394,.052,1.032),OAK,.021)
    for i in range(4):
        x = i*1.23-1.855
        m.pipe((x,.163,1.945),(x,.911,1.945),.098,TEAL)
        m.pipe((x,.197,1.945),(x,.357,1.945),.27,DARK,.164)
        m.pipe((x,.917,1.945),(x,1.079,1.945),.311,CORAL if i%2 else GOLD,bevel=.03)
        m.ring((x,.61,1.945),.244,.02,CREAM,Y,sides=16,detail=6)
        m.lathe((x,1.44,1.245),[(0,.059),(.159,.092),(.245,.105)],GOLD if i%2 else BERRY,sides=10)
        m.pipe((x,1.639,1.245),(x+.063,1.897,1.209),.014,CREAM,sides=6)
        m.pipe((x+.056,1.839,1.212),(x+.063,1.967,1.212),.186,CORAL if i%2 else MINT,.025,9)
    m.box((0,1.577,-1.584),(4.993,2.781,.212),JADE,.021)
    for y in (1.14,1.931,2.591):
        m.box((0,y,-1.336),(4.968,.076,.532),OAK)
        for i in range(12):
            x = (i-5.5)*.406
            m.lathe((x,y,-1.28),[(0,.087),(.254,.071),(.352,.036),(.421,.032)],
                    [MINT,CREAM,GOLD,PINK][(i+int(y*4))%4],sides=7)
            m.pipe((x,y+.096,-1.28),(x,y+.234,-1.28),.087,CREAM,sides=7)
    # Concentric tiers of overlapping thatch.
    for j in range(5):
        bottom = 3.066+.373*j
        rad = 3.74-.603*j
        for i in range(40):
            a = tau*i/40+.049*j
            direction = V((sin(a),0,cos(a)*.733))
            across = V((cos(a),0,-sin(a)*.733))
            base = direction*rad+Y*(bottom+m.rand.uniform(-.272,.06))
            upper = direction*(rad-1.04)+Y*(bottom+.86)
            c = tint("e39c40",m.rand.uniform(.72,1.26))
            pts = [base+across*(rad*.103),base-across*(rad*.103),upper-across*(rad*.066),upper+across*(rad*.066),
                   base+Y*.099,upper+Y*.098]
            faces = [(4,0,3,5),(1,4,5,2),(0,4,1),(1,2,3,0)]
            m.mesh(pts,faces,c,smooth=False)
    m.box((0,3.213,2.737),(3.262,.842,.128),TEAL,.053)
    m.text("THE RIND",(0,3.236,2.855),2.833,GOLD,.093)
    for j in range(6):
        x = (j-2.5)*1.074
        m.pipe((x,3.33,1.863),(x,2.596,1.863),.017,BROWN, sides=6)
        m.ball((x,2.57,1.867),(.164,.209,.164),[PINK,CREAM,MINT][j%3],sides=10,rings=6)
    m.ball((0,5.971,0),(1.119,1.57,1.071),GOLD,sides=16,rings=11)
    for j in range(7):
        y = 5.025 + j*.321
        r = 1.064-(y-6)**2*.237
        for i in range(13):
            a = (i+j*.5)*tau/13
            m.ball((r*cos(a),y,r*sin(a)),(.194,.201,.19),"ec842a",sides=6,rings=3)
    for i in range(9):
        frond(m,V((0,7.101,0)),i*2.4,.781+i*.063,2.494-i*.09,1.1,.358,LEAF[i%7],False)
    m.save("rind",.72,7)


def vessel():
    m=Model()
    # An old tour boat. Hull length along X. Curved sheer rises at both ends.
    def ring(r,h):
        pts = []
        for j in range(28):
            a = j*tau/28
            dx = cos(a)
            dz = sin(a)
            pts.append(V((4.942*r*dx,h+dx**4*.796,r*1.407*dz*(1-.38*dx))))
        return pts
    hull = [(.39,.054),(.86,.92),(.96,1.364),(1,2.24),(1.047,2.387)]
    for j in range(len(hull)-1):
        pts = ring(*hull[j])+ring(*hull[j+1])
        m.mesh(pts,[(k,k+28,(k+1)%28+28,(k+1)%28) for k in range(28)],
               [RED,JADE,CREAM,BROWN][j],smooth=False)
    m.mesh(ring(*hull[-1]),[tuple(reversed(range(28)))],OAK,smooth=False)
    for s in (-1,1):
        m.box((-.79,3.205,s*.872),(3.18,1.724,.142),CREAM,.017)
        for i in range(4):
            m.box((-1.914+i*.727,3.513,s*.963),(.613,.81,.082),TEAL,.031)
        m.box((-1.07,2.551,1.061*s),(3.357,.123,.119),CORAL)
        for i in range(4):
            x = -2.695+1.079*i
            z = 1.467*s
            m.pipe((x,1.769,z-.05),(x,1.77,z+.05),.253,TEAL, sides=14)
            m.ring((x,1.769,z+.053*s),.219,.033,GOLD,Z,16,6)
    for x in (-2.316,.711):
        m.box((x,3.11,0),(.185,1.964,1.75),CREAM,.016)
    m.box((-.82,4.217,0),(3.842,.258,2.282),CORAL,.069)
    m.box((-.82,4.03,0),(3.768,.156,2.164),TEAL,.042)
    m.lathe((-1.746,4.216,0),[(0,.291),(.439,.327),(1.057,.409)],RED,sides=18)
    m.lathe((-1.746,5.246,0),[(0,.441),(.179,.411)],BLACK,sides=18)
    m.pipe((1.741,2.25,0),(1.741,9.941,0),.084,CREAM,.047,12)
    m.pipe((.041,8.419,0),(3.258,8.419,0),.051,OAK)
    for x in (-3.38,4.41):
        m.pipe((1.741,9.865,0),(x,2.651,0),.021,BROWN,sides=6)
    m.box((-1.032,4.691,.928),(2.675,.665,.088),TEAL,.041)
    m.text("SLOW BOAT",(-1.032,4.713,1.01),2.41,CREAM,.043)
    float_ring(m,(.971,2.669,1.415),.409,.119)
    m.save("tour_boat",.82,7)


def build():
    lido()
    jetty_bar()
    vessel()
