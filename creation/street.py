"""Connected carriageway, branch geometry, tapered islands and road furniture."""
import random
from math import *
from shapely.geometry import LineString,Polygon
import numpy as np
from grade import *
from mesh import *
W=(0,1,0)
PAINT="e8e7dc"
R=random.Random(3862)
def samples(a,b,step=2):
    return [a]+[i for i in range(ceil(a),ceil(b)) if i%step==0 and i>a]+[b]
def path_mesh(m,rows,colors,face=(0,1,0)):
    # row = [(xyz, uv)...]. Sharing normals across the grade keeps highlights continuous.
    init=len(m.pos)
    n=len(rows[0])
    for i,row in enumerate(rows):
        for j,(p,uv) in enumerate(row):
            tangent=sub(rows[min(i+1,len(rows)-1)][j][0],rows[max(i-1,0)][j][0])
            transverse=sub(row[min(j+1,n-1)][0],row[max(j-1,0)][0])
            normal=norm(cross(transverse,tangent))
            if dot(normal,face)<0:normal=scale(normal,-1)
            m.vertex(p,normal,uv,colors[j])
            if i*j:
                v=init+n*i+j
                if dot(cross(transverse,tangent),face)>0:m.idx.extend((v-n-1,v-1,v-n,v-n,v-1,v))
                else:m.idx.extend((v-n-1,v-n,v-1,v-n,v,v-1))
def ribbon(s,a,b,ds,k='main',tint='ffffff',coll='pave',lift=0.,step=2):
    if b<=a:return
    pt=sorted(ds)
    for start in range(floor(a/120)*120,ceil(b/120)*120,120):
        A=max(start,a);B=min(start+120,b)
        m=s.mesh(k,start+60,mid(start+60)+pt[0],coll)
        rows=[[(road(x,d,lift),(x,d)) for d in pt] for x in samples(A,B,step)]
        path_mesh(m,rows,[tint]*len(ds))
def mark(s,x,end,d,width=.15,tint=PAINT):
    ribbon(s,x,end,[d-width*.5,d+width*.5],'paint',tint,'',.007)
def line(s,a,b,width=.12,c=PAINT,base=.007):
    v=sub(b,a);d=norm((-v[2],0,v[0]));j=scale(d,width*.5);h=(0,base,0)
    m=s.mesh('paint',a[0],a[2])
    m.quad(add(add(a,j),h),add(sub(a,j),h),add(sub(b,j),h),add(add(b,j),h),c,side=W)
def islands(s,poly,y,k='lawn',tint='ffffff',lift=.151,block='curb',stone='dedcd4',rounded=.0):
    # one continuous bevel profile, full low contact at edges, continuous driveable central cap
    p=Polygon(poly) if not isinstance(poly,Polygon) else poly
    if rounded:p=p.buffer(-rounded).buffer(rounded,quad_segs=4)
    if p.is_empty:return
    if p.geom_type=='MultiPolygon':
        for g in p.geoms:islands(s,g,y,k,tint,lift,block,stone)
        return
    p=p.simplify(.005,preserve_topology=True)
    p=p.segmentize(2)
    core=p.buffer(-.18,join_style='mitre')
    if core.is_empty or core.geom_type!='Polygon':core=p
    # use planar local inward normals at each corner; align top strip with inner profile
    from shapely.geometry.polygon import orient
    coords=list(orient(p,sign=1).exterior.coords)[:-1]
    M=len(coords)
    inner=[];rows=[];total=0.
    for j,(x,z) in enumerate(coords):
        def n(a,b):
            dx,dz=b[0]-a[0],b[1]-a[1]
            ll=max(.00001,hypot(dx,dz))
            return -dz/ll,dx/ll
        v=n(coords[j-1],coords[j]);u=n(coords[j],coords[(j+1)%M])
        scale=1/max(.72,1+v[0]*u[0]+v[1]*u[1])
        nx,nz=(v[0]+u[0])*scale,(v[1]+u[1])*scale
        base=y(x,z)
        profile=[]
        for offset,h in [(0,-.052),(.018,lift-.026),(.04,lift),(.177,lift),(.205,lift-.019)]:
            X,Z=x+offset*nx,z+offset*nz
            profile.append((X,base+h,Z))
        rows.append(profile)
        inner.append((X,Z))
    for j in range(M):
        a,b=rows[j],rows[(j+1)%M]
        dist=math.dist(a[0],b[0])
        if dist<.001:continue
        m=s.mesh('kerb',a[0][0],a[0][2],block,620)
        c=mul(stone,R.uniform(.85,1.04))
        for i in range(4):
            m.quad(a[i+1],b[i+1],b[i],a[i],c,uv=((total,(i+1)*.08),(total+dist,(i+1)*.08),(total+dist,i*.08),(total,i*.08)))
        total+=dist
    inside=Polygon(inner)
    if not inside.is_valid:inside=inside.buffer(0)
    if not inside.is_empty:s.poly(inside,lambda x,z:y(x,z)+lift-.018,k,tint,block,1.)
