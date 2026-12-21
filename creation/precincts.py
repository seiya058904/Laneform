"""Adjacent school precincts and remote built skyline. Real plan with inferred elevations.
No aerial pixels, personal plates or faces are used in the meshes.
"""
from geobase import ways
from mesh import *
from math import *
from architecture import Wall,block,rooftop,METAL
from campus import fence,planter,cabin,bin_unit
from street import line,branch,islands
from shapely.geometry import Polygon,Point
from shapely.geometry.polygon import orient
import csv,random
R=random.Random(221788)
def shell(s,p,h,col='bbbeb9',roof='92918c',base=-1.44,style='render',limit=1550,closed=True,cap=True):
    """One concave shell for a complete footprint including returns and parapet thickness."""
    x,z=p.centroid.coords[0]
    key='solid' if closed else ''
    p=orient(p,sign=-1)
    s.poly(p,h,style,roof,key,r=limit)
    faces=[]
    edges=list(p.exterior.coords)
    m=s.mesh(style,x,z,key,limit)
    for a,b in zip(edges,edges[1:]):
        wall=Wall(s,a,b)
        L=wall.length
        if L<.04:continue
        m.quad(wall.p(0,base),wall.p(L,base),wall.p(L,h),wall.p(0,h),mul(col,R.uniform(.875,1.028)),side=wall.normal)
        if cap:
            wall.box(L*.5,h+.185,-.083,L+.064,.38,.253,col,style,r=920)
            wall.box(L*.5,h+.383,-.083,L+.134,.062,.322,'999f9d','steel',r=650)
            if base<0:wall.box(.5*L,.287,.003,L,.743,.094,'918f88','precast',r=625)
        faces.append(wall)
    return faces
def daylight_roof(s,p,h):
    x0,z0,x1,z1=p.bounds
    for x in np.arange(x0+5,x1-3,12.473):
        for z in np.arange(z0+3.5,z1-3.3,7.127):
            if not p.contains(Point(x,z).buffer(3.778)):continue
            if R.random()<.194:
                rooftop(s,x,z,h,R.uniform(.785,1.468));continue
            s.box(x,h+.241,z,7.799,.477,3.737,'868989','precast',r=1010)
            s.box(x,h+.507,z,7.667,.07,3.587,'72808b','window',r=1023)
            for i in range(-3,4):s.box(x+i*1.018,h+.567,z,.082,.052,3.661,'b0b8b6','zinc',r=507)
def school_faces(s,w,h,tone,bg):
    p=Polygon(w.pts).buffer(0)
    front=shell(s,p,h,'a5aeaf')
    daylight_roof(s,p,h)
    for wall in front:
        W=wall.length
        if W<3.:continue
        wall.box(W/2,h-.187,.105,W+.039,.607,.298,'bcc3c4','panel')
        # South and east elevation, glass recesses & fins on the gate approach.
        if wall.normal[2]<-.86 or (wall.normal[0]<-.77 and wall.a[0]<-97.):
            solar=w.id in [241804136,241804135,1157189885]
            bays=max(1,round(W/(5.33 if solar else 4.29)))
            wall.curtain(.06,W-.06,.289,h-.49,bg,rows=4,bays=bays*3)
            ww=W/bays
            for j in range(bays):
                a=(j+.5)*ww
                wall.box(j*ww+.119,h*.49,.294,.292,h*.996,.687,tone,'panel',block='solid')
                wall.box(a,h-.597,.476,ww-.043,.239,1.167,tone,'steel',r=940)
                if j%3==1 or w.id==241804136:
                    u=ww*.563
                    for d in [-1,1]:wall.box(a+d*u*.5,h*.399,.404,.384,.799*h,.87,tone,'panel',r=688,block='solid')
                    wall.box(a,h*.774,.402,u,.421,.88,tone,'panel',r=760)
                    wall.box(a,h*.61,.682,u,.231,1.39,tone,'panel',r=735)
                if j==bays//2 and W>12:
                    wall.door(a,min(3.08,ww*.459),3.73,.137)
                    wall.canopy(a,4.26,ww,1.931)
                if j%4==0:
                    wall.box(j*ww+.018,h+.226,.068,ww*.873,.147,1.007,'617381','steel',r=671)
            if w.id==241804136 and wall.normal[2]<-.8:
                wall.surface(W*.46,5.224,12.96,1.07,1.517,'sign_gate_office','ffffff',r=700)
            if w.id==1157189872 and wall.normal[2]<-.8:
                wall.surface(W*.5,h-1.46,11.47,1.15,1.15,'sign_gate_wait','ffffff',r=676)
        else:
            wall.cassette(.013,W-.013,.469,h-.434,tone,w=4.17,h=1.64)
            n=max(1,round(W/4.019));L=W/n
            for j in range(n):
                u=(j+.5)*L
                if j==n//2 and n>=4:
                    wall.door(u,2.744,3.125,.173)
                    wall.canopy(u,3.49,L-.02,1.292)
                    continue
                if L<2.12:continue
                for y in [2.253,5.862] if h>7.1 else [3.478]:
                    wall.window(u,y,min(2.738,L*.72),1.866,.129,bg,'b7c0c3',split=2,r=539,shadow=False)
                if j%6==0 and n>5:
                    wall.air(u+.768,3.961,.354)
                    s.post(*wall.p(j*L+.29,.075,.251),h-.237,.072,'818785','steel')
