"""Outer railway geometry. The skew spans have their own image-constrained bearing.
Outside the spans a C1 blend rejoins the sampled OSM linework, including the grade separations.
"""
from geobase import data
from mesh import *
from grade import ramp
from scipy.interpolate import PchipInterpolator
from functools import lru_cache
PATHS={
    705.:(1412612186,1036332992,1036332993,945988008),
    727.:(1086643643,1036332996,1036332994,1036332995),
    759.:(1412612187,945988006,846863445,846863446,945988009),
    766.1:(1412612188,945988005,846863448,846863447,945988010),
    804.:(1036427012,1036332989,1036332988,1036332987,1036332986),
    834.:(1412612189,1036427014,1036427015,1036332984)
}
class Alignment:
    def __init__(self,k,slope,y):
        self.k=k;self.slope=slope;self.y=y
        self.dz=1./sqrt(1.+slope*slope)
        pts=sorted({(z,x) for item in data() if item.id in PATHS[k] for x,z in item.pts})
        z,x=zip(*pts)
        self.curve=PchipInterpolator(z,x,extrapolate=True)
    def x(self,z):
        ratio=ramp(43.,151.,abs(z))
        primary=self.k+z*self.slope
        if ratio<.0001:return primary
        residual=1.31 if self.k in (759.,766.1) else 2.88
        return primary+(float(self.curve(z))+residual-primary)*ratio
    def grade(self,z):
        if self.k==727.:
            return self.y-5.667*(ramp(102.,420.,z)+ramp(-369.,-741.,z))+5.363*ramp(-38.,-172.,z)*ramp(-583.,-343.,z)
        if self.k==804.:
            return self.y+10.926*ramp(-37.,-151.,z)*(1.-ramp(-342.,-752.,z))
        return self.y
    @lru_cache(50000)
    def frame(self,u):
        z=u*self.dz
        x=self.x(z)
        yaw=atan2(2.,self.x(z+1)-self.x(z-1))
        return x,self.grade(z),z,yaw
    def point(self,u,d=0.,h=0.):
        x,y,z,yaw=self.frame(u)
        return (x-sin(yaw)*d,y+h,z+cos(yaw)*d)
    def normal(self,u):
        yaw=self.frame(u)[3]
        return (-sin(yaw),0,cos(yaw))
@lru_cache(None)
def path(k,slope,y):return Alignment(k,slope,y)
def intervals(start,end,step):
    count=max(1,math.ceil((end-start)/step))
    for i in range(count):yield start+(end-start)*i/count,start+(end-start)*(i+1)/count
def sweep(s,track,start,end,profile,color,kind,contact='',limit=1300,step=13.7,cap=True):
    """Profile is CCW in a local cross-section (lateral, height)."""
    if end<=start:return
    p=track.point
    for a,b in intervals(start,end,step):
        u=(a+b)/2
        pos=p(u)
        n=track.normal(u)
        m=s.mesh(kind,pos[0],pos[2],contact,limit)
        outer=[p(a,d,h) for d,h in profile]
        inner=[p(b,d,h) for d,h in profile]
        if cap:
            if abs(a-start)<.01:m.face(outer,color,side=sub(p(a),p(b)))
            if abs(b-end)<.01:m.face(inner,color,side=sub(p(b),p(a)))
        for j in range(len(profile)):
            v,h=profile[j]
            w,H=profile[j-1]
            norm0=add(scale(n,h-H),(0,w-v,0))
            m.quad(outer[j-1],outer[j],inner[j],inner[j-1],mul(color,1. if w>v else .905),side=norm0)
