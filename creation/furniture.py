"""Roadside inventory from local geodata, video landmarks and uncertain interval fills."""
from architecture import *
from street import islands,line
from campus import fence
from land import level
R=random.Random(7219)

def post(s,p,h,r=.064,stripes=False):
    s.post(*p,h,r,'b8bdbe','steel','solid',r=586)
    s.post(*p,.152,r*1.84,'8d8e8b','steel',r=245)
    if stripes:
        for i in range(9):
            s.post(*add(p,(0,.168+i*.19,0)),.191,r+.004,'e9e6d7' if i%2 else 'b73b39','painted',r=255)
def board(s,p,yaw,key,w,h,offset=.123):
    # The sign is normal to the driver's direction. Distinct metal return/back and front graphics.
    front,up,v=mat(yaw)
    pos=sub(p,scale(front,offset))
    circular=key in ['30','60','right']
    triangular=key in ['pupil','yield']
    if circular:
        s.disk(pos,w,.046,'a5a7a5','steel',mat(yaw,pi/2),450)
    elif triangular:
        m=s.mesh('alu',p[0],p[2],range_m=390)
        sign=1 if key=='pupil' else -1
        a=[add(pos,add(scale(v,dx*w),scale(up,dy*h*sign))) for dx,dy in [(-.5,-.5),(.5,-.5),(0,.5)]]
        m.face(a,'a3a39e',side=front)
    else:
        s.box(*pos,.052,h+.014,w+.014,'969da2','steel',yaw,r=486)
    a=sub(pos,scale(front,.029))
    m=s.mesh('sign_'+key,a[0],a[2],range_m=560)
    m.face([add(a,add(scale(v,dx*w),scale(up,dy*h))) for dx,dy in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]],
           'ffffff',uv=[(0,1),(1,1),(1,0),(0,0)],side=scale(front,-1))
    for d in [-1,1]:
        s.box(*add(pos,add(scale(front,.061),(0,d*h*.21,0))),.077,.049,w*(.36 if triangular else .69),'858b8e','alu',yaw,r=263)
def sign(s,x,d,h,key,w=.86,height=.789,side=1,stripes=False):
    p=road(x,side*d,.146 if d<17.4 else .119)
    post(s,p,h+height*.404,.061,stripes)
    board(s,add(p,(0,h,0)),heading(x)+(pi if side<0 else 0),key,w,height)
def school(s):
    p=(99.68,.05,153.56)
    post(s,p,2.99,.053)
    board(s,add(p,(0,2.78,0)),-pi/2,'pupil',.884,.785)
    board(s,add(p,(0,2.174,0)),-pi/2,'ahead',.879,.31)
    for x,yaw,z in [(99.41,-pi/2,90.77),(86.21,-pi/2,90.81),(86.13,pi/2,85.33)]:
        p=(x,0.,z)
        post(s,p,2.946,.056)
        board(s,add(p,(0,2.694,0)),yaw,'walk',.821,.821)
    for x,z,id_ in [(99.811,219.19,'30'),(99.47,56.101,'right')]:
        p=(x,.073,z)
        post(s,p,3.497 if id_=='right' else 2.821,.057)
        board(s,add(p,(0,2.615,0)),-pi/2,id_,.823,.823)
        if id_=='right':board(s,add(p,(0,3.421,0)),-pi/2,'yield',.867,.76)
    p=(83.924,0.,241.864)
    post(s,p,2.655,.049)
    board(s,add(p,(0,2.299,0)),pi,'direction',1.56,.501)
    for x,z in [(99.464,79.767),(91.764,176.32),(84.25,253.22)]:
        p=(x,0.,z)
        post(s,p,2.42,.043)
        board(s,add(p,(0,2.103,0)),-pi/2 if x>=95 else pi/2,'turn',.669,.313)
    for z in range(104,235,27):
        p=(85.829,0,z)
        post(s,p,5.814,.065)
        s.beam(add(p,(0,5.222,0)),add(p,(1.616,6.064,0)),.066,.07,METAL,'steel')
        s.box(*add(p,(1.788,6.122,0)),.804,.116,.313,'bbc1c9','steel')
        s.box(*add(p,(0,5.891,0)),.734,.121,1.098,'384968','window',roll=-.48)
        for j in [-1,1]:
            s.box(*add(p,(j*.22,5.963,0)),.018,.012,1.112,'b3b4ac','steel',roll=-.48,r=193)
    # Small lane divider feet carry low chains near the test hall.
    for z in [224.7,225.33,226.01,226.7]:
        s.post(87.2,-.013,z,.436,.11,'ab4c2a','rubber','bollard',182)
        s.post(87.2,.232,z,.085,.116,'e2dbcb','plain',r=150)