def strip_island(s,x0,x1,d0,d1,kind='lawn',radius=.67,level=.145):
    # polygon in local, road-relative coordinates. Densify along curved alignment.
    p=Polygon([(x0,d0),(x1,d0),(x1,d1),(x0,d1)])
    if radius:p=p.buffer(-radius).buffer(radius,quad_segs=6)
    pts=[(x,mid(x)+z) for x,z in p.segmentize(2).exterior.coords]
    islands(s,pts,lambda x,z:yroad(x,z-mid(x)),kind,lift=level)
def arrows(s,x,d,turn=0,reverse=False):
    sign=-1 if reverse else 1
    def mark_shape(points):
        shape=Polygon([(x+sign*u,mid(x+sign*u)+d+sign*v) for u,v in points])
        s.poly(shape,lambda a,b:pave(a,b-mid(a))+.009,'paint',PAINT)
    if abs(turn)<2:
        mark_shape([(-2.5,-.105),(.84,-.105),(.84,-.49),(2.5,0),(.84,.49),(.84,.105),(-2.5,.105)])
    if turn:
        sig=1 if turn>0 else -1
        mark_shape([(-2.5,sig*.105),(-2.5,-sig*.105),(-.72,-sig*.105),(-.25,sig*.32),(.04,sig*.32),(-.31,sig*1.18),(-.95,sig*.32),(-.61,sig*.32),(-.83,sig*.105)])
def zebra(s,x,sides=(1,-1),stop=1):
    for side in sides:
        for i in range(1,30):mark(s,x-2.1,x+2.1,side*(i*.789-.12),.42)
        if stop==side:mark(s,x-side*4.0-.22,x-side*4.0+.22,side*6.94,10.93)
def sidewalk(s,a,b,side):
    if b-a<1:return
    for x in range(a,b,80):
        X=min(x+80,b)
        ribbon(s,x,X,[side*22.9,side*26.7],'walk','e5e4df','walk',.14)
        for i in range(x,X,2):
            # bevel strips cut on expansion joints
            p=road(i,side*22.97,.059);q=road(min(i+1.996,X),side*22.97,.059)
            s.beam(p,q,.19,.161,'d1c7b6','kerb','curb',500)
        if 546<x<995:continue
        # restrained ochre tactile paving
        ribbon(s,x,X,[side*24.19,side*24.49],'tactile','e5c38c','',.145)
