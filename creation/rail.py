"""Railway complex. Six surveyed centre lines, skew culvert and concrete gallery."""
from grade import *
from alignments import path as centerline,runway
from mesh import *
from street import samples
import random
R=random.Random(98067)
# x-intercept at z=0, dx/dz, bridge type, relative running rail level
TRACKS=[(705.,1.025,'east',1.27),(727.,.943,'viaduct',6.98),
        (759.,.889,'box',.59),(766.1,.891,'box',.59),(804.,.809,'beam',1.4),
        (834.,.851,'west',1.4)]
def crossing(k,slope,d):
    x=k
    for _ in range(5):x=k+slope*(mid(x)+d)
    return x,mid(x)+d
def loc(k,slope,d,y):
    x,z=crossing(k,slope,d)
    return (x,y,z)
def profile_face(s,points,y0,y1,col,k='precast',contact='solid',r=1250,top=None):
    # skew slab in plan with solid, closed sides. Separate top and soffit tones.
    x,z=points[0];m=s.mesh(k,x,z,contact,r)
    bottom=[(x,y0,z) for x,z in points]
    roof=[(x,y1,z) for x,z in points]
    m.face(bottom,mul(col,.72),side=(0,-1,0))
    m.face(roof,top or col,side=(0,1,0))
    midpt=tuple(map(lambda a:sum(a)/len(a),zip(*bottom)))
    for j in range(len(points)):
        a,b=bottom[j-1],bottom[j]
        m.quad(a,b,roof[j],roof[j-1],col,side=sub(mix(a,b,.5),midpt))
def panel(s,k0,k1,skew,d0,d1,y0,y1,col='c6beac',material='precast',collide='solid',r=1150):
    pp=[crossing(k,skew,d) for k,d in ((k0,d0),(k1,d0),(k1,d1),(k0,d1))]
    profile_face(s,pp,y0,y1,col,material,collide,r)
def gallery(s):
    # Continuous front wall below a balustrade; higher retaining face at back of each cycle channel.
    for sign in (-1,1):
        def p(x,d,y):return (x,y,mid(x)+sign*d)
        for x in range(526,1028,4):
            X=min(1028,x+4)
            a,b=trench(x),trench(X)
            A,B=outer_grade(x),outer_grade(X)
            lip0=max(A+.51,a+1.22)
            lip1=max(B+.51,b+1.22)
            for d0,d1,lo0,lo1,hi0,hi1,stone in [
                (12.58,13.35,a-.18,b-.18,lip0,lip1,'ded8bd'),
                (13.31,17.07,a-.04,b-.04,A+.22,B+.22,'adae9f'),
                (26.72,27.46,A-.21,B-.21,.22,.22,'d8d5c7')]:
                m=s.mesh('precast',x,mid(x)+d0*sign,'solid')
                lower=[p(x,d0,lo0),p(X,d0,lo1),p(X,d1,lo1),p(x,d1,lo0)]
                upper=[p(x,d0,hi0),p(X,d0,hi1),p(X,d1,hi1),p(x,d1,hi0)]
                tone=mul(stone,R.uniform(.93,1.05))
                m.face(upper,tone,side=(0,1,0))
                m.quad(lower[0],lower[1],upper[1],upper[0],tone,side=(0,0,-sign))
                m.quad(lower[2],lower[3],upper[3],upper[2],tone,side=(0,0,sign))
                if x==526:m.quad(lower[3],lower[0],upper[0],upper[3],tone,side=(-1,0,0))
                if X==1028:m.quad(lower[1],lower[2],upper[2],upper[1],tone,side=(1,0,0))
            s.beam(p(x,12.50,a+.135),p(X,12.50,b+.135),.2,.27,'77756c','precast','solid')
            s.beam(p(x,12.51,lip0-.14),p(X,12.51,lip1-.14),.27,.23,'dedbc9','precast')
            s.beam(p(x,12.55,a+.45),p(X,12.55,b+.45),.089,.087,'9e998d','precast',r=310)
            # white rail, expansion joints, weep holes
            s.beam(p(x,12.787,lip0+.32),p(X,12.787,lip1+.32),.185,.189,'e0e1d9','painted',r=700)
            for j in range(2):
                u=x+j*2
                high=max(outer_grade(u)+.51,trench(u)+1.22)
                s.post(*p(u,12.78,high),.35,.079,'d0d1c8',r=400)
            s.box(*p(x,12.571,(a+lip0)/2),.022,lip0-a,.022,'706c64','plain',heading(x),r=195)
            if (x-526)%12==0:
                s.disk(p(x+.28,12.56,a+.36),.125,.056,'4f4d43','rubber',mat(0,0,pi/2),160)
            # perimeter railing over outer wall
            for h in [.33,1.24]:
                s.beam(p(x,27.1,h),p(X,27.1,h),.068,.064,'c5c7bd','steel',r=500)
            for j in range(16):
                u=x+.25*j
                if u>=X:break
                s.post(*p(u,27.1,.22),1.02,.036 if not j%8 else .017,'9da19b','steel',r=230)
            s.blocker(p((x+X)*.5,27.1,.715),(X-x,1.,.075),mat(heading(x)),'fence')
            if x%28==2 and not (688<=x<=875):
                # Low post lights carried by main retaining wall
                base=p(x,14.03,A+.215)
                s.post(*base,7.06,.076,'e4e3da','steel','solid')
                s.beam(add(base,(0,6.52,0)),add(base,(0,7.45,-sign*1.72)),.11,.097,'d3d1c1','steel')
                s.box(*add(base,(0,7.45,-sign*2.06)),.34,.147,.94,'aeaead','steel')
                s.box(*add(base,(0,7.374,-sign*2.06)),.31,.045,.86,'eae9ce','plain')
