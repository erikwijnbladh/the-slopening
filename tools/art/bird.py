"""A small gull with independently pivoted shoulders and primaries."""
from kit import *

WHITE = "fffbea"
GREY = "bacada"
INK = "213747"
YELLOW = "f9a31d"


def body():
    model = Model()
    model.ball((0,.01,0),(.143,.132,.332),WHITE,rot(-8),12,8)
    model.ball((0,.07,.063),(.14,.102,.238),GREY,rot(-11),12,7)
    model.ball((0,.108,-.229),(.122,.129,.15),WHITE,sides=12,rings=8)
    model.pipe((0,.093,-.35),(0,.077,-.487),.049,YELLOW,.015,8)
    model.ball((0,.079,-.455),(.022,.024,.021),"f46025",sides=6,rings=4)
    for s in [-1,1]:
        model.ball((s*.092,.135,-.317),.022,INK,sides=7,rings=4)
        model.ball((s*.099,.146,-.331),.007,WHITE,sides=5,rings=4)
        model.ball((s*.063,-.096,.125),(.024,.024,.071),YELLOW,rot(12),6,4)
        model.ball((s*.062,.008,.342),(.077,.024,.187),WHITE,rot(-1,s*14),8,4)
    model.save("gull",.12,6)


def wing(name, side, sections, palette):
    model = Model()
    # Chord widths taper towards the dark pointed outer feathers. Pivots
    # at shoulder and wrist allow a flexible stroke, including the upstroke.
    for j in range(len(sections)-1):
        points = []
        for x,y,z,chord,thickness in sections[j:j+2]:
            for k in range(7):
                a = k*tau/7
                points.append(V((x*side,y+sin(a)*thickness,z+cos(a)*chord)))
        faces = [(k,(k+1)%7,7+(k+1)%7,7+k) for k in range(7)]
        faces += [tuple(range(7)),tuple(reversed(range(7,14)))]
        model.mesh(points,faces,palette[j])
    model.save(name,samples=0)


def build():
    body()
    for side in (-1,1):
        suffix = "left" if side<0 else "right"
        wing("gull_arm_"+suffix,side,[
            (0,.014,.021,.131,.044),(.174,.057,.013,.162,.042),
            (.343,.093,-.061,.124,.03)], [WHITE,GREY])
        wing("gull_wing_"+suffix,side,[
            (0,0,0,.127,.034),(.182,-.049,.057,.102,.027),
            (.291,-.084,.124,.056,.02),(.397,-.135,.24,.003,.003)],
            [GREY,INK,INK])
