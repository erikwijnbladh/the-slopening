"""The original boardwalk, including the ice cream tricycle and rescue hut."""
from kit import *
from shop import CREAM,CORAL,MINT,OAK,BROWN,GOLD,JADE,DARK,TEAL,RED,PINK,WHITE,IRON,BLACK

SUN = "ffc240"
WATER = "54c9ea"
BERRY = "f85583"
PALE = "ffbcca"


def umbrella(m,pos,scale,first,second,turn=0):
    m.place(pos,rot(0,turn,0),scale)
    m.pipe(O,(0,2.77,0),.041,OAK,sides=10)
    m.pipe((0,1.29,0),(0,1.51,0),.053,CREAM)
    m.ball((0,2.78,0),.067,GOLD,sides=9,rings=5)
    for j in range(12):
        verts = []
        for k in range(3):
            a = (j+.5*k)*tau/12
            d = V((sin(a),0,cos(a)))
            verts += [V((0,2.765,0)),d*.77+Y*(2.63+.021*(k%2)),
                      d*1.436+Y*(2.28+.02*(k%2)),d*1.441+Y*(2.129-.082*(k%2))]
        faces = [(0,1,5),(1,2,6,5),(2,3,7,6),(4,5,9),(5,6,10,9),(6,7,11,10)]
        color = first if j%2==0 else second
        m.mesh(verts,faces,color,smooth=False)
        m.mesh(verts,[tuple(reversed(f)) for f in faces],tint(color,.81),smooth=False)
        m.pipe(verts[0],verts[1],.012,CREAM,sides=5)
        m.pipe(verts[1],verts[2],.012,CREAM,sides=5)
    m.place()


def float_ring(m,p,r,w,axis=Z,first=CORAL,second=CREAM):
    basis = align(axis)
    for j in range(8):
        pts,faces = [],[]
        for i in range(5):
            u = tau*(j+i*.25)/8
            for k in range(10):
                a = tau*k/10
                pt = V((cos(u)*(r+w*cos(a)),w*sin(a),sin(u)*(r+w*cos(a))))
                pts.append(V(p)+basis @ pt)
                q = i*10+k
                b = i*10+(k+1)%10
                if i: faces.append((q-10,b-10,b,q))
        m.mesh(pts,faces,first if j%2==0 else second,rough=.45,recalc=False)


def trike():
    m = Model()
    for x in (-.831,.831):
        for z in (-.53,.53):
            m.ring((x,.391,z),.34,.055,BLACK,Z,20,7)
            m.ring((x,.391,z),.294,.014,CREAM,Z,18,4)
            m.pipe((x,.391,z-.057),(x,.391,z+.057),.078,SUN,sides=12)
            for i in range(6):
                a = i*tau/12
                off = V((.289*sin(a),.289*cos(a),0))
                m.pipe(V((x,.391,z))-off,V((x,.391,z))+off,.011,IRON,sides=5)
    m.box((0,.761,0),(2.14,.886,.942),MINT,.072,segments=3)
    m.box((0,1.183,0),(2.228,.191,1.081),CREAM,.043)
    m.box((0,1.116,0),(2.252,.056,1.086),BERRY,.013)
    m.box((0,.413,0),(2.159,.064,.984),TEAL,.014)
    m.box((0,.812,.482),(1.898,.41,.057),CREAM,.028)
    m.text("SUNDAE CLUB",(0,.812,.527),1.68,BERRY,.019)
    for x in (-.626,.05):
        m.box((x,1.287,0),(.62,.035,.747),IRON,.014)
        m.box((x,1.326,0),(.19,.049,.043),DARK,.012)
    for z in (-.35,.35):
        m.pipe((1.01,1.1,z),(1.47,1.32,z),.035,IRON)
    m.pipe((1.47,1.32,-.407),(1.47,1.32,.407),.047,BERRY)
    umbrella(m,(-.47,1.236,-.196),.937,BERRY,CREAM,18)
    # A giant wafer cone is bolted to the cart by the handle.
    m.pipe((.773,1.26,.051),(.773,3.019,.051),.043,JADE)
    m.pipe((.773,2.29,.051),(.773,3.214,.051),.029,"de893a",.324,16)
    m.pipe((.773,3.108,.051),(.773,3.227,.051),.341,SUN,.352,16)
    for i,c in enumerate([MINT,PALE,CREAM]):
        m.ball((.773-.055*sin(i*3),3.32+i*.361,.05+i*.052),
               (.378-i*.04,.296-.012*i,.363-i*.04),c,sides=16,rings=9)
        for j in range(9):
            a = tau*j/9+.2*i
            m.ball((.773+(.32-i*.036)*cos(a),3.23+i*.357,.052+i*.052+(.317-i*.035)*sin(a)),.09,c,sides=9,rings=5)
    m.ball((.7,4.291,.154),.113,RED)
    m.tube([(.692,4.338,.171),(.728,4.5,.179),(.823,4.556,.16)],.016,TEAL,sides=5)
    for i in range(3):
        m.pipe((-.781+i*.214,1.27,.352),(-.781+i*.214,1.68,.352),.081,[BERRY,SUN,MINT][i],sides=9)
        m.pipe((-.781+i*.214,1.65,.352),(-.781+i*.214,1.739,.352),.083,CREAM,.02,9)
    m.save("sundae_cart",.47,8)