def culvert(s,k0,k1,slope,deep):
    y=-1.16 if not deep else -1.42
    # Three separated deck groups; the central one carries both the Beijing–Shanghai tracks.
    panel(s,k0,k1,slope,-28.9,28.9,y,.036,'c6bfae')
    for side in [1,-1]:
        wide=1.28 if deep else .97
        for d,w in [(0,wide),(14.55,1.53),(27.18,.78)]:
            if side<0 and d==0:continue
            start=-7.25 if d<17 else -4.91
            panel(s,k0+.18,k1-.18,slope,d*side-w,d*side+w,start,y+.04,'c2bcae')
            for t in [-1,1]:
                if d==0 or d!=27.18:
                    panel(s,k0+.17,k1-.17,slope,d*side+(w-.1)*t,d*side+(w+.38)*t,y-.335,y+.03,'b9b4a7')
        # longitudinal ceiling rebates
        for d in [2.1,4.37,6.64,8.91,11.18,16.9,19.7,22.3,25.]:
            panel(s,k0+.14,k1-.14,slope,(d-.04)*side,(d+.04)*side,y-.043,y+.01,'716f65','plain','',380)
        for kk in np.arange(k0+.96,k1-.4,2.36):
            for d in [wide+.01,12.55]:
                p=loc(kk,slope,side*d,-5.74)
                s.box(*p,.165,.11,.045,'f9d588','marker',heading(p[0]),r=160)
            if deep and int(round((kk-k0-.96)/2.36))%4==0:
                p=loc(kk,slope,side*10.35,y-.072)
                s.box(*p,1.53,.139,.32,'45433f','steel',heading(p[0]))
                s.box(*add(p,(0,-.079,0)),1.39,.046,.246,'ddd7bd','marker',heading(p[0]),r=400)
                s.special.append(['under_light',*p])
        edge=k0+.12 if side<0 else k1-.12
        panel(s,edge-.22,edge+.22,slope,-28.9,28.9,.011,.43,'d6d1be')
        panel(s,edge-.24,edge+.24,slope,-28.9,28.9,y-.084,y+.23,'c2c1b8')
        a=loc(edge,slope,-28.82,0);b=loc(edge,slope,28.82,0)
        for h in [.49,1.52]:
            s.beam(add(a,(0,h,0)),add(b,(0,h,0)),.083,.092,'bfbeb4','steel')
        n=math.ceil(math.dist(a,b)/.215)
        for i in range(n+1):
            s.post(*add(mix(a,b,i/n),(0,.43,0)),1.12,.036 if i%10==0 else .014,'b9b9af',r=260)
        # red warning on leading column; exact wording of the original cannot be resolved
        p=loc(edge,slope,0,-3.92)
        s.box(*p,.77,2.96,1.03,'bcb6a8','precast')
        p=add(p,(side*.397,0,0))
        s.box(*p,.037,2.06,.774,'cf3a2d','painted')
        for off in np.arange(-.84,.91,.32):
            s.box(*add(p,(side*.022,off,0)),.019,.12,.64,'f2e9cd','painted',roll=-.35,r=170)
    if not deep:
        # under girder stringers
        for dk in [-1.91,-.42,1.42,2.92]:
            c=.5*(k0+k1)+dk
            panel(s,c-.39,c+.39,slope,-26.8,26.8,y-.22,y,'978f82')