def pool(s):
    # 3 lanes each direction. Crown dies out through each level crossing.
    ribbon(s,-580,2252,[-12.6,-1.55,1.55,12.6])
    for side in (-1,1):
        ribbon(s,-580,2252,[side*12.6,side*17.2,side*22.9],'service','ffffff','pave')
        intervals=[(-580,-328),(-246,-157),(-117,78),(109,1086),(1107,1130),(1130,1326),(1373,1759),(1782,2140)] if side==1 else [(-580,-328),(-246,-157),(-117,1130),(1211,1326),(1373,1659),(1671,2170)]
        for a,b in intervals:sidewalk(s,a,b,side)
        for a,b in [(-580,-328),(-246,-155),(-116,522),(528,1026),(1035,1132),(1210,1327),(1373,2178)]:
            for z in (1.69,12.17):
                if z>10 and side==1 and a==-116:
                    mark(s,a,104,side*z);mark(s,131,b,side*z)
                elif z>10 and side==1 and b==2178:
                    mark(s,a,2072,side*z)
                    line(s,road(2072,z),road(2102,16.35))
                else:mark(s,a,b,side*z)
        for a,b in [(-580,-328),(-246,-155),(-116,1132),(1210,1327),(1373,2178)]:
            for z in (5.06,8.61):
                for x in range(a,b,9):
                    end=min(x+3,b)
                    if (side==1 and x>b-56) or (side==-1 and x<a+56):end=min(x+9,b)
                    mark(s,x,end,side*z)
        for a,b in [(-580,-328),(-246,-155),(-116,1132),(1210,1327),(1373,2198)]:
            for x in range(a,b,36):
                if 83<x<142 and side==1:continue
                p=road(x,side*12.30,.008)
                # drain with recessed dark slot + cast iron ribs
                s.box(*p,.78,.012,.38,'393b39','steel',heading(x),atan((trench(x+1)-trench(x-1))*.5),r=120)
                for j in range(11):
                    u=x+.068*(j-5)
                    s.box(*road(u,side*12.3,.018),.028,.016,.36,'79776c','steel',heading(u),r=70)
        for i in range(-380,2160,30):
            if -330<i<-246 or 524<i<1004 or 1130<i<1210 or 1330<i<1373:continue
            mark(s,i,i+1.6,side*21.48,.088,'e2ded4')
    for x,st in [(1135,1),(1207,-1),(1330,1),(1370,-1)]:zebra(s,x,stop=st)
    for x in [1020,1070,1114,1241,1295,1318,2015,2072,2133,2160]:
        for j,z in enumerate((3.28,6.83,10.38)):
            arrows(s,x,z,(-1 if j==0 else 0) if x<1135 else (-2 if j==0 and x>2010 else 0))
    for x in (1240,1292,1392,1448,1505,2140,2060):
        for z in (3.28,6.83,10.38):arrows(s,x,-z,reverse=True)
    for a,b in [(-580,-328),(-246,-156),(-118,526),(526.02,1028),(1028.02,1133),(1210,1327),(1373,2182)]:
        solid=526<=a<1028 or a==1210
        if a==1373:
            strip_island(s,a,2169,-1.52,1.52,'lawn',.67)
            strip_island(s,2169.013,b,-1.52,1.52,'walk',1.18)
        else:strip_island(s,a,b,-1.52,1.52,'walk' if solid else 'lawn',.87)
    strip_island(s,2190.92,2197.16,-1.52,1.52,"lawn",1.29)
    s.post(*road(2195.6,0,.135),2.47,.052,"aeb1ab","steel","solid")
    s.disk(road(2195.6,0,2.638),.828,.064,"9a9f9b","alu",mat(heading(2195.6),pi/2))

    for side in [-1,1]:
        groups=[(-580,-328),(-246,-156),(-118,104.5),(123,430),(479,526),(1029,1083),(1105,1132),(1210,1327),(1374,1593),(1614,1890),(1905,2059),(2060,2072)] if side==1 else [(-580,-328),(-246,-156),(-118,398),(447,526),(1028,1132),(1210,1327),(1374,1650),(1679,2092),(2102,2180)]
        for a,b in groups:strip_island(s,a,b,side*12.6,side*17.38,'lawn',1.16)
    # pier-protected central island extends through the concrete box, no planted strip down the slope
    for x in range(531,1026,3):
        X=min(x+3,1026)
        if 720<x<810:continue
        s.beam(road(x,0,.38),road(X,0,.38),.52,.51,'c3bfb2','precast','solid')
        s.beam(road(x,0,.77),road(X,0,.77),.22,.15,'d3d2c5','steel')
        s.post(*road(x,0,.58),.21,.071)


def branch(s,points,width,kind='service',h=-.004,center=False,kerbs=False):
    pts=LineString(points).segmentize(3)
    poly=pts.buffer(width*.5,cap_style='flat',join_style='round',quad_segs=6)
    s.poly(poly,h,kind,'ffffff','pave')
    for d in (-1,1):
        linepath=LineString(points).offset_curve(d*(width*.5-.24),quad_segs=6).segmentize(3)
        for p,q in zip(linepath.coords,list(linepath.coords)[1:]):
            if kerbs:s.beam((p[0],h+.055,p[1]),(q[0],h+.055,q[1]),.23,.17,'c6c1b1','kerb','curb',500)
            if width>6:line(s,(p[0],h,p[1]),(q[0],h,q[1]),.12,'e7e4d8')
    if center:
        for p,q in zip(pts.coords,list(pts.coords)[1:]):
            line(s,(p[0],h,p[1]),(q[0],h,q[1]),.14,'e2b745')