def rescue():
    m = Model()
    for x in (-1.18,1.18):
        for z in (-.95,.95):
            m.box((x,1.76,z),(.202,3.51,.205),OAK,.011)
            m.box((x,.311,z),(.31,.622,.31),BROWN,.021)
        m.beam((x,.092,-.89),(x,3.42,.89),.116,.116,CREAM)
        m.beam((x,.092,.89),(x,3.42,-.89),.116,.116,OAK)
        m.beam((x,2.146,.85),(x,3.41,1.90),.118,.128,OAK)
        m.box((x,3.371,.46),(.151,.167,3.011),RED)
    m.box((0,3.564,.443),(3.48,.187,3.261),CREAM,.022)
    m.box((0,3.597,.443),(3.49,.061,3.278),CORAL)
    for x in (-1.356,1.356):
        for z in (-1.038,.947):
            m.box((x,4.832,z),(.136,2.442,.135),CREAM,.014)
        for i in range(12):
            y = 3.72+i*.193
            m.box((x,y,-.066),(.11,.188,2.08),tint(CORAL,m.rand.uniform(.9,1.08)),.008)
        m.box((x*1.044,5.211,-.221),(.062,.856,1.479),CREAM,.009)
        m.box((x*1.071,5.212,-.221),(.046,.733,1.309),TEAL,.008)
    for i in range(12):
        y = 3.72+i*.193
        m.box((0,y,-1.052),(2.632,.188,.089),RED,.007)
        if i<6 or i>10:
            m.box((0,y,.958),(2.684,.187,.117),CORAL,.007)
    m.box((0,5.234,.958),(.111,.98,.134),CREAM,.01)
    m.box((0,4.777,.966),(2.776,.091,.215),CREAM,.01)
    m.box((0,6.057,-.083),(3.527,.184,2.928),CREAM,.021,rot(-7))
    m.box((0,6.157,-.083),(3.598,.111,2.981),RED,.015,rot(-7))
    for j in range(10):
        m.box(((j-4.5)*.381,6.228,-.083),(.053,.054,2.972),CORAL,.008,rot(-7))
    m.box((0,5.895,1.146),(2.602,.521,.092),CREAM,.021)
    m.text("LIFEGUARD",(0,5.91,1.22),2.272,RED,.036)
    float_ring(m,(.74,4.21,1.09),.341,.091)
    m.text("03",(-.72,4.189,1.056),.67,CREAM,.042)
    for x in (-1.57,-.57,.82,1.57):
        m.box((x,4.113,1.947),(.095,1.082,.095),CREAM)
    for x,w in ((-1.071,1.101),(1.216,.827)):
        for y in (4.11,4.642):
            m.box((x,y,1.947),(w,.072,.089),CREAM)
    for x in (-.475,.65):
        m.beam((x,0,3.772),(x,3.6,2.17),.094,.137,BROWN)
        m.beam((x,.914,3.748),(x,4.648,2.071),.075,.075,CREAM)
        m.beam((x,0,3.748),(x,.984,3.748),.075,.075,CREAM)
    for j in range(12):
        m.box((.089,.289+j*.292,3.713-j*.134),(1.235,.089,.261),OAK,.007)
    m.pipe((-.998,6.06,.08),(-.998,8.42,.08),.043,CREAM)
    m.ball((-.998,8.448,.08),.095,GOLD)
    m.save("rescue_hut",.67,8)