def flags(s):
    for j,col in enumerate(['cca344','af1c23','25417b']):
        x=-135.77-3.264*j
        z=125.853
        h=16.67 if j==1 else 15.531
        s.post(x,0,z,h,.082,'b7b4ae','zinc','solid')
        s.post(x,-.04,z,.861,.255,'8f8475','precast')
        s.disk((x,h+.04,z),.194,.121,'b6924e')
        # Thin double-sided cloth with folded trailing edge.
        m=s.mesh('fabric_flag',x,z,range_m=803)
        rows=[]
        for v in np.linspace(0,1,8):
            rows.append([(x+2.85*u,h-.09-1.88*v-.591*u+.071*sin(15*u+.62*v)*u,z+u*(-1.166+.29*cos(u*14+.63*v))) for u in np.linspace(0,1,24)])
        m.skin(rows,col)
        if j==1:
            for i,(u,v,r) in enumerate([(.163,.251,.273),(.322,.098,.084),(.388,.192,.083),(.39,.327,.083),(.327,.419,.083)]):
                for a in [-.017,.017]:
                    pts=[]
                    for k in range(10):
                        t=k*pi/5+pi/2
                        d=r if not k%2 else .39*r
                        q=u+d*cos(t)/2.85;y=v-d*sin(t)/1.88
                        pts.append((x+2.85*q,h-.09-1.88*y-.591*q+.071*sin(15*q+.62*y)*q,z+q*(-1.166+.29*cos(q*14+.63*y))+a))
                    p=(x+2.85*u,h-.09-1.88*v-.591*u,z+u*(-1.166+.29*cos(u*14+.63*v))+a)
                    for k in range(10):m.face([p,pts[k-1],pts[k]],'efa931')
