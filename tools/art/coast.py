"""Plant life, rocky reefs and distant volcanic islands."""
from kit import *
from shop import CREAM, CORAL, MINT, OAK, BROWN, GOLD, JADE, DARK, TEAL, RED

LEAF = ["2e8956","4ea750","74b73f","327a42","579b3f","88bf44","227354"]


def frond(m, p, a, length, lift, droop, width, color, split):
    """Folded leaf, with tapering slits where the salt wind tore the tips."""
    heading = V((cos(a),0,sin(a)))
    cross = V((-sin(a),0,cos(a)))
    curve = m.rand.uniform(-.26,.26)
    tilt = m.rand.uniform(-.54,.56)
    count = 18 if split else 8
    midrib = []
    left, right = [],[]
    for i in range(count+1):
        t = i/count
        base = p + length*(heading*t + Y*(lift*t-droop*t*t) + cross*curve*t*t)
        midrib.append(base)
        w = width * (.09+sin(pi*t)**.66) * (1.18-.38*t)
        if i==count: w = .002
        for sign,edge in ((1,left),(-1,right)):
            slit = split and 2<i<count and i%3==sign+1
            q = .24 if slit else m.rand.uniform(.73,1.05)
            edge.append(base + w*q*(cross*sign + heading*(.32+.25*t) + Y*(-.33+tilt*sign)))
    for i in range(count):
        for side,edge in enumerate((left,right)):
            col = tint(color,(.81+.25*i/count)*(.86+.14*side))
            pts = [midrib[i],edge[i],edge[i+1],midrib[i+1]]
            if side: pts.reverse()
            m.mesh(pts, [(0,1,2),(0,2,3)],col,smooth=False)
            m.mesh(pts, [(0,2,1),(0,3,2)],tint(col,.72),smooth=False)
    if split:
        m.tube(midrib[:14],[.034-j*.002 for j in range(14)],"a4b340",5)


def palm(m):
    def trunk(t):
        return V((1.37*t*t - .28*sin(t*pi),6.36*t,.34*t*t))
    for j in range(22):
        p,q=trunk(j/22),trunk((j+1.1)/22)
        w = .244-j*.004 + .14*math.exp(-j*.68)
        m.pipe(p,q,w,tint("aa6944",m.rand.uniform(.94,1.18)),w*.896,sides=10)
        m.pipe(p,p.lerp(q,.124),w*1.04,"865238",w,10)
    p = trunk(1)
    for i in range(20):
        fraction = i/19
        angle = i*2.4001
        lift = .38+fraction*.96
        length = 2.98-fraction*.91
        frond(m,p,angle,length,lift,1.21-.53*fraction,.507 if i<15 else .414,
              LEAF[i%len(LEAF)],True)
    for i in range(7):
        a = i*tau/7
        m.ball(p+V((.28*cos(a),-.069-.29*(i%2),.28*sin(a))),(.172,.235,.174),
               ["75402c","9d6a30","7b873a"][i%3],rot(0,i*47,-11),10,6)
    m.save("palm",.71,4)


def shrub(m):
    for i in range(19):
        frond(m,O,i*2.4,m.rand.uniform(.46,.93),m.rand.uniform(.85,2.0),.78,
              .148,LEAF[i%7],False)
    for i in range(8):
        a = 2.4*i
        pt = V((.44*cos(a),m.rand.uniform(.32,.68),.44*sin(a)))
        for j in range(5):
            angle = tau*j/5
            m.ball(pt+V((.067*cos(angle),.036,.072*sin(angle))),(.075,.028,.058),
                   CORAL if i%2 else "fe9a29",rot(15,j*-72,0),6,4)
        m.ball(pt+Y*.063,.041,GOLD,sides=6,rings=4)
    m.save("hibiscus",.25,5)