def flag():
    m=Model()
    def grid(x,y):
        return V((x,y-.144*x*x,.151*sin(x*5+.9)))
    for i in range(14):
        x = i*.106
        y = .427*(1.0-i/15)
        yy = .427*(1.0-(i+1)/15)
        pts = [grid(x,y),grid(x,-y),grid(x+.106,-yy),grid(x+.106,yy)]
        m.mesh(pts,[(0,1,2,3),(3,2,1,0)],CORAL if i<10 else CREAM,smooth=False)
    m.save("pennant",samples=0)


def chair(m,p,yaw,color):
    m.place(p,rot(0,yaw,0))
    for s in (-.378,.378):
        m.beam((s,.064,-.634),(s,.381,.723),.054,.049,OAK)
        m.beam((s,.046,.73),(s,.358,-.599),.054,.049,OAK)
        m.beam((s,.368,-.229),(s,.993,-.931),.057,.042,CREAM)
        m.box((s,.364,.373),(.067,.056,1.299),CREAM)
    for j in range(7):
        x = (j-3)*.10
        c = color if j%2==0 else CREAM
        m.box((x,.362,.377),(.101,.037,1.262),c)
        m.box((x,.661,-.579),(.101,.039,.978),c,0,rot(42))
    m.place()


def sunbeds():
    for k,color in enumerate([JADE,CORAL]):
        m=Model()
        umbrella(m,(0,0,-.478),1.07,color,CREAM)
        chair(m,(-.896,0,.057),-6,color)
        chair(m,(.896,0,.157),8,color)
        m.box((0,.243,.568),(.62,.462,.552),color,.04)
        m.box((0,.503,.568),(.641,.103,.562),CREAM,.024)
        m.pipe((-.105,.554,.528),(-.105,.781,.528),.066,PINK,sides=9)
        m.pipe((-.105,.746,.528),(-.027,.937,.577),.012,CORAL)
        m.save("sunbeds_%d"%k,.43,6)
    m=Model()
    float_ring(m,O,.526,.161,Y, BERRY,CREAM)
    m.save("float",.22,5)


def ball():
    m=Model()
    for j in range(8):
        points,faces=[],[]
        for lat in range(13):
            b = .082+lat*(pi-.164)/12
            for k in range(5):
                a = (j+k*.25)*tau/8
                points.append(.281*V((cos(a)*sin(b),cos(b),sin(a)*sin(b))))
                if k<4 and lat:
                    n = 5*lat+k
                    faces.append((n-5,n-4,n+1,n))
        m.mesh(points,faces,[CORAL,CREAM,WATER,CREAM,GOLD,CREAM,MINT,CREAM][j],recalc=False,rough=.31)
    for y in (-.279,.279):
        m.ball((0,y,0),(.036,.004,.036),CREAM)
    m.save("beach_ball",samples=0)


def build():
    trike()
    rescue()
    flag()
    sunbeds()
    ball()
