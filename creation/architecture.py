"""Common facade and roof construction in local wall coordinates. Wall normal is on the right."""
from mesh import *
from math import *
from grade import *
import random
R=random.Random(613)
T=(0,1,0)
METAL='b2b5b7'
SEAL='30363d'
GLAZE='38617c'

class Wall:
    def __init__(self,s,a,b,flip=1):
        self.s=s; self.a=a
        dx,dz=b[0]-a[0],b[1]-a[1]
        self.length=hypot(dx,dz)
        self.yaw=atan2(dz,dx)
        self.along,_,normal=mat(self.yaw)
        self.sign=flip
        self.normal=scale(normal,flip)
    def p(self,u,y,out=0.):
        return (self.a[0]+self.along[0]*u+self.normal[0]*out,y,self.a[1]+self.along[2]*u+self.normal[2]*out)
    def beam(self,u,y,v,h,a,b,w,c='bbc0c3',k='steel',r=380):
        self.s.beam(self.p(u,y,a),self.p(v,h,b),w,w,c,k,r=r)
    def box(self,x,y,out,l,h,w,col,k='plain',r=700,block='',pitch=0,roll=0):
        self.s.box(*self.p(x,y,out),l,h,w,col,k,self.yaw,pitch,roll,block,r)
    def surface(self,x,y,width,height,out,k,col,uv=None,r=600):
        pos=self.p(x,y,out)
        m=self.s.mesh(k,pos[0],pos[2],range_m=r)
        pts=[self.p(x+u*width,y+v*height,out) for u,v in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]]
        if uv is None:uv=((0,1),(1,1),(1,0),(0,0))
        m.face(pts,col,uv=uv,side=self.normal)
    def window(self,x,y,w,h,out=0.,c=GLAZE,trim=METAL,split=2,bars=False,r=460,shadow=True):
        # Frame projects from the backing wall, glass is recessed under a shallow lintel.
        self.box(x,y,out+.042,w+.132,h+.132,.094,'3c4145','rubber',r)
        for j in range(split):
            u=x-.5*w+(j+.5)*w/split
            self.surface(u,y,w/split-.026,h-.018,out+.097,'fenestra',mul(c,R.uniform(.74,1.08)),r=r)
            if j:self.box(u-.5*w/split,y,out+.114,.044,h,.076,trim,'alu',r*.75)
        for i in [-1,1]:
            self.box(x+i*w*.5,y,out+.113,.052,h+.037,.058,trim,'steel',r*.8)
            self.box(x,y+i*h*.5,out+.116,w+.049,.048,.067,trim,'steel',r*.8)
        self.box(x,y-h*.5-.052,out+.104,w+.211,.082,.233,'bebeb9','render',r*.81)
        if bars:
            self.box(x,y+h*.198,out+.144,w,.041,.047,trim,'alu',r*.56)
            for dx in np.arange(-w*.5+.059,w*.5,.16):self.box(x+dx,y,out+.21,.019,h+.113,.022,'626465','steel',r*.28)
        if shadow:self.box(x,y+h*.5+.063,out+.089,w+.196,.086,.192,'9b9d9a','render',r*.73)
    def door(self,u,w=2.84,h=3.04,out=.0,double=True):
        self.box(u,h*.5,out+.039,w+.14,h+.12,.12,SEAL,'trim',r=400)
        n=2 if double else 1
        for j in range(n):
            mid=u+(j-(n-1)*.5)*w/n
            self.surface(mid,h*.51,w/n,h*.94,out+.108,'fenestra','274853',r=500)
            self.box(mid,.24,out+.141,w/n,.36,.094,'91969c','alu',r=320)
            for sig in [-1,1]:
                self.box(mid+sig*(w/(2*n)-.048),h*.51,out+.176,.086,h*.974,.092,'c5cccd','alu',r=320)
            self.box(mid,1.192,out+.122,w/n,.064,.02,'e0dace','plain',r=280)
            offset=mid+(1 if j==0 else -1)*(.5*w/n-.21)
            self.s.post(*self.p(offset,.71,out+.266),.928,.024,'d2d4cf','zinc',r=150)
            for k in [.746,1.58]:self.box(offset,k,out+.215,.034,.034,.112,'cac7bf','alu',r=150)
        self.box(u,h,out+.133,w+.09,.102,.124,METAL,'alu',r=450)
        self.box(u,.055,out+.46,w+.18,.11,.909,'aaa599','kerb',r=220,block='curb')
    def cassette(self,a,b,y0,y1,c='d7d7d3',w=2.9,h=1.11,out=.082,stagger=False):
        n=ceil((b-a)/w);m=ceil((y1-y0)/h)
        W=(b-a)/n;H=(y1-y0)/m
        self.box((a+b)/2,(y0+y1)/2,out-.049,b-a,y1-y0,.092,'5e6062','plain',r=1100)
        for j in range(m):
            for i in range(n):
                y=y0+(j+.5)*H
                self.box(a+(i+.5)*W,y,out,W-.014,H-.014,.037,mul(c,R.uniform(.941,1.041)),'panel',r=795)
    def canopy(self,x,y,w,depth,edge='a6acaa',lights=True):
        self.box(x,y,depth/2,w,.192,depth,edge,'panel',r=980,block='solid')
        self.box(x,y+.099,depth-.055,w+.022,.35,.159,'bbc1c1','steel',r=910)
        self.box(x,y-.103,depth*.46,w-.12,.078,depth*.915,'777d81','steel',r=540)
        for j in np.arange(x-w/2+.7,x+w/2,1.6):
            self.box(j,y-.16,depth*.5,.037,.058,depth-.2,'979e9e','steel',r=285)
            if lights and int(j*2)%4==0:self.box(j,y-.186,depth*.599,.172,.075,.695,'e1e1cf','plain',r=215)
    def curtain(self,x0,x1,y0,y1,col='325677',out=.13,bays=0,rows=4):
        n=bays or max(1,round((x1-x0)/1.58))
        w=(x1-x0)/n
        h=(y1-y0)/rows
        for i in range(n):
            u=x0+(i+.5)*w
            tone=R.uniform(.85,1.17)
            for j in range(rows):
                y=y0+(j+.5)*h
                self.surface(u,y,w-.023,h-.021,out+.004,'fenestra',mul(col,tone*R.uniform(.88,1.04)),r=870)
            self.box(u-w/2,.5*(y0+y1),out+.031,.054,y1-y0+.016,.102,'35414a','alu',r=495)
        for j in range(rows+1):
            self.box(.5*(x0+x1),y0+j*h,out+.007,x1-x0,.052,.074,'4f6168','alu',r=580)
        self.box(x1,.5*(y0+y1),out+.031,.054,y1-y0+.016,.102,'41494c','alu',r=465)
    def lattice(self,a,b,y0=.19,y1=6.21,out=.43):
        # Actual through-openings in the golden screen (visible both sides in orbit).
        nx=round((b-a)/.45);ny=round((y1-y0)/.45)
        w=(b-a)/nx;h=(y1-y0)/ny
        c='edb93f'
        self.s.blocker(self.p((a+b)*.5,(y0+y1)*.5,out),(b-a,y1-y0,.218),mat(self.yaw))
        for j in range(nx+1):
            self.box(a+w*j,(y0+y1)/2,out,w*.56,y1-y0+h*.41,.193,mul(c,R.uniform(.91,1.025)),'enamel',r=555)
        for j in range(ny+1):
            self.box((a+b)/2,y0+j*h,out-.004,b-a,h*.535,.18,c,'enamel',r=555)
        for u in np.arange(a,b,1.82):
            self.box(u,(y0+y1)/2,out-.135,.047,y1-y0,.058,'c2a564','steel',r=180)
    def air(self,u,y,out=.255):
        self.box(u,y,out,1.,.636,.47,'cac9ba','render',r=365)
        self.box(u+.125,y,out+.241,.671,.519,.026,'555852','steel',r=230)
        self.s.disk(self.p(u+.13,y,out+.27),.437,.06,'262c2f','rubber',mat(self.yaw,0,pi/2),180)
        for j in range(12):self.box(u+.125,y-.242+j*.044,out+.31,.672,.009,.021,'b6b9b1','steel',r=132)
        for d in [-1,1]:self.box(u+d*.326,y-.346,out,.05,.061,.53,'717471','steel',r=175)
        self.box(u-.396,y-.385,out-.224,.038,1.5,.038,'8b8782','rubber',r=175)