def grass(m):
    for i in range(38):
        a = i*2.4
        d = V((cos(a),0,sin(a)))
        r = V((-sin(a),0,cos(a)))
        t = m.rand.random()
        p = d*t*.28-Y*.044
        h = m.rand.uniform(.34,.88)*(1-t*.54)
        w = m.rand.uniform(.016,.039)
        b = p + d*(.16*t+.018) + Y*h*.60
        tip = p+d*(.5*t+.04)+Y*h
        color = m.rand.choice(["91ad45","689248","4c8f49","bcc955","e0d275"])
        verts = [p-r*w,p+r*w,b+r*w*.57,b-r*w*.57,tip]
        m.mesh(verts,[(0,1,2,3),(3,2,4),(3,2,1,0),(4,2,3)],color,smooth=False)
    m.save("beach_grass", .27, 4)


def boulder(m, p, size, color, steps=10, faceted=False):
    points,faces=[],[]
    skew = m.rand.uniform(-.16,.16)
    for j,(h,r) in enumerate([(-.55,.69),(-.21,1),(.26,.9),(.53,.53)]):
        for i in range(steps):
            a = tau*i/steps+.15*j
            rad = r*m.rand.uniform(.76,1.13)
            points.append(V(p)+V(size)*V((rad*cos(a),h+m.rand.uniform(-.08,.08),rad*sin(a)+skew*j)))
            k = j*steps+i
            n = j*steps+(i+1)%steps
            if j:
                faces.extend([(k-steps,k,n),(k-steps,n,n-steps)])
    faces += [tuple(range(steps)), tuple(reversed(range(steps*3,steps*4)))]
    m.mesh(points,faces,color,smooth=not faceted)


def basalt(m):
    for i in range(7):
        a = 2.4*i
        s = 1.7-i*.196
        boulder(m, (.84*cos(a),.12,.8*sin(a)),(s*.69,s,s*.68),
                m.rand.choice(["846457","856f6b","63565a","554b55","9f8276"]),9)
    m.save("reef",.94,9)


def islet(m):
    for j in range(6):
        a = 2.4*j
        h = 16.8-2.1*j
        x,z = 9*cos(a),10*sin(a)
        boulder(m,(x,h*.38,z),(h*.67,h*1.12,h*.61),"677572",12,True)
        boulder(m,(x,h*.739,z),(h*.6,h*.5,h*.65),"5b9664",10,True)
        for k in range(7):
            a = 2.4*k
            boulder(m,(x+.51*h*cos(a),h*.78,z+.51*h*sin(a)),
                    (h*.19,h*.21,h*.2),m.rand.choice(LEAF),5,True)
    boulder(m,(0,-.7,0),(23.1,3.8,24.3),"e4c793",20)
    m.save("islet",3.9,5)


def boat(m):
    heights = [(0,.69),(.46,1.02),(.78,1.31)]
    for j in range(2):
        pts = [(r*cos(a*.1*pi),h,r*2.65*sin(a*.1*pi)) for h,r in heights[j:j+2] for a in range(20)]
        m.mesh(pts,[(k,k+20,(k+1)%20+20,(k+1)%20) for k in range(20)],
               TEAL if j==0 else CREAM,smooth=False)
    m.ball((0,.752,0),(1.32,.08,3.43),OAK)
    m.box((0,.985,.069),(1.29,.43,2.72),CREAM,.083)
    m.box((0,1.093,.045),(1.31,.129,2.42),DARK)
    m.pipe((0,.79,0),(0,9.37,0),.067,CREAM,.031)
    m.pipe((0,1.23,.1),(0,1.27,3.24),.054,BROWN)
    pts = [(0,1.3,-.08),(0,1.33,-3.45),(0,8.51,-.08)]
    m.mesh(pts,[(0,1,2),(2,1,0)],CORAL,smooth=False)
    pts = [(0,1.35,.085),(.49,1.36,1.7),(0,1.33,3.24),(0,6.1,1.53),(0,9.04,.085)]
    m.mesh(pts,[(0,1,4),(1,3,4),(1,2,3),(4,1,0),(4,3,1),(3,2,1)],CREAM,smooth=False)
    m.save("sailboat",.65,4)


def build():
    for part in (palm,shrub,grass,basalt,islet,boat):
        part(Model())