def streetlight(s,x,side):
    sign=side
    p=road(x,side*14.763,.142)
    post(s,p,9.497,.095)
    s.post(*p,1.384,.139,'a9acae','steel',r=395)
    s.box(*add(p,(0,.69,side*.137)),.139,.51,.026,'8b979b','steel',heading(x),r=176)
    for sig in [-1,1]:
        y=9.4 if sig<0 else 7.337
        d=2.52 if sig<0 else 1.404
        f=mat(heading(x))[2]
        def point(z,h):return add(add(p,(0,y+h,0)),scale(f,side*z*sig))
        for t in range(4):
            def node(j):
                v=j/4
                return point(d*v,.73*(1.-(1.-v)**1.84))
            s.beam(node(t),node(t+1),.092,.082,'b6b9b3','steel',r=630)
        s.box(*point(d+.386,.728),.44,.159,.977,'a2a9ae','steel',heading(x),r=650)
        s.box(*point(d+.435,.657),.32,.043,.653,'e0e1da','plain',heading(x),r=472)
        s.box(*point(d+.731,.758),.357,.107,.431,'c6c9c7','alu',heading(x),r=543)
def signal_bar(s,p,yaw,group,span=13.1,heads=(4.05,7.563,11.03),watch=False):
    f,up,r=mat(yaw)
    def q(d,h,off=0.):return add(p,add(scale(f,off),add(scale(r,-d),scale(up,h))))
    post(s,p,7.611,.168)
    s.post(*p,1.523,.246,'a1a8ad','steel',r=426)
    s.box(*q(0,.117),.69,.243,.715,'999890','precast',yaw,block='solid')
    s.beam(q(0,6.864),q(span,6.864),.171,.184,'afb6b9','steel',r=858)
    s.beam(q(.03,7.611),q(span,6.992),.099,.092,'aeb6b9','steel',r=843)
    for j in np.arange(.37,span,1.83):
        s.beam(q(j,6.88),q(j+.216,7.604-j*.624/span),.067,.063,'b5bab6','steel',r=693)
    if watch:
        for t in heads:
            s.beam(q(t,6.963),q(t,7.437,.14),.062,.067,'b8c1c5','steel',r=394)
            s.box(*q(t,7.434,.21),.63,.198,.252,'d8dcd7','panel',yaw,-.29,r=480)
            s.box(*q(t,7.348,.513),.048,.167,.218,'272b2c','rubber',yaw,-.29,r=340)
            s.box(*q(t-.609,7.233),.143,.312,.429,'e2e5dd','panel',yaw,-.238,r=288)
        return
    for t in heads:
        s.box(*q(t,6.284,-.103),.307,1.376,.513,'161b22','rubber',yaw,r=854)
        s.box(*q(t,6.284,-.259),.033,1.344,.47,'363a3b','steel',yaw,r=634)
        s.box(*q(t,6.282,-.279),.025,1.311,.437,'13181b','rubber',yaw,r=841)
        for j in range(3):
            h=6.701-.417*j
            # Separate cowls, matte infill and emissive lenses. Same clock drives the rule check.
            s.disk(q(t,h,-.296),.387,.086,'181b1c','rubber',mat(yaw,pi/2),676)
            s.disk(q(t,h,-.348),.324,.04,'ffffff','lamp%d_%d'%(group,j),mat(yaw,pi/2),870)
            for k in range(8):
                a=pi*k/8;b=pi*(k+1)/8
                edge=lambda v,o:q(t+.19*cos(v),h+.197*sin(v),o)
                m=s.mesh('rubber',p[0],p[2],range_m=328)
                pts=[edge(a,-.28),edge(a,-.461),edge(b,-.461),edge(b,-.28)]
                m.face(pts,'212328')
                m.face(pts[::-1],'1e2223')
    # Small access chamber and inspection hatch
    s.box(*q(-.61,.771,.441),.472,1.499,.573,'788784','panel',yaw,block='solid',r=505)
    s.box(*q(-.61,1.539,.441),.523,.097,.646,'6d7777','steel',yaw,r=455)
