"""Summer planting. Use scan picks for the diagonal beds, video for clearance, height, density, colour.
Model families denote silhouettes only. No botanical inventory is available.
"""
from grade import *
from mesh import *
from math import atan,tan
from land import level
from branching import VARIANTS,SPECS
import random
R=random.Random(8028)
palette={'poplar':('5e7c44','5c723e','6c8046','51713c','4e6e3e'),'plane':('617d3d','6e8344','56773b','4d6d34'),
         'maple':('5b753b','617439','68853a','748140'),'plum':('653d3b','724048','5e353d','633236'),
         'pine':('2f4e3b','3b573e','456139'),'willow':('678644','6f8c40','587c46')}
def tree(s,x,y,z,h,kind,color=None,tilt=0.,thin=1.,var=None):
    idx=R.randrange(VARIANTS[kind]) if var is None else var
    hscale=h*.1
    if kind=='pine' and 99.7<x<101. and 151<z<166:thin=.578
    width=hscale*R.uniform(.826,1.118)*thin
    depth=width*R.uniform(.888,1.192)
    b=mat(R.uniform(0,pi*2),R.uniform(-.014,.014)+tilt,R.uniform(-.027,.021))
    pos=(x,y-.011,z)
    col=mul(color or R.choice(palette[kind]),R.uniform(.87,1.182))
    part=kind+str(idx)
    s.instance(part+'_canopy','canopy',pos,b,(width,hscale,depth),col,900)
    s.instance(part+'_bark','bark',pos,b,(width,hscale,depth),mul('fdf6ee',R.uniform(.77,1.01)),551)
    trunk=SPECS[kind].stem*(width+depth)*.5
    height=max(2.18,h*.519)
    s.blocker(add(pos,scale(b[1],height*.5-.036)),(trunk*2.03,height+.15,trunk*2.03),b,'wood','cylinder')
    if 0<h<8.5 and h*SPECS[kind].crown*.1<1.86:
        # First low fork on a compact tree. Upper foliage itself has no solid collider.
        s.blocker(add(pos,scale(b[1],max(1.298,h*SPECS[kind].crown*.1+.34))),(trunk*3.39,.637,trunk*3.39),b,'wood','cylinder')
def shrub(s,pos,width,depth,h,tone,yaw=0,form='clipped',dist=357):
    tag='buxus'+str(R.randrange(2)) if form=='clipped' else 'yew'
    b=mat(yaw+pi*R.randrange(2))
    s.instance(tag,'bush',pos,b,(width,h,depth),mul(tone,R.uniform(.877,1.164)),dist)
    s.instance('hedgewood','bark',pos,b,(width,h,depth),'e0d2b2',112)
def turf(s,pos,sz=.994,tone='bac175'):
    s.instance('meadow','tuft',pos,mat(R.uniform(0,6.28)),(sz,sz*R.uniform(.57,1.088),sz),mul(tone,R.uniform(.84,1.16)),82)
