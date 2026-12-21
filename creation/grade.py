"""Local WGS84 tangent coordinates. One centreline / profile for geometry, vehicle & audit."""
import math, json, csv
from pathlib import Path
from functools import lru_cache
import numpy as np
from scipy.interpolate import CubicHermiteSpline
# X west, Z north. Surveyed plan alignment (imagery fitted, not surveyed elevations).
KNOTS=[(-600,41.1,-.078),(-390,25.52,-.064),(-312,21.829,-.009),(-263,22.083,.019),(-150,25.4,.022),(0,28.45,.021),(200,32.83,.021),(285,34.58,.019),
       (320,35.05,.004),(345,34.96,-.017),(385,33.38,-.057),(440,29.4,-.084),
       (620,13.10,-.089),(850,-6.99,-.089),(1030,-22.8,-.087),(1195,-39.32,-.091),(1295,-47.8,-.081),
       (1380,-53.88,-.086),(1600,-73.4,-.091),(1800,-91.45,-.09),
       (2040,-112.42,-.087),(2225,-128.51,-.086),(2280,-132.31,-.072),(2490,-150.62,-.083),(2712,-166.88,-.062),(3400,-216.75,-.075)]
SURVEY=CubicHermiteSpline(*zip(*KNOTS))
# Independent stripe-pair observations. The dark pixels are biased by the canopy's north-facing shadow.
# Keep the offset smooth through the unobservable parts of the skew railway crossing.
ADJUST=[(-600,0.,0.),(-251,-.72,-.004),(-82,-1.409,-.001),(140,-1.464,.0),(298,-1.367,.001),
        (404,-1.193,.004),(508,-.808,.006),(581,.037,.011),(671,.646,.0024),
        (784,.796,.0005),(879,.677,-.003),(986,.057,-.006),(1058,-.332,.0),(1117,-.188,.004),
        (1208,.652,.003),(1277,.471,-.008),(1379,-1.064,-.003),(1501,-1.163,.0003),
        (1607,-1.216,-.001),(1736,-1.448,-.0003),(1851,-1.31,.0004),(1944,-1.312,-.0011),
        (2046,-1.492,-.0021),(2151,-1.741,-.0031),(2190,-1.998,-.0024),(2260,-1.603,.006),
        (2601,-.327,.001),(3400,0.,0.)]
REFINE=CubicHermiteSpline(*zip(*ADJUST))
def SPLINE(x,nu=0):return SURVEY(x,nu)+REFINE(x,nu)
KNOTS=[(x,round(float(SPLINE(x)),6),round(float(SPLINE(x,1)),8)) for x in sorted({p[0] for p in KNOTS+ADJUST})]
def ramp(a,b,x):
    u=max(0.,min(1.,(x-a)/(b-a)))
    return u*u*(3.-2.*u)
def window(a,b,x,fade=12.):
    return ramp(a-fade,a,x)*ramp(b+fade,b,x)
def ease(s,x):
    # Integral of a linear grade transition over [-s, s].
    return 0. if x<=-s else x if x>=s else (x+s)**2/(4*s)
def trench(x):
    return -6.93*((ease(22,x-526)-ease(24,x-712))/186-(ease(26,x-827)-ease(23,x-1007))/180)
def lateral_slope(x):
    return .013*(1.-max(window(a,b,x,17) for a,b in [(103,125),(1131,1212),(1327,1373),(2180,2260),(-150,-120),(-324,-250)]))
def fall(x):
    return (1.-window(482,1042,x,18))*.010
def outer_grade(x):
    # flanking cycle / service channels descend independently under the rail decks
    return -4.73*((ease(18,x-551)-ease(20,x-677))/126-(ease(18,x-864)-ease(16,x-987))/123)
@lru_cache(None)
def mid(x):
    return float(SPLINE(x))
def heading(x):
    return math.atan(float(SPLINE(x,1)))
def pave(x,d):
    return trench(x)+max(0.,12.6-abs(d))*lateral_slope(x)
def service(x,d):
    return outer_grade(x)+max(0.,22.8-abs(d))*fall(x)