def runway(s,r):
    a,b=r.ends()
    P=r.alignment
    c=P.point
    limits=(-755./P.dz,771./P.dz)
    elevated=r.kind=='viaduct'
    flyover=r.kind=='beam'
    if r.kind in ('east','west'):r.truss(s)
    hi=(-641./P.dz,340./P.dz) if elevated else (-648./P.dz,-116./P.dz) if flyover else None
    if hi:
        # Catenary flyover profile with deep paired webs and separate parapets.
        head,tail=hi
        sweep(s,P,head,tail,[(-3.864,-1.37),(3.864,-1.37),(3.864,-.393),(-3.864,-.393)],'ded6bc','render','solid',1460)
        for d in (-1,1):
            x=2.683*d
            sweep(s,P,head,tail,[(x-.526,-3.448),(x+.523,-3.448),(x+.529,-1.324),(x-.523,-1.324)],'d8d1b8','precast','solid')
            x=3.627*d
            sweep(s,P,head,tail,[(x-.161,-.44),(x+.161,-.44),(x+.161,.36),(x-.161,.36)],'d8d2c6','render','solid')
            for u0,u1 in intervals(head,tail,11.24):
                s.beam(c(u0,d*3.561,1.197),c(u1,d*3.561,1.197),.079,.073,'818984','steel',r=757)
                for u in np.arange(u0,u1-.083,1.841):
                    s.post(*c(u,d*3.56,.164),1.057,.043,'888e89',r=460)
        supports=list(np.arange(a-4.7,head,-33.77))+list(np.arange(b+6.4,tail,33.74)) if elevated else list(np.arange(head+4.46,tail-1.348,33.6))
        # The two near crossing cross-heads bear on the side walls, not the carriageways.
        if elevated:supports+=[r.u(-14.88),r.u(14.88)]
        for u in supports:
            x,y,z,yaw=P.frame(u)
            side=abs(u)<max(abs(a),abs(b)) and a<u<b
            # Place a portal over the lower running track, avoiding the catenary and rail bed.
            other=path(705.,1.025,1.27) if elevated else path(834.,.851,1.4)
            off=(x-other.x(z))*sin(yaw)
            portal=not side and abs(off)<7.34
            if portal:
                start=min(-3.79,off-5.188);end=max(3.79,off+5.188)
                for t in (start,end):
                    X,_,Z=c(u,t)
                    s.post(X,-1.28,Z,y+1.28-3.995,.584,'aba89f','precast','solid',1120)
                s.beam(c(u,start-.713,-3.816),c(u,end+.713,-3.816),1.11,1.063,'b5b3a6','precast','solid',1270)
                continue
            if side:
                s.box(x,(-4.5+y-4.84)*.5,z,4.06,y-4.84+4.5,2.41,'c4bcab','precast',math.atan2(-.089,1.),block='solid')
            elif y>3.94:
                s.post(x,-1.957,z,y-4.736+1.957,1.679,'bfb9aa','precast','solid',1100)
            else:continue
            s.box(x,y-4.132,z,2.56,1.575,7.884,'c8c2b5','precast',yaw,block='solid',r=1350)
            for d in [-1,1]:
                s.box(x-sin(yaw)*d*2.68,y-3.476,z+cos(yaw)*d*2.68,1.729,.254,1.053,'6f6e67','rubber',yaw,r=590)
        if elevated:landings=[(limits[0],head),(tail,limits[1])]
        else:landings=[(limits[0],head),(tail,a),(b,limits[1])]
    else:landings=[(limits[0],a),(b,limits[1])]
    for start,end in landings:
        # Earthen shoulders meet the lower ground. Rail deck is supported even at slope changes.
        d=2.475 if r.kind=='box' else 3.16
        sweep(s,P,start,end,[(-d-2.66,-7.6),(d+2.66,-7.6),(d+.825,-1.041),(d,-.397),(-d,-.397),(-d-.825,-1.041)],'a29882','masonry','solid',1225)
        if hi:
            for u0,u1 in intervals(head,tail,14.):
                if c((u0+u1)*.5)[1]<4.75:
                    sweep(s,P,u0,u1,[(-3.,-5.7),(3.,-5.7),(3.,-1.342),(-3.,-1.342)],'beb3a1','precast','solid',1034)
            hi=None
        for off in [-1,1]:
            if (r.k==759 and off<0) or (r.k==766.1 and off>0):continue
            for u0,u1 in intervals(start,end,12.36):
                s.beam(c(u0,off*d,-.284),c(u1,off*d,-.284),.364,.403,'a19886','precast',r=971)
                s.beam(c(u0,off*d,.73),c(u1,off*d,.73),.075,.093,'91958a','steel',r=657)
                if abs(u0)<417:
                    for u in np.arange(u0,u1-.1,2.463):
                        s.post(*c(u,off*d,-.16),.89,.044,'a0a395',r=380)
    for off in [-.7175,.7175]:
        sweep(s,P,*limits,[(off-.065,-.155),(off+.065,-.155),(off+.043,.025),(off-.043,.025)],'706558','steel',limit=869,step=8.57)
    sweep(s,P,*limits,[(-2.451,-.493),(2.451,-.493),(2.322,-.212),(-2.322,-.212)],'897a64','masonry',limit=1030)
    for u in np.arange(-310.,310.,.621):
        s.box(*c(u,0,-.188),.281,.185,2.717,'857f70','precast',P.frame(u)[3],r=186)
    for u in np.arange(-873.,873.01,41.5714):
        sign=1 if r.k<762 else -1
        if r.kind=='box':sign=1 if r.k<762 else -1
        if r.k in (705.,834.):
            # Matched gantries are fastened to the bridge sides in the tightest grade separations.
            top=path(727.,.943,6.98) if r.k==705. else path(804.,.809,1.4)
            q=c(u)
            if abs(top.x(q[2])-q[0])<15. and top.grade(q[2])-q[1]>7.1:continue
        if r.kind in ('east','west') and a-.9<u<b+.9:continue
        off=sign*2.968
        yaw=P.frame(u)[3]
        s.box(*c(u,off,3.91),.32,8.4,.41,'afa99b','precast',yaw,block='solid')
        s.beam(c(u,off,6.12),c(u,-sign*.91,6.59),.122,.134,'7c827f','steel')
        s.beam(c(u,off,7.88),c(u,-sign*.91,6.58),.086,.086,'666964','steel')
        for dx in [0,.17,.34]:
            s.disk(c(u,off-sign*(.61+dx),6.8),.195,.092,'50575c','steel',mat(yaw,0,pi/2),145)
    for h in [5.79,6.83]:
        for u in np.arange(-873.,872.,41.5714):
            p=c(u,0,h)
            for t in [.25,.5,.75,1.]:
                q=c(u+t*41.5714,0,h-(.27 if h>6 else .035)*sin(t*pi))
                s.beam(p,q,.029,.032,'333833','steel',r=590)
                p=q

