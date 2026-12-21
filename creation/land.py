"""Physical bare-earth mesh in the same coordinates as the streets.
Grid rows follow the tangent of Jinxing, include both lips of the retaining walls, with
continuous travel under terminal pads. Local relief is inferred, not a measured DEM.
"""
from grade import *
from mesh import *
from street import path_mesh,samples
from shapely.geometry import Point
from geobase import ways
import random
watercourse=[(-323,-10.92),(-192,-9.71),(-136,-9.643),(-50,-9.891),(125,-9.79),(262,-9.176),(321,-9.416),(360,-10.494),(412,-14.272),(526,-23.791),(598,-30.53),(625,-33.145)]
@lru_cache(None)
def canal(x):
    return float(np.interp(x,*zip(*watercourse)))
@lru_cache(None)
def clean(x,tpositive):
    clearing=max(window(-568,342,x,64),window(908,1234,x,74),window(2136,2294,x,207))
    if not tpositive:clearing=max(clearing,window(1540,1760,x,50),window(787,1008,x,45))
    if tpositive:clearing=max(clearing,window(335,765,x,37),window(1740,1873,x,83))
    return clearing
def level(x,z):
    t=z-mid(x);d=abs(t)
    if d<26.72 and -580<x<2252:
        return yroad(x,t)-.123
    lip=outer_grade(x)*(1.-ramp(26.718,27.445,d))
    if d<27.45:return lip-.082
    trace=.19*sin(.052*x+.017*z)+.16*cos(.064*z)+.46*sin(.018*x-.027*z)+.29*sin(.008*z)
    relief=.38*trace-.474
    field=-.078+ramp(27,84,d)*(-.022+relief*(1.-clean(x,t>0)))
    # Small concrete-lined field drain, crossed on culverts at both access roads.
    if -325<x<629 and t<0:
        a=abs(z-canal(x))
        field-=window(-319,618,x,4.71)*1.173*ramp(3.46,1.608,a)
    if d>574:
        field+=ramp(574,1664,d)*(1.59*sin(.009*x+.011*z)+2.107*sin(.004*z)-3.72)
    return field
def canals(s):
    for a,b in [(-319,-305.),(-266.63,-141.063),(-130.39,618.)]:
        for start,end in zip(np.arange(a,b,4.),np.arange(a+4,b+4.,4.)):
            end=min(b,end)
            for side in [-1,1]:
                edge=s.mesh('precast',start,canal(start),'solid')
                pp=[]
                for x in [start,end]:
                    z=canal(x)
                    pp.append([(x,y,z+side*d) for y,d in [(-1.43,1.19),(-.614,1.298),(-.127,2.128),(.028,2.192),(.034,2.581),(-.16,2.718),(-1.417,2.754)]])
                for j in range(6):
                    edge.quad(pp[0][j],pp[1][j],pp[1][j+1],pp[0][j+1],'949187',side=(0,1,-side if j<3 else side))
            m=s.mesh('water',start,canal(start),range_m=1100)
            m.face([(x,-.694,canal(x)+d) for x,d in [(start,-1.311),(start,1.311),(end,1.311),(end,-1.311)]],'354232',side=(0,1,0))
    for x0,x1 in [(-305.,-266.63),(-141.063,-130.39)]:
        for x in (x0,x1):
            z=canal(x)
            s.box(x,-.23,z,.46,.342,5.131,'8a8c85','precast',block='solid')
            for h in [.29,.88]:s.box(x,h,z,.155,.115,5.343,'8d8982','steel',block='fence')
            for d in [-2.44,-1.19,0,1.197,2.438]:s.post(x,-.26,z+d,1.192,.078,'7e8785','steel')
    for w in ways(726,-260,930,-66):
        if w.id not in (1243596558,1243596559):continue
        poly=Polygon(w.pts)
        s.poly(poly,.044,'water','365245')
        ring=poly.exterior
        for (x,z),(X,Z) in zip(ring.coords,list(ring.coords)[1:]):
            s.beam((x,.159,z),(X,.159,Z),.89,.652,'958e7b','precast','solid')
            s.beam((x,.871,z),(X,.871,Z),.061,.092,'898e8b','steel','fence')
            n=math.ceil(hypot(X-x,Z-z)/2.862)
            for j in range(n):
                s.post(x+(X-x)*j/n,.38,z+(Z-z)*j/n,.577,.041,'818688','steel')
def terrain(s):
    # Identical sampling at shared tile borders prevents cracks, including the strip under the western link.
    base=[22.78,24,26.693,26.724,27.435,27.875,29.,31.,33.,35.,37.,39.]
    base+=list(np.arange(40.,52.5,.75))+list(range(54,128,3))+list(range(129,311,7))
    base+=[324,340,360,381,405,437,476,521,580,630,720,832,975,1150,1375,1610,1940,2300,2920]
    for x in range(-1560,3600,120):
        for sign in [-1,1]:
            ds=base.copy()
            if x>=2160 or x<-480:ds=[0.,3.71,4.632,8.,13.,18.31]+ds
            if sign>0 or x<-360 or x>660:
                ds=[v for v in ds if not (40.<=v<=52.5 and v!=int(v))]
            ds=[d*sign for d in ds]
            m=s.mesh('field',x+60,mid(x)+sign*66,'soil',0)
            rows=[]
            for X in samples(x,x+120,4):
                row=[]
                for d in ds:
                    z=mid(X)+d
                    row.append(((X,level(X,z),z),(X,z)))
                rows.append(row)
            path_mesh(m,rows,['eff2dc']*len(ds))
    canals(s)
    # Same ochre-green material to the limit of aerial observation.
    for X,X1 in [(-4700,-1560),(3600,6050)]:
        s.poly([(X,-3200),(X1,-3200),(X1,3200),(X,3200)],-6.8,'field','dfdfcb','soil',r=0)
