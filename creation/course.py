"""Wheelbase-correct guide. Positioning service, preview and driver use one physical path.
Reference time is a lookup, independent of driving speed, signal timing and physics ticks.
"""
from grade import *
from math import *
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
from pathlib import Path
import struct
PITCH=.3
def smoother(a,b,x):
    u=max(0.,min(1.,(x-a)/(b-a)))
    return u*u*u*(10+u*(-15+6*u))
def out_d(x):
    return 20.27-9.89*smoother(100.1,127.,x)-3.55*smoother(204.,276.,x)-3.55*smoother(1397.,1474.,x)
def in_d(x):
    return -6.83-4.11*smoother(2009.,1955.,x)
def elevation(x,z):
    d=z-mid(x)
    if abs(d)<=22.91:return yroad(x,d)
    if 84.9<x<101 and z<=302.:return 0.
    if 100.85<x<172.5 and 224<z<284.5:return -.007
    return -.038
def plans():
    nodes=route_nodes()
    raw=[]
    def run(x,z):
        if raw:
            X,Z=raw[-1]
            if hypot(x-X,z-Z)<1.e-5:return
            count=int(ceil(hypot(x-X,z-Z)/.19))
            for i in range(1,count):
                raw.append((X+(x-X)*i/count,Z+(z-Z)*i/count))
        raw.append((x,z))
    def turn(x,z,r,a,b):
        for u in np.linspace(a,b,100):run(x+r*cos(u),z+r*sin(u))
    # Path is for rear axle. Begin straight to clear the adjacent parked sedan.
    run(150,256.802)
    turn(144.18,252.42,5.82,0.,-pi/2)
    turn(101.10,240.05,6.55,pi/2,pi)
    turn(101.43,mid(101.43)+out_d(101.43)+6.88,6.88,pi,1.5*pi)
    X=2182.385
    for x in np.arange(101.67,X,.24):
        run(x,mid(x)+out_d(x))
    z=mid(X)+out_d(X)
    angle=heading(X)
    r=(out_d(X)-in_d(X))*.5*cos(angle)
    turn(X+r*sin(angle),z-r*cos(angle),r,pi/2+angle,-pi/2+angle)
    for x in np.arange(raw[-1][0]-.1,1945.29,-.24):run(x,mid(x)+in_d(x))
    run(1945.29,mid(1945.29)+in_d(1945.29))
    pts=np.asarray(raw)
    dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
    s=np.linspace(0,dist[-1],round(dist[-1]/PITCH)+1)
    ds=s[1]
    rear=np.array([np.interp(s,dist,c) for c in pts.T]).T
    # Short ramps remove instant curvature changes without rounding off lane edges.
    rear[10:-10]=gaussian_filter1d(rear,.71/ds,axis=0)[10:-10]
    delta=np.gradient(rear,axis=0)
    yaw=np.unwrap(np.arctan2(delta[:,1],delta[:,0]))
    cur=np.gradient(yaw)/ds
    cx=rear[:,0]+1.302*np.cos(yaw);cz=rear[:,1]+1.302*np.sin(yaw)
    y=np.array([elevation(x,z) for x,z in zip(cx,cz)])
    pitch=gaussian_filter1d(np.gradient(y)/ds,1.36/ds)
    roll=gaussian_filter1d([(elevation(x-sin(a)*.75,z+cos(a)*.75)-elevation(x+sin(a)*.75,z-cos(a)*.75))/1.50 for x,z,a in zip(cx,cz,yaw)],1.6/ds)
    index=cKDTree(np.asarray([cx,cz]).T)
    nn=[index.query(n[1:3])[1] for n in nodes]
    nn[0]=0;nn[-1]=len(s)-1
    assert min(np.diff(nn))>0
    anchor_s=s[nn]
    times=PchipInterpolator(anchor_s,[n[0] for n in nodes])(s)
    # Events at video positions, velocity from clearance & curvature. 50 km/h cruise, no use of
    # phone time for physics (freezes, editing and playback duration are not tire odometry).
    targets=[(94,2.19),(98,2.80),(103,3.93),(111,2.45),(115,2.53),(120,3.98),(130,4.24),
        (140,4.01),(146,3.54),(152,2.64),(157,3.66),(161,2.54),(166,1.82),(171,2.12),(175,3.16),
        (181,5.34),(188,7.92),(199,10.79),(206,10.18),(212,8.57),(225,12.47),(233,13.20),(245,13.55),
        (257,13.13),(265,11.03),(270,8.3),(276,8.85),(281,10.3),(286,11.),(292,8.9),
        (303,12.81),(315,13.12),(325,13.13),(333,13.13),(341,12.71),(351,9.9),(355,7.23),
        (358.7,2.42),(362,2.16),(366,2.34),(373,5.54),(382,6.76),(388,5.1),(394,3.5),(400,2.37),(403,0.)]
    v=PchipInterpolator(*zip(*targets))(times)
    v=np.minimum(v,np.sqrt(1.73/np.maximum(.001,np.abs(cur))))
    for j in range(len(v)-2,-1,-1):v[j]=min(v[j],sqrt(v[j+1]*v[j+1]+2*1.54*ds))
    for j in range(1,len(v)):v[j]=min(v[j],sqrt(v[j-1]*v[j-1]+2*1.41*ds))
    # Firm touchdown on the final 1.5 m.
    v=np.where(s>s[-1]-13.,np.minimum(3.,np.sqrt(2.*1.13*(s[-1]-s))),v)
    v=gaussian_filter1d(v,.94/ds)
    v[-1]=0.
    course=np.array([s,rear[:,0],rear[:,1],cx,y,cz,yaw,pitch,roll,cur,times,v]).T
    return course,nn
def write():
    course,nn=plans()
    np.asarray(course,dtype='<f4').tofile('world/sim/guide.bin')
    with open('report/points.csv','w',newline='',encoding='utf-8-sig') as f:
        w=csv.writer(f)
        w.writerow(['视频秒','位置','路线里程m','西m','北m','相对高m','方向(度)','估计经度','估计纬度','证据'])
        for n,j in zip(route_nodes(),nn):
            s,rx,rz,x,y,z,a=course[j,:7]
            w.writerow([n[0],n[-1],round(s,2),round(x,2),round(z,2),round(y,2),round(degrees(a),2),
                    *[round(i,6) for i in ll(x,z)],'视频事件 + 影像拟合 + 估算纵断'])
    print('rear axle course',round(course[-1,0],2),'m',round(np.max(np.abs(course[:,9])),4),'1/m')
if __name__=='__main__':write()