def block(s,x0,x1,z0,z1,h,color='bfbdb5',base=-.25,kind='render',roof='9d9d98',solid='solid',detail=True):
    x=(x1+x0)*.5; z=(z1+z0)*.5
    w=x1-x0;d=z1-z0
    assert w>0 and d>0
    s.box(x,(base+h)*.5,z,w,h-base,d,color,kind,block=solid,r=1600)
    s.box(x,h+.056,z,w+.261,.138,d+.26,roof,'precast',r=1440)
    if detail:
        s.box(x,.27,z,w+.032,.78,d+.032,'85837d','masonry',r=710)
        for a in [-1,1]:
            s.box(x,h+.283,z+a*(d*.5-.115),w,.56,.236,color,'render',r=950)
            s.box(x+a*(w*.5-.116),h+.282,z,.24,.565,d,color,'render',r=950)
            s.box(x,h+.576,z+a*(d*.5-.115),w+.024,.065,.305,'b3b1a7','steel',r=720)
            s.box(x+a*(w*.5-.116),h+.574,z,.31,.065,d,'b3b1a7','steel',r=720)
    return (Wall(s,(x0,z1),(x1,z1)),Wall(s,(x1,z1),(x1,z0)),Wall(s,(x1,z0),(x0,z0)),Wall(s,(x0,z0),(x0,z1)))
def rooftop(s,x,z,y,scale_factor=1.):
    k=scale_factor
    for d in [-1,1]:s.box(x+d*1.035*k,y+.242,z,.184*k,.29,1.439*k,'777670','precast',r=640)
    s.box(x,y+.78*k,z,2.693*k,1.078*k,1.476*k,'a7a69d','render',r=680)
    for d in [-1,1]:
        s.box(x,y+.74*k,z+d*.746*k,2.55*k,.701*k,.061,'3b4041','steel',r=527)
        for j in range(6):s.box(x,y+(.48+j*.094)*k,z+d*.795*k,2.55*k,.027,.056,'888d8d','steel',r=280)
        s.post(x+d*.661*k,y+1.316*k,z,.086,.487*k,'666967',r=480)
        s.post(x+d*.661*k,y+1.38*k,z,.057,.401*k,'4b4f51',r=480)