def boulevard(s):
    # Central ligustrum wall with irregular growth. Keep the human-scale breaks in street.py.
    for v in range(5):shrub(s,road(2191.87+v*1.04,0.,.122),1.32,2.233,.617,"92a351",form="round")
    for a,b,H in [(-575,-157,1.55),(-117,523,1.596),(1033,1129,1.171),(1374,2168,1.699)]:
        n=round((b-a)/1.83);w=(b-a)/n
        for j in range(n):
            x=a+w*(j+.5)
            if -329<x<-245:continue
            end=1.-.36*(1.-window(a+4,b-5,x,4.2))
            h=H*(.989+.034*sin(x*.194)+.047*cos(x*.072))*end
            shrub(s,road(x,-.052,.119),w*1.105,R.uniform(2.035,2.337),h*R.uniform(.938,1.028),R.choice(['758443','597439','6b7737','5c713c','58713e']),heading(x),dist=691)
            if R.random()<.36:
                shrub(s,road(x,R.uniform(-.68,.68),.139),1.642,1.131,h*R.uniform(1.,1.13),'769444',heading(x),'round',291)
            for side in [-1,1]:
                for i in range(2):
                    v=x+R.uniform(-.826,.847)
                    turf(s,road(v,side*R.uniform(.91,1.208),.124),R.uniform(.43,.738),'979653' if R.random()<.72 else 'c1a865')
    # Evergreens in angled sweeps. Shade from the avenue obscures the opposite verge in some tiles.
    segments=[]
    with open('studies/hedges.csv') as f:
        for item in csv.DictReader(f):
            a,b,side,d,g,area=map(float,item.values())
            if area<22 or a>2091 or 520<a<1045:continue
            if a<138 or side<0 and 1760<a<1794:continue
            segments.append((a,b,int(side),1 if g>0 else -1))
    for a in [-558,-114]:
        for i in range(13 if a==-558 else 7):
            for side in [-1,1]:
                x=a+31.6*i+4
                segments.append((x,x+17,side,side*(-1)**i))
    segments.extend([(125,135,1,1),(395,415,1,-1),(483,503,1,1),(1043,1063,1,-1),(1050,1070,-1,-1),(1441,1459,1,-1),(1842,1858,1,1)])
    for a,b in [(110,385),(451,517),(1516,1644),(1685,1860),(1950,1982)]:
        for i,x in enumerate(np.arange(a,b-16.,31.71)):
            segments.append((x,x+18.76,-1,(-1)**i))
    for a,b,side,sign in segments:
        a+=.895;b-=.795
        n=round((b-a)/1.438)
        H=R.uniform(.654,.92)
        for j in range(n):
            u=(j+.5)/n
            x=a+(b-a)*u
            if -329<x<-245 or x>100 and x<120 or 1600<x<1615 and side>0:continue
            d=side*(14.979+sign*1.095*sin(pi*(u-.5)))
            theta=atan(tan(heading(x))+side*sign*3.44*cos(pi*(u-.5))/(b-a))
            shrub(s,road(x,d,.119),(b-a)/n*1.176,2.011,H*R.uniform(.912,1.051),R.choice(['5f7839','597039','527343']),theta)
        if a>113 and not 1762<a<1788:
            x=a-1.49 if sign>0 else b+1.683
            for j in range(3):
                t=x+(j-1)*.994
                if 1649<t<1678 and side<0 or 1589<t<1619 and side>0 or 423<t<480 or t>2070 or 1326<t<1377:continue
                shrub(s,road(t,side*14.054,.135),1.363,1.417,.624+(.161 if j==1 else 0),'cee338' if side==1 and (t<360 or t>1160) else 'a6b845',heading(x),'round')
    for side in [-1,1]:
        for a,b in [(-420,-161),(-113,390),(483,518),(1037,1080),(1218,1322),(1383,1584),(1621,1866),(1913,2058)]:
            for x in np.arange(a,b,1.231):
                if -329<x<-245 or 96<x<125 and side==1 or 1648<x<1681 and side==-1:continue
                for i in range(3):
                    turf(s,road(x+R.random(),side*R.uniform(13.011,16.974),.119),R.uniform(.562,.951))
    for x,z in [(1173,-69),(1166,-69),(1178,-67)]:
        for i in range(6):
            shrub(s,(x+2.18*cos(i*pi/3),.255,z+1.72*sin(i*pi/3)),2.435,2.127,.695,'6a9132',form='round')
    for x,z in [(2179,-146),(2187,-148),(2191,-149),(2194,-98)]:
        shrub(s,(x,.1,z),2.067,1.765,.674,'a9bd38',form='round')
