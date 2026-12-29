"""Palm-sized beach finds and the Drift Inn's lost and found."""
from kit import *
from shop import CORAL, RED, TEAL, MINT, DARK, JADE, CREAM, GOLD, BLACK, WHITE, BRASS, OAK, BROWN, IRON, PINK

SILVER="d4e4e6"


def shell(m, color="f1a173"):
    m.ball((0,-.013,0),(.106,.055,.118),CREAM, sides=10,rings=5)
    for j in range(9):
        a = (j-4)*.277
        p = V((.071*sin(a),.006,.115-.132*cos(a)))
        m.ball(p,(.026,.041,.117),tint(color,1.05 if j%2 else .92),rot(0,-math.degrees(a)),7,5)
    m.box((0,.018,.105),(.154,.04,.055),color,.012,rot(12))


def star(m):
    m.ball(O,(.092,.037,.092),PINK,sides=8,rings=4)
    for j in range(5):
        d = V((cos(j*tau/5),0,sin(j*tau/5)))
        m.pipe(.029*d,.18*d,.051,CORAL,.012,8)
        m.ball(d*.085+Y*.034,.012,CREAM,sides=5,rings=3)
        m.ball(d*.133+Y*.02,.008,GOLD,sides=5,rings=3)


def coin(m):
    m.pipe(-Y*.028,Y*.025,.103,GOLD,sides=16,bevel=.007,metal=.28,rough=.39)
    m.ring(Y*.022,.086,.009,CREAM,Y,16,5,rough=.32)
    m.text("$",(0,.029,0),.061,BRASS,.006,rot(-90))


def bottle(m):
    m.lathe(O,[(-.185,.06),(-.151,.066),(.054,.066),(.115,.029),(.19,.03)],
            JADE,12,Z,rough=.18)
    m.pipe((0,0,-.115),(0,0,.033),.067,CREAM,sides=12)
    m.pipe((0,0,.168),(0,0,.204),.035,OAK,sides=10)
    m.pipe((0,0,-.068),(0,0,-.013),.07,RED,sides=12)


def pearl(m):
    m.ball(O,.104,"c3edf2",sides=12,rings=7,rough=.19,metal=.19)
    m.ball((-.042,.086,-.041),.016,WHITE,sides=6,rings=3)


def crystal(m):
    def make(x,y,z,s,c):
        m.lathe((x,y,z),[(-.102*s,.069*s),(.073*s,.085*s),(.165*s,.009*s)],c,6,
                axis=V((x*4,1,z*4)),smooth=False,rough=.23,metal=.18)
    make(0,0,0,1.26,"38c5ae")
    make(-.084,-.014,.005,.77,"88f4ce")
    make(.071,-.034,.073,.81,"34abc4")


def chest(m):
    m.box((0,-.021,0),(.396,.236,.253),OAK,.022)
    m.box((0,.111,0),(.412,.084,.269),BROWN,.021)
    for s in (-1,1):
        m.box((s*.139,0,0),(.048,.323,.282),GOLD,.015)
    m.box((0,.053,.141),(.085,.091,.022),GOLD,.011)
    m.box((0,.055,.156),(.024,.043,.012),BLACK,.005)


def duck(m):
    m.ball((0,-.042,-.021),(.136,.102,.164),GOLD,sides=20,rings=12)
    m.ball((0,.072,.062),(.104,.111,.095),GOLD,sides=18,rings=10)
    m.ball((0,-.01,-.162),(.06,.059,.073),GOLD,rot(30))
    for sign in (-1,1):
        m.ball((sign*.115,-.031,-.017),(.036,.054,.096),"f9a312",rot(17))
        m.ball((sign*.071,.099,.131),.017,BLACK,sides=9,rings=6)
        m.ball((sign*.07,.106,.143),.0055,WHITE,sides=6,rings=4)
    m.ball((0,.041,.164),(.071,.032,.066),CORAL)
    m.ball((0,.058,.176),(.074,.023,.067),"ff7318")


def sandal(m):
    m.ball((0,0,0),(.097,.024,.219),MINT,sides=20,rings=7)
    m.ball((0,-.019,0),(.104,.023,.228),JADE,sides=20,rings=7)
    for s in (-1,1):
        m.tube([(.088*s,0,.014),(.073*s,.065,-.017),(.014*s,.066,-.092),(0,.017,-.143)],.015,CORAL)
    m.ball((.001,.066,-.106),.025,CREAM)