def signals(s):
    signal_bar(s,road(1215.134,14.336,.14),heading(1215.),0)
    signal_bar(s,road(1127.614,-14.351,.14),pi+heading(1127.),0)
    signal_bar(s,(1139.223,.0,-6.314),pi/2-.227,1,11.68,(4.01,8.351))
    signal_bar(s,(1196.471,.01,-65.12),-pi/2-.237,1,12.42,(4.916,9.627))
    signal_bar(s,road(1091.,14.01,.0),heading(1091.),0,watch=True)
    signal_bar(s,road(1243.,-14.484,.13),pi+heading(1243.),0,watch=True)
    # Only the first of the two close crossings is signal controlled.
    signal_bar(s,(2245.464,-.013,-110.933),-.086,2,15.907,(5.84,9.511,13.126))
    signal_bar(s,(2239.628,0,-98.647),pi/2-.204,3,14.12,(4.2,7.723,11.36))
    signal_bar(s,(2203.49,.015,-154.611),-pi/2-.204,3,14.12,(4.2,7.723,11.36))
    signal_bar(s,(2177.93,.014,-105.084),-.086,2,18.,(6.,9.57,13.14,16.56),True)
    signal_bar(s,(2198.74,0.,-178.619),-pi/2-.204,3,14.2,(4.2,7.75,11.23),True)
def road_board(s,x,d,width,height,side,tag,hang=False):
    yaw=heading(x)+(pi if side<0 else 0.)
    p=road(x,d*side,.141)
    u,up,right=mat(yaw)
    if hang:
        q=add(p,add((0,7.86,0),scale(right,-4.3)))
        post(s,p,8.763,.182)
        for dy in [-.802,.802]:
            a=add(p,(0,7.86+dy,0))
            s.beam(a,add(a,scale(right,-7.21)),.126,.117,'a5abab','steel',r=860)
        for i in range(4):
            a=add(add(p,(0,7.86,0)),scale(right,-2.465-i*1.517))
            s.box(*a,.07,3.322,.114,'a2a8a6','alu',yaw,r=627)
    else:
        q=add(p,(0,3.406,0))
        post(s,p,3.533,.061)
    board(s,q,yaw,tag,width,height,.249 if hang else .126)
def fixtures(s):
    school(s)
    for side in (-1,1):
        for x in range(-458 if side>0 else -449,2190,36):
            if ((85<x<132 or 424<x<485 or 518<x<1033 or 1077<x<1111 or 1126<x<1219 or 1321<x<1381 or 1590<x<1620 or 1883<x<1912 or x>2069) if side>0 else
                (396<x<450 or 518<x<1033 or 1120<x<1221 or 1324<x<1384 or 1644<x<1686 or 2085<x<2107 or x>2170)):continue
            if -161<x<-109 or -328<x<-246:continue
            streetlight(s,x,side)
    for d in [-1,1]:
        for x in [1130.,1213.,1325.,1377.]:
            sign(s,x,13.973,2.506,'walk',.827,.827,d,x>1300)
    sign(s,142.,13.944,2.31,'trial',1.242,.901)
    sign(s,125.77,15.245,1.875,'stop',1.412,.97)
    for side,x in [(1,303.41),(-1,1056.52)]:
        sign(s,x,13.689,3.42,'60',1.02,1.02,side)
        board(s,road(x,side*13.689,2.462),heading(x)+(pi if side<0 else 0.),'cam',1.069,.969)
    sign(s,429.27,14.6,2.702,'bus',1.041,.758,stripes=True)
    bus_shelter(s, 439.5, 1)
    # Subtle reflective road-stud cats-eyes through the dark railway underpass
    for x in range(704, 846, 12):
        for side in (-1, 1):
            for ld in (5.06, 8.61):
                p = road(float(x), side * ld, 0.015)
                s.box(*p, 0.12, 0.022, 0.12, 'f4d786', 'marker', heading(x), r=180)
    # Roadside signal/power cabinets & waiting bollards near signalized & Luqiu intersections
    for cx, cd in [(1124.5, 15.6), (1320.0, 15.6), (2171.0, 15.8)]:
        cp = road(cx, cd, 0.14)
        cy = heading(cx)
        s.box(*add(cp, (0, 0.72, 0)), 0.86, 1.44, 0.56, '9aa1a4', 'panel', cy, block='solid', r=420)
        s.box(*add(cp, (0, 1.48, 0)), 0.94, 0.09, 0.64, '7e8588', 'steel', cy, r=360)
        s.box(*add(cp, (0, 0.06, 0)), 0.96, 0.14, 0.68, '8f8d84', 'precast', cy, r=320)
    # Manhole covers along service carriageway & campus approach
    for mx in range(-80, 2120, 68):
        if 520 < mx < 1030 or 1120 < mx < 1220 or 1320 < mx < 1380:
            continue
        for side in (-1, 1):
            mp = road(float(mx), side * 19.8, 0.008)
            s.disk(mp, 0.72, 0.016, '4b4d4f', 'steel', mat(heading(mx)), 140)
            s.disk(add(mp, (0, 0.005, 0)), 0.62, 0.014, '5d6062', 'steel', mat(heading(mx)), 110)
    sign(s,1663.42,13.789,2.974,'straight',1.139,1.861,stripes=True)
    sign(s,2131.,13.886,3.05,'notice',1.106,2.107,side=-1)
    sign(s,2057.1,14.18,3.114,'notice',1.105,2.292,side=-1)
    sign(s,2083.92,19.1,2.81,'right',.965,.965)
    for x in [451.4,1050.34,1310.61,1560.19,1674.32,1883.17,2074.52]:
        side=-1 if x==2074.52 else 1
        p=road(x,24.93*side,.14)
        yaw=heading(x)+(pi if side<0 else 0)
        post(s,p,4.89,.056)
        board(s,add(p,(0,4.42,0)),yaw,'jx',1.483,.529)
    road_board(s,2023.6,14.25,5.744,3.66,1,'luqiu',True)
    signals(s)