def avenues(s):
    # Squares at the inner edge of the pavement. Lower crowns west of the signal.
    for side in (1,-1):
        for a,b in [(-496,-164),(-108,79),(110,516),(1032,1078),(1110,1124),(1218,1322),(1382,1659),(1677,1757),(1787,2139)]:
            for x in np.arange(a+1.69,b,7.93):
                x+=R.uniform(-.53,.49)
                if -329<x<-245:continue
                if side>0 and (418<x<464 or 1081<x<1208 or 1753<x<1791 or 2084<x<2126):continue
                if side<0 and (395<x<437 or 1654<x<1675):continue
                if side>0 and 80<x<155:continue
                if x>1300 and side>0 and R.random()<.18:continue
                h=R.uniform(7.565,11.58) if x<1033 else R.uniform(6.21,9.082)
                if side==-1 and x<461:h*=.789
                d=side*(25.558+R.uniform(-.077,.075))
                p=road(x,d,.137)
                tree(s,*p,h,'plane' if x<1150 or side==-1 else 'maple',thin=R.uniform(.739,.924))
                s.box(*p,1.257,.018,1.183,'645540','plain',heading(x),r=135)
                for i in (-.595,.595):
                    s.beam(road(x-.626,d+i,.148),road(x+.626,d+i,.148),.079,.052,'a99e8a','kerb',r=115)
                    s.beam(road(x+i,d-.619,.148),road(x+i,d+.619,.148),.079,.049,'a99e8a','kerb',r=115)
                for k in range(5):
                    turf(s,road(x+R.uniform(-.381,.436),d+R.uniform(-.452,.423),.149),R.uniform(.51,1.071))
        for a,b in [(-469,-161),(-111,535),(536,901),(902,1081),(1110,1135),(1208,1324),(1388,1649),(1681,1756),(1785,2171)]:
            for x in np.arange(a,b,6.189):
                if side==1 and (a<100 or 1085<x<1210 or x>2140) or side<0 and 1649<x<1678:continue
                d=side*R.uniform(28.7,30.271)
                z=mid(x)+d
                if -352<x<-241 or 693.<x-.94*z<847. or (side>0 and 780<x<926):continue
                if abs(x-1167)<20 or side==-1 and (811<x<1039):continue
                if x>1150 and R.random()<.152:continue
                y=level(x,z)
                h=R.uniform(3.48,5.236)
                if 526<x<1026:
                    h=R.uniform(6.16,10.871)
                    tree(s,x,y,z,h,'plane' if side==1 else 'poplar')
                else:
                    tree(s,x,y,z,h,'plum' if R.random()<.618 else 'maple',thin=.816)
                for v in [-1,0,1]:
                    s0=x+v*1.971
                    z0=mid(s0)+side*28.413
                    shrub(s,(s0,level(s0,z0)-.024,z0),2.349,1.463,R.uniform(.82,1.124),'768c3b' if x<1051 or (int(x/56))%2 else 'a2ab39',heading(s0),dist=257)
    for x in np.arange(72.,60.,-3.523):
        tree(s,x,0.,60.3,5.321,'plum')
    for x in (107,117,124,131,140,147):
        tree(s,x,-.044,62.48,4.728+R.random(),'maple')