class Railway:
    def __init__(self,k,slope,kind,elev):
        self.alignment=centerline(k,slope,elev)
        self.k=k;self.slope=slope;self.kind=kind;self.y=elev
        self.yaw=atan2(1,slope)
        self.along,_,self.across=mat(self.yaw)
        # Cut approximately at approach retaining walls, parallel bearings to trunk, skew rail.
        self.a=self.u(-29.66);self.b=self.u(29.66)
    def u(self,d):
        x,z=crossing(self.k,self.slope,d)
        return z/self.along[2]
    def point(self,u,off=0.,h=0.):
        return self.alignment.point(u,off,h)
    def truss(self,s):
        a,b=self.ends()
        c=self.point
        blue='2a84b0';edge='438eb9'
        step=(b-a)/7
        H=11.69
        s.beam(c(a,0,-.79),c(b,0,-.79),8.36,.49,'736f62','precast','solid')
        for i in range(15):
            u=a+step*i/2
            s.beam(c(u,-4.33,-.76),c(u,4.33,-.76),.51,.89,'2e6581','painted','',900)
            if i==14:continue
            s.beam(c(u,-3.72,-1),c(u+step*.5,3.72,-1),.151,.2,'405e6f','steel')
            s.beam(c(u,3.72,-1),c(u+step*.5,-3.72,-1),.151,.2,'405e6f','steel')
        for sign in (-1,1):
            d=4.25*sign
            for h,height in [(H,.862),(-.13,1.48)]:
                s.beam(c(a,d,h),c(b,d,h),.632,height,blue,'painted')
                for k in (-1,1):
                    s.beam(c(a,d,h+k*height/2),c(b,d,h+k*height/2),.795,.085,edge,'painted')
            # balustrade on maintenance walk
            for h in [.36,1.04]:s.beam(c(a,d-sign*.49,h),c(b,d-sign*.49,h),.053,.069,'b4bdc4','steel')
            for u in np.arange(a,b,1.34):
                s.post(*c(u,d-sign*.49,.16),.90,.029,'adb6b9',r=330)
            for i in range(15):
                u=a+step*i/2
                up=not bool(i%2)
                h=H if up else 0
                h2=H if not up else 0
                s.box(*c(u,d,h),1.29,.9,.76,edge,'painted',self.yaw)
                for k in (-1,1):
                    s.box(*c(u+k*.55,d,h),.097,1.39,.789,blue,'painted',self.yaw)
                if i==14:break
                p=c(u,d,h)
                q=c(u+step/2,d,h2)
                s.beam(p,q,.38,.55,blue,'painted')
                for off in (d+.187,d-.187):
                    s.beam(c(u,off,h),c(u+step/2,off,h2),.067,.663,edge,'painted')
                for j in range(3):
                    bolt=c(u-.3+.30*j,d+.425*sign,h+.13)
                    s.disk(bolt,.115,.063,'54788d','steel',mat(self.yaw,0,pi/2),145)
            # Raking end struts between the extended upper nodes and the bearings.
            for x,ch in [(a,1),(b,-1)]:
                s.beam(c(x,d,H),c(x+ch*step*.36,d,-.28),.46,.56,blue,'painted')
            # upper wind bracing
            for i in range(7):
                u=a+step*i
                s.beam(c(u,d,H),c(u+step,-d,H),.23,.25,edge,'steel')
                if sign>0:
                    s.beam(c(u,-4.24,H),c(u,4.24,H),.43,.53,edge,'painted')
            s.beam(c(b,-4.24,H),c(b,4.24,H),.43,.53,edge,'painted')
        for u in (a,b):
            p=c(u,0,-1.3)
            s.box(*add(p,(0,-1.82,0)),4.22,3.66,10.2,'aea693','precast',self.yaw,block='solid')
            for off in [-4.25,4.25]:
                s.box(*c(u,off,-1.29),1.55,.48,1.16,'535e62','steel',self.yaw)
                s.box(*c(u,off,-1.66),2.07,.39,2.11,'cbc1a7','precast',self.yaw)
    def ends(self):
        if self.kind=='east':return -35.5,49.2
        if self.kind=='west':return self.a-5.2,self.b+5.2
        return self.a,self.b
    def run(self,s):runway(s,self)
def rail(s):
    gallery(s)
    culvert(s,745.75,784.9,.89,True)
    culvert(s,798.47,809.53,.809,False)
    for row in TRACKS:Railway(*row).run(s)