def yroad(x,d):
    if abs(d)<=12.6:return pave(x,d)
    if abs(d)>17.2:return service(x,d)
    return (1.-(abs(d)-12.6)/4.6)*pave(x,d)+(abs(d)-12.6)/4.6*service(x,d)
def road(x,d,h=0):return (x,yroad(x,d)+h,mid(x)+d)
def stations():
    return [[x,round(mid(x),5),round(trench(x),5),round(lateral_slope(x),6),round(outer_grade(x),5),round(fall(x),6)] for x in range(-600,3401)]
def ll(x,z):return 116.2957-x/85600.,39.76166+z/111030.
def route_nodes():
    # Anchor at mid wheelbase, local x increases west; angles positive clockwise in the driver's plan.
    course=[(94,150,255.5,-90,'考试车位'),(98,145.4,247.4,-156,'左转出位'),(103,125,246.6,-180,'停车通道'),(111,101.6,246.6,-180,'岗亭前'),(115,94.65,240.4,-96,'右转'),(120,94.55,220,-90,'综合楼北端'),(130,94.55,184,-90,'学校区域'),(143,94.55,129,-90,'黄格栅'),(152,94.55,92,-90,'校内横道'),(161,94.55,68,-90,'道闸'),(167,94.55,57.1,-90,'右转牌'),(171,100.7,50.45,-7,'辅路')]
    # X is read on an orthogonal grid, d is local Z offset from median rather than a geodetic distance.
    for t,x,d,a,name in [
        (175,111,18.65,-17,'分流岛'),(181,136,10.38,1,'汇入'),(190,203,10.38,1,'右车道'),(200,288,6.83,1,'限速60'),
        (212,414,6.83,-4,'公交站'),(225,501,6.83,-5,'下坡'),(233.48,599.1,6.83,-5,'东桁架远端'),(235,622,6.83,-5,'东桁架'),(239.48,685,6.83,-5,'高架'),(241.48,729,6.83,-5,'下穿'),(242.55,751,6.83,-5,'桥洞'),
        (244.42,787,6.83,-5,'桥出口'),(246,819,6.83,-5,'西桁架'),(255,951,6.83,-5,'上坡'),(270,1123,6.83,-5,'信号前'),(276,1171,6.83,-5,'信号路口'),
        (281,1214,6.83,-5,'出口横道'),(292,1345,6.83,-5,'第二过街口'),(303,1485,3.28,-5,'内道'),(315,1640,3.28,-5,'直线预告'),
        (325,1775,3.28,-5,'直线起点'),(333,1875,3.28,-5,'直线结束'),(344,2015,3.28,-5,'指路牌'),(351,2100,3.28,-5,'信号前'),
        (359,2182.8,3.28,-5,'掉头口'),(362,2187.32,-1.65,-95,'掉头'),(366,2181.3,-6.83,-185,'回正'),
        (373,2148,-6.83,-185,'返程中道'),(382,2068,-6.83,-185,'返程标牌'),(388,2012,-6.83,-185,'靠边口令'),
        (395,1968,-10.38,-185,'右移'),(403,1944,-10.94,-185,'停车')]:
        course.append((t,x,round(mid(x)+d,4),a,name))
    return course
def save():
    nodes=route_nodes()
    info={'axis':stations(),'nodes':nodes,'knots':KNOTS,'origin':[116.2957,39.76166]}
    Path('world/path.json').write_text(json.dumps(info,separators=(',',':'),ensure_ascii=False),encoding='utf8')
    with open('report/points.csv','w',newline='',encoding='utf-8-sig') as f:
        w=csv.writer(f)
        w.writerow(['视频秒','位置','西m','北m','相对高m','方向(度)','估计经度','估计纬度','证据'])
        for t,x,z,a,n in nodes:w.writerow([t,n,x,z,round(pave(x,z-mid(x)),2),a,*[round(i,6) for i in ll(x,z)],'视频事件 + 影像平面 + 假设纵断'])
if __name__=='__main__':save()