def shelterbelts(s):
    def row(x0,x1,d,h,kind='pine',spacing=4.3,thin=.851,skip=.13):
        for x in np.arange(x0,x1,spacing):
            if R.random()<skip:continue
            z=mid(x)+d+R.uniform(-.677,.749)
            if -350<x<-235 or 681.<x-.94*z<852.:continue
            tree(s,x,level(x,z),z,h*R.uniform(.751,1.214),kind,thin=thin,var=0 if abs(d)>102 else None)
    for a,b in [(-240,-191),(-121,-97),(-67,-36),(27,68),(155,198),(238,259),(304,345),(450,490)]:
        for d in (-33,-36):row(a,b,d,5.73,'pine',3.99,.831,.072)
    for a,b in [(152,190),(262,413),(417,645),(876,1068),(1107,1129),(1240,1280),(1430,1520),(1619,1681),(1831,1864),(1937,1998),(2128,2167)]:
        for d in (34.,38.55):
            if a==152:continue
            row(a,b,d,R.uniform(6.384,9.541),'pine')
    for a,b in [(116,530),(920,1123),(1430,1633),(1684,2095),(2100,2165)]:
        row(a,b,-29.981,10.71,'poplar',7.813,.795,.136)
    for a,b in [(350,641),(1170,1580),(1691,1760),(1797,2166)]:
        row(a,b,32.874,9.96,'poplar',8.103,.89,.165)
    for a,b in [(1038,1128),(1217,1390),(1744,1788),(1864,1923),(1974,2150)]:
        for d in [-34,-39]:row(a,b,d,R.uniform(5.015,9.521),'pine')
    # Dense grove at the second crossing. The western edge steps back beside the right of way.
    for j,z in enumerate(np.arange(-12.,57.,5.68)):
        for x in np.arange(1267+z*.26,1371+z*.18,5.836):
            if 1299<x<1315 and z<28 or z<26 and 1344<x<1358:continue
            if R.random()<.14:continue
            tree(s,x,level(x,z),z,R.uniform(6.217,10.381),'pine' if j%5 else 'poplar',thin=.975,var=0)
    for a,b in [(2269,2590),(2613,2840)]:
        for side in [-1,1]:
            row(a,b,8*side,R.uniform(7.1,9.41),'poplar',7.68,.83,.21)
            row(a,b,18*side,7.64,'pine',5.93,.87,.34)
def plant(s):
    for kind,x,y,z,*p in s.plants:
        if kind=='tree':tree(s,x,y,z,*p)
        elif kind=='hedge':
            width,depth,height,angle,typ=p
            n=max(1,round(width/1.335));m=max(1,round(depth/1.336))
            for i in range(n):
                for j in range(m):
                    c=(x+((i+.5)/n-.5)*width,y-.021,z+((j+.5)/m-.5)*depth)
                    shrub(s,c,width/n*1.016,depth/m*1.018,height*R.uniform(.929,1.046),'769738',angle)
    boulevard(s)
    avenues(s)
    shelterbelts(s)
    horizon_groves(s)