def corners(s):
    # Southern loop, two throats and a triangular refuge. The northern road is staggered.
    branch(s,[(1096.1,-10.12),(1094.79,-6.52),(1090.499,-2.125),(1086.2,.41),(1073.1,4.52),(1057.44,7.853),(976.34,16.5),(936.06,21.083),(929.75,25.31),(927.324,31.834),(929.794,46.453),(942.88,67.21),(953.23,97.3),(1037.72,210.425),(1038.11,229.638),(1250.42,530.367)],6.71)
    branch(s,[(1771,-70.6),(1777,-51),(1796,8),(1823,89),(1860,198),(1988,581)],7,kerbs=True)
    branch(s,[(1665,-100),(1660,-125),(1650,-161)],8)
    loop=[(1206,-59),(1202,-80),(1192,-91),(1178,-99),(1167,-103),(1155,-100),(1143,-90),(1136,-76),(1134,-55)]
    s.poly(loop,-.006,'service','ffffff','pave')
    branch(s,[(1167,-94),(1154,-131),(1131,-218),(1107,-318),(1077,-405)],13,h=-.011,center=True)
    islands(s,[(1189,-62),(1150,-58),(1149,-66),(1154,-78),(1167,-90),(1173,-90),(1185,-81),(1192,-69)],lambda x,z:-.005,'walk',rounded=3.4)
    islands(s,[(1184,-64),(1156,-61.8),(1158,-68),(1166,-77),(1174,-78),(1186,-71)],lambda x,z:.128,'lawn',rounded=2.6)
    for x,z in [(1198,-66),(1143,-62)]:
        for i in range(12):
            line(s,(x-5.3+i*.94,0,z-1.7),(x-5.3+i*.94,0,z+1.7),.47)
    for j in range(2):
        for i in range(13):
            x=2081+i*1.2
            line(s,road(x,12.34),road(x+2.15,12.75+i*.24),.28)
    # Luqiu: near NE-SW skew in local X, road west of junction narrows.
    def bx(z):return 2226+.207*(z+128)
    for d in (-1,1):
        start=mid(2226)+d*21.
        end=start+d*580
        branch(s,[(bx(start),start),(bx(end),end)],27,h=-.005,center=True,kerbs=True)
        for j in range(16,565,9):
            z=start+d*j
            for a in [-10,-6.65,-3.33,3.33,6.65,10]:
                line(s,(bx(z)+a,-.005,z),(bx(z+3.3)+a,-.005,z+3.3))
        for i in range(28):
            X=bx(start)-13+.94*i
            z=start+d*7-(X-bx(start))*.2
            line(s,(X,-.003,z-2),(X+.8,-.003,z+2),.44)
        for i in range(20,535,10):
            z=start+d*i
            for a in [-1,1]:
                p=(bx(z)+a*17,z)
                s.plants.append(['tree',p[0],0,p[1],R.uniform(7,11),'poplar' if a>0 else 'plane'])
    branch(s,[(x,mid(x)) for x in [2250,2260,2282,2337,2469,2500,2560,2650,2710,2840,3180,3359]],8,center=True)
    branch(s,[(2166,-100),(2179,-101),(2190,-99),(2199,-94),(2205,-83),(2213,-32),(2224,5)],7.2)
    branch(s,[(2169,-143),(2188,-154),(2197,-166),(2195,-181),(2187,-221)],7.3)
    islands(s,[(2184,-101),(2199,-100),(2201.5,-95),(2191,-98.3)],lambda x,z:0,'lawn',rounded=.41)
    islands(s,[(2178,-145),(2197,-147),(2193,-155)],lambda x,z:0,'lawn',rounded=.82)
    for i in range(15):
        x=2203+i*.15
        z=mid(x)+(i-7)*1.52
        line(s,(x-1.8,0,z),(x+1.8,0,z-.29),.42)
    for i in range(9):
        z=mid(2198)+i*1.34+1.7
        line(s,(2198,0,z),(2198,0,z+.68),.35)
    for i in range(9):
        line(s,(2188+i*.76,0,-95-i*.36),(2190.1+i*.76,0,-92-i*.36),.37)
    # road east of campus
    branch(s,[(-138.9,47.54),(-139.336,98.29),(-139.812,231.6),(-141.762,417.585),(-145.457,682.87)],21.82,kind='yard',h=-.014,center=False)
    branch(s,[(-135.69,3.78),(-135.41,-10.987),(-132.116,-23.4),(-129.08,-28.11),(-117.646,-39.88),(-110.501,-43.677),(-102.567,-44.33)],8.973,h=-.024)
    branch(s,[(-298.83,42.41),(-304.41,63.812),(-361.372,248.161),(-490.196,678.32)],33,center=True,kerbs=True)
    branch(s,[(-284.8,1.45),(-266.37,-59.91),(-214.586,-229.84),(-72.615,-696.854)],32.5,center=True,kerbs=True)
    for x in (-323,-252,-153,-118):
        zebra(s,x,stop=1 if x in (-252,-118) else -1)
    for i in range(21):
        u=-148.716+i*.948
        line(s,(u,-.012,75.503),(u-.41,-.012,79.681),.416)