def original_gate(s):
    # Name pier and complementary fluted pier: proportions estimated from public gate photos.
    y=9.253
    for x,sign in [(-125.53,-1),(-151.68,1)]:
        m=s.mesh('render',x,94.1,'solid',1280)
        def point(h,d):
            return (x+sign*(2.982-.148*h),h,94.25+d)
        for r in [-2.881,2.881]:
            m.quad((x-sign*2.183,-.081,94.25+r),point(-.081,r),point(15.96,r),(x-sign*2.183,15.96,94.25+r),'d1d4d4',side=(0,0,r))
        m.quad(point(-.084,-2.881),point(-.084,2.881),point(15.96,2.881),point(15.96,-2.881),'aeafaf',side=(sign,0,0))
        s.box(x-sign*.724,7.925,94.238,2.897,16.076,5.758,'c5c7c5','panel',block='solid')
        if sign>0:
            w=Wall(s,(-149.512,91.321),(-153.833,91.321))
            w.surface(2.159,7.853,2.315,6.137,0,'sign_gate','ffffff',r=750)
            for idx in range(10):
                h=.652+1.513*idx
                s.box(x+1.436-.072*h,h,91.346,3.057-.148*h,.023,.024,'828e94','steel',r=469)
            for j in range(5):
                s.box(x+2.094-(j%4)*.941,3.929-(j//4)*.881,91.299,.814,.533,.12,'bf9444','zinc')
        else:
            for k in range(4):
                s.box(x+1.441-k*1.013,7.436,91.361,.679,14.924,.626,'d3d6d6','panel',block='solid')
            for k in range(3):
                s.box(x+.987-k*1.013,7.287,91.537,.491,14.547,.42,'424d60','window')
    for dy in [0,1.49]:
        for offset in [-1.471,1.471]:
            s.box(-138.686,y+dy,94.+offset,24.787,.63,.863,'bdc2c3','panel',block='solid',r=1130)
    for i in range(19):
        X=-149.74+1.275*i
        s.beam((X,y+1.718,92.422),(X,y+1.718,95.786),.195,.224,'818783','steel')
        s.beam((X,y+1.796,92.599),(X-.076,y+3.053,94.556),.106,.108,'838b8e','steel')
        s.beam((X,y+1.796,95.798),(X-.076,y+3.053,94.556),.104,.114,'828991','steel')
    for x,d in [(-123.689,-1.),(-149.091,1.)]:
        for i in range(13):
            X=x+d*.317*i
            s.post(X,0,94.137,1.518,.028,'a3a093','steel',r=361)
            s.beam((X,.183,93.896),(X+d*.315,1.359,93.896),.021,.021,'a3a493','steel',r=318)
            s.beam((X,1.359,93.891),(X+d*.315,.183,93.891),.02,.021,'a3a393','steel',r=318)
        s.blocker((x+d*1.914,.737,94.03),(4.24,1.437,.612),kind='fence')
    for X in [-123.418,-154.27]:
        cabin(s,X,80.535,'a5a798')
        s.box(X,2.069,80.537,2.084,.069,2.303,'9e3525','enamel')
        bin_unit(s,X+1.311,79.85)
    islands(s,Point(-139.183,125.92).buffer(4.63),lambda x,z:-.014,'lawn',rounded=0.)
    flags(s)
    for i in range(15):
        a=i*tau/15
        planter(s,-139.12+3.63*cos(a),125.97+3.63*sin(a),1.252,1.214,.197,.411)
    for z in [193.25,258.24,333.94]:
        for i in range(22):
            x=-149.8+i*.951
            line(s,(x,-.014,z-1.727),(x,-.014,z+1.727),.43)
    for i in range(33):
        x=-107.39+3.059*i
        for z in [71.,82.57]:
            line(s,(x,-.038,z-2.944),(x,-.038,z+2.944),.092)
            if R.random()<.49 and x>-99:s.drivers.append([x+1.512,-.038,z,pi/2*(1 if z==71 else -1),'white' if i%3 else 'black'])
def campus_east(s):
    original_gate(s)
    for x0,x1,z0,z1 in [(-111.769,-41.178,126.225,133.634),(-101.,-41.38,178.927,188.438),(-86.827,-68,231.629,240.)]:
        islands(s,[(x0,z0),(x1,z0),(x1,z1),(x0,z1)],lambda x,z:-.038,'lawn',rounded=1.46)
        for x in np.arange(x0+3,x1-2,6.34):
            s.plants.append(['tree',x,.071,(z0+z1)/2,R.uniform(4.176,7.721),'plane'])
    for x in [-1.93,15.469]:
        for z in np.arange(87,270,9.72):
            if abs(z-224)<14 or 136<z<195 and x<0:continue
            s.plants.append(['tree',x,-.038,z,R.uniform(6.29,8.842),'poplar'])
    for Z in [183.47,203.89,224.29,244.74]:
        # South-facing parallel carports north of the shuttle depot.
        x0,x1=-274.25,-160.65
        if Z>220:x0-=12.761
        for dx in np.arange(x1,x0,-6.73):
            for side in [-1,1]:
                s.post(dx,-.047,Z+side*5.46,4.56,.106,'999fa4','zinc','solid',r=480)
                s.beam((dx,3.18,Z+side*5.46),(dx,4.407,Z+side*3.218),.112,.136,'c2c8c6','steel',r=691)
                s.box(dx,4.653,Z+side*3.73,.128,.221,7.55,'c5c5c8','steel',roll=.114*side)
        for j in [-1,1]:
            s.box((x0+x1)/2,4.881,Z+j*3.994,x1-x0+2,.121,8.08,'4c6370','window',roll=j*.113,r=1150)
            for i in range(7):s.box((x0+x1)/2,5.289-i*.131,Z+j*(.064+i*1.167),x1-x0+2,.042,.043,'838b8c','steel',r=660)
            for x in np.arange(x0,x1,2.26):s.box(x,4.958,Z+j*4.076,.038,.043,8.02,'7a8484','steel',roll=j*.113,r=480)
    for j in range(22):
        x=-164.184-j*4.597
        s.post(x,-.046,162.941,4.167,.091,'9e9d9b','steel','solid')
        line(s,(x,-.038,151.3),(x,-.038,161.93),.112)
    s.box(-212.243,4.245,162.942,101.031,.221,5.935,'d7d6ca','precast',r=924)
    Wall(s,(-174.741,159.645),(-205.839,159.645)).surface(15.67,3.726,13.293,1.207,.047,'sign_gate_station','ffffff',r=744)
    fence(s,(-152.88,59.113),(-275.46,56.871),1.637,tone='8f9590')
    for z in np.arange(58.39,385,8.145):
        x=-279.14-(z-60.)*.315
        s.plants.append(['tree',x,-.062,z,R.uniform(7.2,11.823),'poplar'])


def stock(s,p,h,x,z,style,steel=False):
    # Mid-distance OSM structures. Whole perimeter, floor ledges and recessed strips.
    color=R.choice(('bab9b3','bcc0bd','d0c6b4','afa7a1','9d9f9d'))
    walls=shell(s,p,h,color,'9a9588',closed=True,cap=style==1)
    for w in walls:
        if w.length<4.282:continue
        W=w.length
        floors=max(1,round(h/3.48))
        if style==1:
            if h<6.23:floors=1
            span=W/max(1,round(W/(4.816 if h<8.2 else 3.873)))
            for i in range(round(W/span)):
                u=(i+.5)*span
                for j in range(floors):
                    if j==0 and (i==0 or (i%7==0 and steel)) and span>=3.2:
                        if steel:
                            w.box(u,2.156,.06,span*.822,4.292,.114,'50616a','panel')
                            for k in range(13):w.box(u,.32+.307*k,.127,span*.771,.281,.072,'848987','steel',r=218)
                        else:w.door(u,min(2.415,span-.27),h=2.593)
                    else:
                        yc=(j+.58)*h/floors
                        if j==0 and steel:yc=h*.719
                        w.window(u,yc,span*R.uniform(.56,.666),min(1.82,h/floors*.433),.054,'43606a' if steel else '3d515a',r=425,shadow=False)
                if (i+1)%7==0:
                    s.post(*w.p(u-.479*span,0,.108),h,.072,'a7aaa6','steel')
            if not steel and W>14.43:w.air(4.384,3.021)
        else:
            # Building shader generates the window rhythm from preserved facade metres.
            if W>5.62 and h>3.72:
                k='distantwall'
                w.surface(.5*W,h*.483,W-.086,h*.96,.063,k,color,[(0,floors),(W/3.21,floors),(W/3.21,0),(0,0)],r=1567)
        if style==1 or W>24:
            w.box(.5*W,h+.124,-.056,W+.225,.319,.318,'979890','render',r=1160)
    if style==1:
        x0,z0,x1,z1=p.bounds
        for j in range(2 if p.area<830 else 7):
            X=R.uniform(x0,x1);Z=R.uniform(z0,z1)
            if p.contains(Point(X,Z).buffer(2.233)):rooftop(s,X,Z,h,.83)
def precincts(s):
    db=[]
    campus_east(s)
    known={241804135:8.745,241804136:9.016,241804137:8.453,1157189885:9.91,1157189872:7.923}
    local={1157189888:'testing',1157346624:'hall',1157189886:'guard annex',1157189887:'guard annex'}
    heights={1164204036:5.37,1164204037:4.66,1157349806:6.32,1157189910:6.745,1243596560:6.973,1243596561:9.73,1172687721:9.49,1172687717:8.39}
    for w in ways(-1390,-1260,3340,1440):
        if 'building' not in w.tags or w.pts[0]!=w.pts[-1]:continue
        p=Polygon(w.pts).buffer(0)
        if p.is_empty or p.area<23. or p.geom_type!='Polygon':continue
        x,z=p.centroid.coords[0]
        if w.id in local:
            db.append((w.id,w.date,w.tags.get('name',''),round(x,2),round(z,2),'see campus.py',local[w.id],'video + plan adjustments'))
            continue
        if x<-1353 or x>3300 or abs(z)>1450:continue
        if w.id in known:
            h=known[w.id]
            school_faces(s,w,h,'c0c6c7','34576d')
            feature='school'
        else:
            distance=hypot(max(-x,0.,x-2218),max(-z-124,0,z-288))
            h=heights.get(w.id,R.uniform(4.471,10.416))
            if w.tags.get('building') in ('apartments','residential') or (-1425<x<-737 and -1048<z<324 and 316<p.area<1800):
                h=3.032*R.choice([9,12,15,16,18,21,23])+1.832
            if 'building:levels' in w.tags:h=float(w.tags['building:levels'])*3.269
            if 'height' in w.tags:
                try:h=float(w.tags['height'].split()[0])
                except ValueError:pass
            style=1 if distance<339 else 2
            stock(s,p,h,x,z,style,steel=bool(-325<z<-42 or x>320.))
            feature='yard' if style==1 else 'backdrop'
        db.append((w.id,w.date,w.tags.get('name',''),round(x,2),round(z,2),round(h,2),feature,'OSM plan, inferred height' if not set(['height','building:levels'])&w.tags.keys() else 'OSM level or height'))
    with open('report/footprints.csv','w',encoding='utf-8-sig',newline='') as f:
        writer=csv.writer(f)
        writer.writerow(('OSM way','edit date','name','x','z','height','type','confidence'))
        writer.writerows(db)
    horizon_skyline(s)
    print('OSM buildings',len(db))


def _skyline_block(s, cx, cz, w, d, h, col, roof_col='848786', yaw=0.0):
    """Lightweight artistic suburban Beijing skyline massing (zero collision, distantwall facade)."""
    hw, hd = w * 0.5, d * 0.5
    c0, s0 = cos(yaw), sin(yaw)
    pts = []
    for dx, dz in [(-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)]:
        pts.append((cx + dx * c0 - dz * s0, cz + dx * s0 + dz * c0))
    p = Polygon(pts)
    walls = shell(s, p, h, col, roof_col, base=-1.2, style='render', limit=1900, closed=False, cap=False)
    floors = max(2, round(h / 3.35))
    for wl in walls:
        W = wl.length
        if W > 5.0 and h > 4.0:
            wl.surface(0.5 * W, h * 0.49, W - 0.12, h * 0.94, 0.08, 'distantwall', col,
                       [(0, floors), (W / 3.4, floors), (W / 3.4, 0), (0, 0)], r=1900)
    # Subtle rooftop elevator core / mechanical penthouse for believable silhouette
    if h >= 18.0:
        cw, cd = min(10.0, w * 0.28), min(8.0, d * 0.36)
        s.box(cx, h + 1.9, cz, cw, 3.8, cd, mul(col, 0.92), 'render', yaw=yaw, r=1850)


def horizon_skyline(s):
    """Artistic Beijing Daxing urban-edge skyline completion outside the OSM-mapped corridor.
    Strictly clear of all roadways, rail lines, and driving school grounds (visual backdrop only).
    """
    hr = random.Random(50519)
    palettes = [
        ('a49c90', '77736c'), # Weathered warm Beijing sandstone residential
        ('979ea3', '6d7378'), # Cool slate-concrete apartment
        ('aa9382', '7a6b61'), # Muted terracotta-beige compound
        ('90979a', '686f73'), # Steel-grey suburban office / park
        ('aba496', '7d786e'), # Warm cream-grey stucco mid-rise
        ('899198', '62696f'), # Industrial business park
    ]
    # 1) North of Driving School Campus (closes the barren green horizon behind Main Menu & parking lot!)
    campus_north = [
        # Mid-distance suburban park & school auxiliary roofs (z=365..460)
        (45, 385, 52, 22, 11.5, 0.02), (125, 392, 60, 24, 14.0, 0.0), (215, 388, 54, 22, 12.5, -0.02),
        (305, 405, 68, 26, 15.5, 0.01), (-45, 410, 58, 24, 13.0, 0.03), (-145, 435, 64, 24, 16.0, 0.0),
        # Low-rise campus auxiliary & west park pavilions filling the open field west of parking lot (x=250..460, z=175..320)
        (265, 225, 42, 26, 8.2, 0.0), (345, 215, 48, 24, 9.5, 0.02), (295, 285, 54, 22, 10.5, 0.0),
        (385, 290, 46, 26, 11.0, -0.02), (455, 240, 52, 28, 12.0, 0.0),
        # Residential high-rise compound behind campus (z=480..760)
        (-190, 560, 56, 18, 42.0, 0.02), (-90, 540, 52, 18, 36.0, 0.01), (10, 555, 58, 18, 48.0, 0.0),
        (105, 535, 50, 18, 39.0, 0.0), (195, 560, 56, 18, 45.0, -0.02), (290, 545, 54, 18, 36.0, 0.01),
        (395, 575, 60, 18, 51.0, 0.0), (505, 550, 52, 18, 42.0, -0.01),
        (-120, 685, 64, 20, 54.0, 0.01), (45, 695, 60, 20, 48.0, 0.0), (180, 680, 58, 20, 57.0, 0.0),
        (325, 700, 62, 20, 45.0, -0.01), (470, 690, 56, 20, 51.0, 0.0),
    ]
    # 2) West & South-West of Luqiu Rd U-Turn (closes 10_uturn_horizon.jpg completely!)
    uturn_west = [
        # West of Luqiu Rd (x=2295..2680, z=-380..120)
        (2315, -245, 44, 26, 14.5, -0.20), (2330, -170, 48, 24, 16.5, -0.20),
        (2345, -88, 52, 24, 18.0, -0.20), (2365, -8, 46, 26, 15.0, -0.20),
        (2385, 75, 54, 24, 19.5, -0.20), (2425, -310, 58, 22, 34.0, -0.18),
        (2445, -215, 54, 20, 42.0, -0.18), (2460, -125, 60, 20, 38.0, -0.18),
        (2475, -35, 52, 20, 46.0, -0.18), (2495, 58, 56, 20, 36.0, -0.18),
        (2575, -275, 64, 22, 52.0, -0.15), (2595, -165, 58, 22, 48.0, -0.15),
        (2610, -55, 62, 22, 56.0, -0.15), (2635, 65, 56, 22, 44.0, -0.15),
        # South-East / South-West behind the Luqiu U-turn loop (x=1760..2220, z=-250..-460)
        (2165, -275, 48, 24, 13.5, -0.08), (2085, -285, 56, 26, 16.0, -0.08),
        (1990, -295, 52, 24, 14.0, -0.08), (1895, -285, 60, 26, 17.5, -0.08),
        (2135, -385, 58, 20, 39.0, -0.08), (2025, -395, 54, 20, 45.0, -0.08),
        (1915, -380, 60, 20, 36.0, -0.08), (1805, -390, 56, 20, 48.0, -0.08),
    ]
    # 3) South flank along Jinxing West Rd (closes empty south vista from gate, main road, crossings)
    south_corridor = [
        (40, -145, 54, 24, 13.0, 0.02), (145, -152, 62, 26, 15.5, 0.0), (265, -158, 58, 24, 14.0, -0.04),
        (385, -172, 66, 26, 18.0, -0.06), (510, -195, 58, 24, 15.0, -0.08),
        (960, -235, 62, 26, 16.5, -0.08), (1085, -248, 56, 24, 14.5, -0.08),
        (1265, -255, 64, 26, 17.0, -0.08), (1415, -268, 58, 24, 15.5, -0.08),
        (1560, -275, 66, 28, 19.0, -0.08), (1695, -280, 54, 24, 16.0, -0.08),
        # Distant south residential towers
        (90, -295, 56, 20, 42.0, 0.0), (235, -310, 60, 20, 48.0, -0.05), (395, -330, 54, 20, 39.0, -0.06),
        (560, -355, 62, 20, 51.0, -0.08), (1020, -375, 58, 20, 45.0, -0.08),
        (1220, -390, 64, 20, 54.0, -0.08), (1430, -405, 56, 20, 42.0, -0.08),
        (1635, -415, 60, 20, 48.0, -0.08),
    ]
    # 4) North flank along Jinxing West Rd west of campus (x=370..2150, z=+110..+420)
    north_corridor = [
        (410, 175, 62, 26, 13.5, -0.06), (525, 195, 58, 24, 16.0, -0.08),
        (1060, 145, 60, 24, 14.5, -0.08), (1245, 135, 56, 24, 16.5, -0.08),
        (1425, 118, 64, 26, 18.0, -0.08), (1585, 102, 58, 24, 15.0, -0.08),
        (1725, 92, 52, 24, 14.0, -0.08), (1925, 86, 62, 26, 17.5, -0.08), (2065, 78, 56, 24, 15.5, -0.08),
        # Distant northern residential belt
        (450, 325, 58, 20, 45.0, -0.06), (620, 345, 56, 20, 39.0, -0.08),
        (1140, 290, 62, 20, 48.0, -0.08), (1360, 275, 58, 20, 42.0, -0.08),
        (1570, 255, 60, 20, 51.0, -0.08), (1790, 240, 56, 20, 45.0, -0.08),
        (2005, 225, 62, 20, 54.0, -0.08),
    ]
    all_specs = campus_north + uturn_west + south_corridor + north_corridor
    for cx, cz, w, d, h, yaw in all_specs:
        col, rcol = hr.choice(palettes)
        # Keep subtle natural height/color jitter
        col = mul(col, hr.uniform(0.92, 1.05))
        _skyline_block(s, cx, cz, w, d, h * hr.uniform(0.94, 1.06), col, rcol, yaw)
    print('Skyline backdrop buildings', len(all_specs))
