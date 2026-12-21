"""Static ground visibility. Multi-resolution horizon integration plus porous crown volumes.
Generated from the playable scene, independent of still images. The trench portals use a
separate under-deck daylight function because an urban height field cannot resolve a tunnel.
"""
import cv2 as cv
import numpy as np
import math,time
from grade import mid,outer_grade,trench
from collections import defaultdict
from pathlib import Path

def ground(x,z):
    a=abs(z-mid(x))
    if a<=13:return trench(x)
    if a<27.:return outer_grade(x)
    return -.052
def build(s,box):
    name,x0,z0,w,h,res=box
    solids=[]
    cover=[]
    plants=defaultdict(list)
    def contains(x,z,r=0):
        return (x-x0+r+21)*res>0 and (x-x0-r-21)*res<w and (z-z0+r+21)*res>0 and (z-z0-r-21)*res<h
    def uv(poly):
        return np.int32(np.rint((np.asarray(poly)-(x0,z0))*res-.5))
    def rectangle(x,z,ax,az,bx,bz):
        return uv([(x+a*ax+b*bx,z+a*az+b*bz) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    for (_,kind,form),poses in s.colliders.items():
        if kind in ('pave','soil','walk','gravel'):continue
        for t in poses:
            x,y,z=t[3],t[7],t[11]
            r=max(abs(t[0]),abs(t[2]),abs(t[8]),abs(t[10]))*.5
            if not contains(x,z,r):continue
            foot=ground(x,z)
            top=y+abs(t[5])*.5-foot
            bottom=y-abs(t[5])*.5-foot
            if bottom>1.5 or top<.042:continue
            if kind=='wood':top=min(1.29,top)
            if kind=='fence':top*=.285
            if bottom>.33:top*=.56
            if r<.265:top=min(.73,top)
            if kind=='parked':top=min(.773,top)
            if form=='cylinder' and r<.076:top=min(.338,top)
            if top>.019:
                solids.append((top,rectangle(x,z,t[0]*.5,t[8]*.5,t[2]*.5,t[10]*.5)))
    for (_,kind,k,d),poses in s.parts.items():
        if k not in ('bush','canopy'):continue
        for t in poses:
            x,y,z=t[3],t[7],t[11]
            if not contains(x,z):continue
            width,depth=math.hypot(t[0],t[8]),math.hypot(t[2],t[10])
            if k=='bush':
                g=.416 if kind!='yew' else .369
                cover.append((t[5]*.714,rectangle(x,z,g*t[0],g*t[8],g*t[2],g*t[10])))
            else:
                height=t[5]*10.
                radius=1.87 if 'poplar' in kind else 2.23 if 'pine' in kind else 3.21
                area=math.pi*radius**2*width*depth
                plants[int(np.clip(round(height*.36),1,7))].append((x,z,area))
    for (_,k,c,rd),m in s.meshes.items():
        if c not in ('curb','solid') or k not in ('precast','kerb','masonry'):continue
        # Face upper profiles of the trench walls and bevels of the landscaped islands.
        for i in range(0,len(m.pos)-3,4):
            pts=m.pos[i:i+4]
            x,y,z=pts[0]
            if not contains(x,z,12):continue
            if c=='solid' and any(abs(t-mid(u))<11 for u,_,t in pts):continue
            top=max(v-ground(u,t) for u,v,t in pts)
            if top<.04 or top>6.6 or max(a[1] for a in pts)-min(a[1] for a in pts)<.085:continue
            solids.append((min(5.5,top),uv([(u,t) for u,_,t in pts])))
    t0=time.monotonic()
    height=np.zeros((h,w),'f')
    for high,polygon in sorted(cover+solids,key=lambda item:item[0]):
        cv.fillConvexPoly(height,polygon,float(high))
    # Transparent canopy coverage, blurred at projected mean crown height. Sum limited for overlapping crowns.
    canopy=np.zeros((h//4,w//4),'f')
    for height_class,trees in plants.items():
        orig=np.zeros_like(canopy)
        for x,z,area in trees:
            X=round((x-x0)*res*.25);Z=round((z-z0)*res*.25)
            if 0<=X<w//4 and 0<=Z<h//4:orig[Z,X]+=area*(res*.25)**2
        canopy+=cv.GaussianBlur(orig,(0,0),height_class*1.19*res*.25)
    shade=cv.resize(np.exp(-.797*canopy),(w,h),interpolation=cv.INTER_LINEAR)
    # Pre-filter visibility separately at each octave for angular sampling. High, thin poles do not cover the horizon.
    horizon=np.zeros_like(height)
    for step in [1,4,16]:
        H=height if step==1 else cv.resize(height,(w//step,h//step),interpolation=cv.INTER_AREA)
        H=cv.GaussianBlur(H,(3,3),.362)
        total=np.zeros_like(H)
        directions=12 if step==1 else 16
        for j in range(directions):
            az=2*math.pi*(j+.23)/directions
            angle=np.zeros_like(H)
            if step==1:radii=(1.,1.56,2.36,3.174)
            elif step==4:radii=(1.,1.59,2.42,3.44)
            else:radii=(1.,1.6,2.58,3.82,5.7,8.136)
            for r in radii:
                dx=int(round(math.cos(az)*r));dy=int(round(math.sin(az)*r))
                a,b=max(0,-dy),min(H.shape[0],H.shape[0]-dy)
                c,d=max(0,-dx),min(H.shape[1],H.shape[1]-dx)
                gt=H[a+dy:b+dy,c+dx:d+dx]
                temp=cv.multiply(gt,res/(step*max(.6,math.hypot(dx,dy)-.353)))
                np.maximum(angle[a:b,c:d],temp,out=angle[a:b,c:d])
            # Integrate cos(theta) d(omega) of a horizontal receiver to the local horizon.
            theta=cv.multiply(angle,angle)
            total+=theta/(1.+theta)
        total/=directions
        if step!=1:total=cv.resize(total,(w,h),interpolation=cv.INTER_LINEAR)
        # Compensate for obstructed directions that are occluded at multiple scales.
        high=np.maximum(horizon,total)
        horizon=high+.32*(1.-high)*np.minimum(horizon,total)
    ground_access=1.-np.minimum(.857,cv.GaussianBlur(horizon,(0,0),max(.5,res*.081))*1.15)
    # Sky fraction for foliage and walls is broader than the immediate contact zone.
    broad=cv.resize(cv.GaussianBlur(cv.resize(ground_access,(w//4,h//4),interpolation=cv.INTER_AREA),(0,0),res*.328),(w,h))
    final=ground_access*np.clip(shade,.41,1.)
    result=np.uint8(np.clip(np.stack((shade,broad,final),axis=-1)*255+.5,0,255))
    cv.imwrite('world/maps/sky_'+name+'.png',result,[cv.IMWRITE_PNG_COMPRESSION,4])
    print(name,round(time.monotonic()-t0,2),'s',len(solids),'solids',len(cover),'beds',sum(map(len,plants.values())),'crowns',flush=True)
    cv.imwrite('artifacts/audit/access-'+name+'.jpg',np.flipud(cv.resize(result,(w//4,h//4),interpolation=cv.INTER_AREA)))
def bake(s):
    cv.setNumThreads(5)
    for box in [('road',-128.,-256.,8192,1536,3.),('school',-210.,-8.,4096,3072,8.)]:
        build(s,box)