def horizon_groves(s):
    """Multi-layered windbreak treelines and horizon woodland closing empty green planes
    (Luqiu U-turn, campus north backdrop, railway trench embankments, and road flanks)."""
    gr = random.Random(50588)
    # 1) Dense layered Luqiu Rd U-turn backdrop (matches evidence/362.jpg dense summer treeline!)
    # Clear of return carriageway (z > -150) and Luqiu Rd (x in 2205..2248)
    for z in np.arange(-245.0, -162.0, 9.5):
        for x0 in (2120.0, 2144.0, 2168.0, 2188.0):
            x = x0 + gr.uniform(-4.5, 4.5)
            zz = float(z) + gr.uniform(-3.0, 3.0)
            kind = gr.choice(['poplar', 'poplar', 'willow', 'pine'])
            tree(s, x, level(x, zz), zz, gr.uniform(9.5, 14.8), kind, thin=gr.uniform(0.84, 1.08), var=0)
            if x0 >= 2168.0 and gr.random() < 0.65:
                shrub(s, (x + 2.5, level(x + 2.5, zz), zz), 2.8, 2.2, gr.uniform(0.9, 1.5),
                      gr.choice(['536b34', '4d6535', '60783c']), gr.uniform(0, 3.14), 'round', 420)
    # West side of Luqiu Rd facing the driver at U-turn approach (x=2252..2305, z=-255..65)
    for z in np.arange(-250.0, 60.0, 10.5):
        bx_luq = 2226.0 + 0.207 * (z + 128.0)
        for off in (22.0, 36.0, 52.0):
            x = bx_luq + off + gr.uniform(-3.5, 3.5)
            zz = float(z) + gr.uniform(-3.2, 3.2)
            # Keep western continuation lane clear near mid(x)
            if abs(zz - mid(x)) < 10.5:
                continue
            kind = gr.choice(['poplar', 'plane', 'pine', 'willow'])
            tree(s, x, level(x, zz), zz, gr.uniform(9.0, 14.5), kind, thin=gr.uniform(0.85, 1.12), var=0)

    # 2) Lush campus north backdrop behind parking lot (frames Main Menu & aerial vista!)
    for x in np.arange(35.0, 265.0, 9.0):
        for z0 in (289.0, 304.0, 322.0, 344.0):
            if 102.0 < x < 170.0 and z0 < 326.0:
                continue # already planted by campus.py
            xx = float(x) + gr.uniform(-3.2, 3.2)
            zz = z0 + gr.uniform(-3.5, 3.5)
            kind = gr.choice(['poplar', 'poplar', 'plane', 'pine'])
            tree(s, xx, level(xx, zz), zz, gr.uniform(9.5, 15.6), kind, thin=gr.uniform(0.82, 1.08), var=0)
    # Understory shrubs along campus north fence line (z=286..288)
    for x in np.arange(105.0, 182.0, 3.4):
        shrub(s, (float(x), -0.02, 287.2 + gr.uniform(-0.4, 0.4)), 3.2, 1.8, gr.uniform(0.95, 1.45),
              gr.choice(['506b34', '5a7339', '496335']), 0.0, 'round', 360)
    # Woodland park clusters west of campus yard (x=222..440, z=110..335) so aerial view has zero empty field
    for x in np.arange(228.0, 435.0, 18.0):
        for z in np.arange(115.0, 325.0, 22.0):
            # Keep space clear around auxiliary pavilions
            if (240.0 < x < 485.0 and 195.0 < z < 312.0) and gr.random() < 0.72:
                continue
            if gr.random() < 0.30:
                continue
            xx = float(x) + gr.uniform(-5.5, 5.5)
            zz = float(z) + gr.uniform(-6.0, 6.0)
            tree(s, xx, level(xx, zz), zz, gr.uniform(7.5, 13.2),
                 gr.choice(['poplar', 'plane', 'maple', 'pine']), thin=gr.uniform(0.84, 1.12), var=0)

    # 3) Lush embankment crowns rising above the railway bridge retaining walls (matches evidence/235.jpg!)
    for side in (-1, 1):
        for a, b in [(532.0, 692.0), (852.0, 1020.0)]:
            for x in np.arange(a, b, 8.5):
                for off in (33.5, 43.0):
                    xx = float(x) + gr.uniform(-2.5, 2.5)
                    zz = mid(xx) + side * (off + gr.uniform(-2.0, 2.0))
                    if 692.0 < xx - 0.94 * zz < 850.0:
                        continue
                    tree(s, xx, level(xx, zz), zz, gr.uniform(9.5, 14.5),
                         gr.choice(['poplar', 'plane', 'willow']), thin=gr.uniform(0.86, 1.12), var=0)

    # 4) Continuous south & north outer greenbelt clusters closing mid-distance road gaps
    for side in (-1, 1):
        for x in np.arange(-120.0, 2110.0, 22.0):
            if 510.0 < x < 1030.0:
                continue
            if side > 0 and -160.0 < x < 340.0:
                continue # campus zone
            if abs(x - 1167.0) < 38.0 or abs(x - 1775.0) < 28.0:
                continue # side roads
            for depth in (56.0, 82.0):
                if gr.random() < 0.26:
                    continue
                xx = float(x) + gr.uniform(-6.5, 6.5)
                zz = mid(xx) + side * (depth + gr.uniform(-6.0, 6.0))
                if 680.0 < xx - 0.94 * zz < 860.0:
                    continue
                tree(s, xx, level(xx, zz), zz, gr.uniform(8.8, 14.4),
                     gr.choice(['poplar', 'pine', 'plane', 'maple']), thin=gr.uniform(0.85, 1.15), var=0)