def courtyard(s):
    # Looking south: west is to the driver's right.
    s.poly([(-301,49),(-140,49),(0,51),(82,52),(166,54),(322,59),(324,103),(217,104),(216,244),(178,300),(-310,300),(-310,103)],-.038,'yard','ffffff','pave')
    s.poly([(85,52),(101,51.5),(101,302),(85,302)],0,'yard','ffffff','pave')
    s.poly([(100.8,224),(172.5,224),(172.5,284.5),(100.8,284.5)],-.007,'yard','ffffff','pave')
    for d in [86.55,99.3]:
        line(s,(d,0,96),(d,0,233),.13)
    # Separate portable tall rail and central low inverted-U barrier. Visible feet: 128,139,150 s.
    x=99.4
    for i in range(99,223,3):
        if 152<i<158 or 166<i<172:continue
        for h in (.16,.996):s.box(x,h,i,.038,.042,3,'f3f0e9','painted',r=260)
        for j in range(16):
            s.post(x,.165,i-1.41+j*.185,.815,.014,'f8f8ef','painted',r=118)
        s.box(x,.499,i-1.5,.061,1.067,.065,'edece7','painted',r=240)
        s.box(x,.038,i-1.5,.368,.075,.333,'37373b','rubber',r=200)
        s.box(x,.106,i-1.5,.234,.084,.205,'38383a','rubber',r=136)
        s.blocker((x,.519,i),(.061,1.038,3),kind='fence')
    x=91.714
    for i in np.arange(94.19,176.,2.38):
        s.box(x,.038,i,.364,.076,.287,'34343a','rubber',r=206)
        s.box(x,.094,i,.211,.069,.192,'333433','rubber',r=152)
        s.post(x,0,i,.45,.025,'d5d1c1','painted',r=174)
        s.box(x,.092,i+1.19,.026,.034,2.38,'c6c5bd','painted',r=145)
        for j in range(9):
            a=i+.132+j*.264
            for d in [-1,1]:
                s.post(x,.094,a+d*.11,.21,.009,'f2f2e7','painted',r=93)
            for k in range(5):
                p=k*pi/5;q=(k+1)*pi/5
                s.beam((x,.304+.11*sin(p),a+.11*cos(p)),(x,.304+.11*sin(q),a+.11*cos(q)),.019,.021,'eaeae0','painted',r=81)
        s.blocker((x,.195,i+1.19),(.038,.39,2.38),kind='fence')
    for i in range(14):
        x=87.3+i*.875
        line(s,(x,0,86.2),(x,0,90.05),.446)
    # parking rows identified on the overhead crop, driving aisle at z246.6
    for z,ang in [(238,pi/2),(255.5,-pi/2),(261.2,pi/2),(275.3,-pi/2)]:
        for i in range(-13,6):
            x=150+2.85*i
            if i==5 or (z==238 and i>=1):continue
            for offset in [-1.425,1.425]:
                line(s,(x+offset,-.006,z-2.65),(x+offset,-.006,z+2.65),.108)
            if (z==255.5 and i==0) or (z==261.2 and i in [-11,-6,-3,2]) or (z==275.3 and i in [0,1,-4]):continue
            s.drivers.append([x+R.uniform(-.11,.11),-.007,z+R.uniform(-.13,.13),ang+R.uniform(-.032,.032),'training' if (i+int(z))%4 else 'white'])
    for i in range(10):
        for z in [101,115]:
            x=105+i*2.88
            s.drivers.append([x,-.038,z,(pi/2 if z==101 else -pi/2)+R.uniform(-.06,.06),'white'])
    for i in range(25):
        x=127+i*6.23
        s.drivers.append([x,service(x,21.45),mid(x)+21.40,heading(x),R.choice(['black','white','silver','white'])])
    for z in [243.21,250.]:
        for j in range(6):
            x=104+j*2.94
            s.post(x,0,z,.47,.196,'b74422','painted','bollard',200)
            for y in [.14,.33]:s.post(x,y,z,.064,.201,'ede5d0','painted',r=180)
    for z in [242.,252.]:
        for i in range(3):
            x=97+i*2.6
            if z<250 and x<99:continue
            s.post(x,0,z,.37,.09,'be4519','painted','bollard',130)
            s.box(x,.019,z,.29,.044,.29,'383832','rubber',r=110)
            s.post(x,.22,z,.085,.095,'ede8d6',r=110)
    # The car visible at 382 and final sector are on the service side, beyond the planted strip.
    for x in [1896,1904,1912,2022,2030]:
        if x<1920 or x>2018:s.drivers.append([*road(x,-21.49),heading(x)+pi,'training'])
def roads(s):
    pool(s);corners(s);courtyard(s)