def bus_shelter(s, x: float, side: int = 1):
    """Authentic Beijing suburban bus shelter bay safely behind the curb (d=16.6..18.2)."""
    yaw = heading(x) + (pi if side < 0 else 0.0)
    p = road(x, side * 17.6, 0.14)
    f, up, r = mat(yaw)
    def q(dx, dy, dz):
        return add(p, add(scale(f, dx), add(scale(up, dy), scale(r, dz))))
    # Concrete waiting pad
    s.box(*q(0.0, -0.02, 0.2), 7.8, 0.10, 2.3, 'cbc8be', 'walk', yaw, r=420)
    # 4 vertical steel columns
    for dx in (-3.2, -1.0, 1.0, 3.2):
        s.post(*q(dx, 0.0, -0.55), 2.72, 0.062, '3d464d', 'steel', 'solid', r=460)
    # Cantilevered roof canopy
    s.box(*q(0.0, 2.74, 0.18), 7.4, 0.14, 2.05, '3a434a', 'panel', yaw, roll=-0.06 * side, r=560)
    s.box(*q(0.0, 2.83, 0.18), 7.55, 0.05, 2.15, '727d84', 'alu', yaw, roll=-0.06 * side, r=480)
    # Under-canopy light strip
    s.box(*q(0.0, 2.65, 0.15), 5.6, 0.04, 0.24, 'f5eed6', 'marker', yaw, r=320)
    # Back glass advertising / route lightbox & windbreak panels
    s.box(*q(0.0, 1.35, -0.55), 1.92, 1.78, 0.14, '2e373e', 'steel', yaw, r=480)
    s.box(*q(0.0, 1.35, -0.47), 1.72, 1.56, 0.03, 'dfe8ee', 'window', yaw, r=420)
    for dx in (-2.1, 2.1):
        s.box(*q(dx, 1.38, -0.55), 2.08, 1.72, 0.04, '4d6b7a', 'window', yaw, r=420)
        s.box(*q(dx, 2.26, -0.55), 2.14, 0.06, 0.08, '3d464d', 'steel', yaw, r=380)
        s.box(*q(dx, 0.50, -0.55), 2.14, 0.06, 0.08, '3d464d', 'steel', yaw, r=380)
    # Stainless steel waiting bench
    s.box(*q(0.0, 0.48, -0.10), 3.6, 0.06, 0.42, 'a4acb0', 'alu', yaw, r=360)
    for dx in (-1.4, 0.0, 1.4):
        s.box(*q(dx, 0.24, -0.10), 0.07, 0.48, 0.36, '3d464d', 'steel', yaw, r=300)