def key(m):
    m.ring((-.096,0,0),.067,.017,GOLD,Y)
    m.box((.063,0,0),(.242,.027,.039),GOLD,.006)
    for x in (.184,.118):
        m.box((x,0,.024),(.031,.029,.104),GOLD,.007)
    m.box((-.192,.007,.038),(.129,.052,.197),CORAL,.018)
    m.text("404",(-.192,.042,.038),.104,CREAM,.009,rot(-90))


def glasses(m):
    for x in (-.11,.11):
        m.box((x,0,0),(.212,.163,.065),CORAL,.031,rot(0,0,x*58))
        m.box((x,0,.025),(.182,.138,.049),BLACK,.021,rot(0,0,x*58),rough=.13)
        m.box((x-.036,.003,.052),(.021,.116,.005),TEAL,.002,rot(0,0,-24))
        m.pipe((x*1.83,.054,0),(x*1.81,.031,-.19),.015,RED)
    m.box((0,.021,0),(.066,.031,.042),CORAL,.007)


def camera(m):
    m.box(O,(.381,.216,.121),SILVER,.025)
    m.box((0,-.031,0),(.389,.132,.125),DARK,.018)
    m.pipe((.04,-.016,.052),(.04,-.016,.14),.089,BLACK,sides=20)
    m.ring((.04,-.016,.141),.074,.011,SILVER,Z,20,6)
    m.ball((.04,-.017,.14),(.061,.014,.061),TEAL,rot(90),rough=.11)
    m.box((.134,.115,0),(.054,.025,.048),CORAL,.009)
    m.box((-.098,.101,0),(.091,.07,.111),DARK,.009)
    m.box((-.098,.104,.049),(.076,.056,.031),MINT,.006)


def lotion(m):
    m.box(O,(.159,.318,.103),GOLD,.041)
    m.box((0,-.174,0),(.149,.079,.095),CREAM,.021)
    m.box((0,.024,.05),(.131,.167,.017),CORAL,.008)
    m.text("SPF",(0,.067,.062),.084,CREAM,.006)
    m.text("9000",(0,-.013,.064),.094,CREAM,.006)


def popsicle(m):
    m.box((0,-.153,0),(.047,.239,.028),OAK,.012)
    m.box((0,.095,0),(.18,.248,.096),PINK,.042)
    m.box((0,-.012,0),(.185,.146,.1),CORAL,.026)
    m.box((0,.043,0),(.187,.037,.107),CREAM,.016)
    for s in (-1,1):
        m.box((.039*s,.133,.05),(.025,.109,.006),CREAM,.002)


def pineapple(m):
    m.ball((0,-.04,0),(.147,.186,.147),GOLD)
    for j in range(5):
        for i in range(9):
            a = tau*(i+j*.5)/9
            r = .146-.009*abs(j-2)**2
            m.ball((r*cos(a),-.04+(j-2)*.059,r*sin(a)),.03,"ec931e",sides=6,rings=3)
    for i in range(9):
        a = tau*i/9
        m.pipe((0,.105,0),(.095*cos(a),.294-i*.016,.084*sin(a)),.045,
               "62ba3c" if i%2 else "23995a",.003,6)


def gold_shell(m):
    shell(m,GOLD)


def phone(m):
    m.box((0,-.048,0),(.401,.183,.291),CORAL,.048)
    m.ring((0,.015,.087),.105,.021,CREAM,Y,18,6)
    m.box((0,.071,-.066),(.459,.071,.089),RED,.029)
    for x in (-.174,.174):
        m.pipe((x,.023,-.067),(x,.095,-.067),.068,RED,.06,14)
    m.tube([(-.201,.08,-.059),(-.289,.046,-.062),(-.319,-.039,.021),(-.184,-.066,.099)],.014,BLACK)


def tooth(m):
    m.panel([(-.15,.095),(-.05,-.108),(.007,-.205),(.124,.105)],O,.088,CREAM,.019)
    m.box((0,.121,0),(.338,.105,.112),BROWN,.039)


def bell(m):
    m.lathe(O,[(-.142,.177),(-.109,.192),(-.08,.157),(-.067,.115)],DARK,22,bevel=.006)
    m.lathe(O,[(-.051,.169),(.012,.148),(.077,.101),(.102,.049),(.104,.021)],
            GOLD,22,bevel=.007,metal=.28,rough=.22)
    m.pipe((0,.088,0),(0,.17,0),.021,BRASS)
    m.ball((0,.176,0),(.068,.024,.068),GOLD)


def build():
    for item in (duck,sandal,key,glasses,camera,lotion,popsicle,pineapple,gold_shell,phone,
                 tooth,bell,shell,star,coin,bottle,pearl,crystal,chest):
        m = Model()
        item(m)
        m.save("find_"+item.__name__,.14,7)
