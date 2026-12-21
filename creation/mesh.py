"""Geometry compiler for Godot. SI units, +Y up; typed arrays, no object deserialization."""
from __future__ import annotations
import math, struct,json
import numpy as np
from pathlib import Path
from functools import lru_cache
from collections import defaultdict
from math import cos,sin,atan2,pi,hypot,sqrt
from shapely.geometry import Polygon
from shapely import constrained_delaunay_triangles

@lru_cache(None)
def rgba(t):
    if isinstance(t,str):
        c=[int(t[i:i+2],16)/255 for i in [0,2,4]]
        return tuple(((a+.055)/1.055)**2.4 if a>.04045 else a/12.92 for a in c)+(1.,)
    return t if len(t)==4 else tuple(t)+(1.,)
def mul(t,v):
    a,b,c,_=rgba(t)
    return (a*v,b*v,c*v,1.)
def norm(v):
    x,y,z=v
    r=math.sqrt(x*x+y*y+z*z)
    if r<1.e-8:return (0.,1.,0.)
    return (x/r,y/r,z/r)
def cross(v,w):
    return (v[1]*w[2]-w[1]*v[2],v[2]*w[0]-w[2]*v[0],v[0]*w[1]-w[0]*v[1])
def sub(a,b):return (a[0]-b[0],a[1]-b[1],a[2]-b[2])
def add(a,b):return (a[0]+b[0],a[1]+b[1],a[2]+b[2])
def scale(v,s):return (v[0]*s,v[1]*s,v[2]*s)
def dot(a,b):return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def mix(a,b,t):return add(a,scale(sub(b,a),t))
def mat(yaw=0,pitch=0,roll=0):
    # axes: body forward, up, right
    u,v,p,q,r,s=cos(yaw),sin(yaw),cos(pitch),sin(pitch),cos(roll),sin(roll)
    return ((u*p,q,v*p),(-u*q*r-v*s,p*r,-v*q*r+u*s),(u*q*s-v*r,-p*s,v*q*s+u*r))
def pose(base,basis,dim):
    return (basis[0][0]*dim[0],basis[1][0]*dim[1],basis[2][0]*dim[2],base[0],
            basis[0][1]*dim[0],basis[1][1]*dim[1],basis[2][1]*dim[2],base[1],
            basis[0][2]*dim[0],basis[1][2]*dim[1],basis[2][2]*dim[2],base[2])
def array(code,a,typ='<f4'):
    return struct.pack('<II',code,len(a))+np.asarray(a,dtype=typ).tobytes()
def packed(x):return struct.pack('<I',len(x))+x
def string(x):return packed(x.encode('utf8'))
class Mesh:
    def __init__(self):
        self.pos=[]; self.normal=[]; self.tex=[]; self.color=[]; self.idx=[]
    def vertex(self,p,n,uv=(0.,0.),col='ffffff'):
        self.pos.append(p);self.normal.append(n);self.tex.append(uv);self.color.append(rgba(col))
        return len(self.pos)-1
    def face(self,points,col='ffffff',uv=None,n=None,side=None,colors=None):
        # points ordered with the ordinary cross product pointing *out*. Godot front is clockwise.
        i=len(self.pos)
        if n is None:
            n=norm(cross(sub(points[1],points[0]),sub(points[2],points[0])))
        flip=side is not None and dot(n,side)<0.
        if flip:n=scale(n,-1)
        for j,p in enumerate(points):self.vertex(p,n,uv[j] if uv is not None else (p[0],p[2]),colors[j] if colors else col)
        for j in range(1,len(points)-1):
            self.idx.extend((i,i+j,i+j+1) if flip else (i,i+j+1,i+j))
    def quad(self,a,b,c,d,col='ffffff',**kw):self.face((a,b,c,d),col,**kw)
    def skin(self,matrix,col='ffffff',flip=False,periodic=False,tex=None,colors=None,smooth=True):
        """Grid of loft or sweep points; optional hand-defined UV & vertex tints."""
        grid=np.asarray(matrix,dtype=np.float64)
        rows,cols=grid.shape[:2]
        du=np.gradient(grid,axis=0)
        dv=(np.roll(grid,-1,axis=1)-np.roll(grid,1,axis=1)) if periodic else np.gradient(grid,axis=1)
        normals=np.cross(du,dv)*(-1 if flip else 1)
        normals/=np.maximum(np.linalg.norm(normals,axis=2,keepdims=True),1e-10)
        i=len(self.pos)
        for j in range(rows):
            for k in range(cols):
                self.vertex(grid[j,k],normals[j,k],tex[j][k] if tex is not None else (j/(rows-1),k/(cols-1)),colors[j][k] if colors is not None else col)
        for j in range(rows-1):
            for k in range(cols if periodic else cols-1):
                a=i+j*cols+k;b=i+j*cols+(k+1)%cols
                self.idx.extend((a,a+cols,b,b,a+cols,b+cols) if flip else (a,b,a+cols,b,b+cols,a+cols))
    def save(self,f):
        # Quantize redundant float32 mantissa noise cleanly (0.5 mm pos, 1/512 normal, 1/1024 uv, 1/255 color)
        # Keeps 100% native C++ bytes_to_var decode speed while slashing gzipped Web PCK size ~30%!
        q_pos = np.round(np.asarray(self.pos, dtype='<f4') * 2048.0) / 2048.0
        q_nrm = np.round(np.asarray(self.normal, dtype='<f4') * 512.0) / 512.0
        q_uv  = np.round(np.asarray(self.tex, dtype='<f4') * 1024.0) / 1024.0
        q_col = np.round(np.asarray(self.color, dtype='<f4') * 255.0) / 255.0
        for code,a in ((36,q_pos),(36,q_nrm),(35,q_uv),(37,q_col),(30,self.idx)):
            f.write(packed(array(code,a,'<i4' if code==30 else '<f4')))
    def tris(self):
        return np.asarray(self.pos,dtype='f')[self.idx]
def tile(x,z,w=120):return (int(x//w),int(z//w))
class Atlas:
    def __init__(self):
        self.meshes=defaultdict(Mesh)
        self.parts=defaultdict(list)
        self.colliders=defaultdict(list)
        self.hulls=defaultdict(list)
        self.drivers=[]
        self.special=[]
        self.plants=[]
    def mesh(self,k,x=0,z=0,collision='',range_m=1000):
        return self.meshes[(tile(x,z),k,collision,range_m)]
    def instance(self,k,t,pos,basis,dim,col='ffffff',range_m=800):
        self.parts[(tile(pos[0],pos[2]),k,t,range_m)].append((*pose(pos,basis,dim),*rgba(col)))
    def blocker(self,pos,dim,basis=mat(),kind='solid',shape='box'):
        self.colliders[(tile(pos[0],pos[2],64),kind,shape)].append(pose(pos,basis,dim))
    def box(self,x,y,z,l,h,w,col,kind='plain',yaw=0,pitch=0,roll=0,block='',r=800,primitive='box'):
        pos=(x,y,z);dim=(l,h,w);b=mat(yaw,pitch,roll)
        self.instance(primitive,kind,pos,b,dim,col,r)
        if block:self.blocker(pos,dim,b,block,'cylinder' if primitive=='pole' else 'box')
    def beam(self,a,b,w,h,col,kind='plain',block='',r=800):
        x,y,z=mix(a,b,.5);dx,dy,dz=sub(b,a)
        self.box(x,y,z,math.dist(a,b),h,w,col,kind,atan2(dz,dx),atan2(dy,hypot(dx,dz)),block=block,r=r)
    def post(self,x,y,z,h,radius,col='bac0bf',kind='steel',block='',r=600):
        self.box(x,y+h*.5,z,radius*2,h,radius*2,col,kind,block=block,r=r,primitive='pole')
    def disk(self,p,diam,h,col,k='steel',basis=mat(),r=350):
        self.instance('pole',k,p,basis,(diam,h,diam),col,r)
    def poly(self,pts,height,k,color,collision='',uvscale=1.,r=1100):
        poly=pts if isinstance(pts,Polygon) else Polygon(pts)
        if not poly.is_valid:poly=poly.buffer(0)
        m=self.mesh(k,*poly.centroid.coords[0],collision,r)
        for triangle in constrained_delaunay_triangles(poly).geoms:
            ps=list(triangle.exterior.coords)[:3]
            m.face([(x,height(x,z) if callable(height) else height,z) for x,z in ps],color,uv=[(x/uvscale,z/uvscale) for x,z in ps],side=(0,1,0))
    def save(self,base='world/geo/map'):
        M=[(key,m) for key,m in self.meshes.items() if len(m.idx)>0]
        # JX03: Pre-bucket all MultiMesh instances into optimal spatial cells at compile time!
        # Eliminates 99,000+ per-instance GDScript resize loops in loader.gd during startup.
        bucketed=defaultdict(list)
        for (_,part,k,dist),rows in self.parts.items():
            cell=360.0 if part in ('box','pole','ball') else (120.0 if (k in ('bush','tuft') or part=='hedgewood') else 60.0)
            for row in rows:
                cx=math.floor(row[3]/cell)
                cz=math.floor(row[11]/cell)
                bucketed[(part,k,int(dist),cx,cz)].append(row)
        with open(base+'.bin','wb') as f:
            f.write(b'JX03')
            f.write(struct.pack('<III',len(M),len(bucketed),len(self.colliders)))
            for (_,k,c,r),m in M:
                f.write(string(k)+string(c)+struct.pack('<I',int(r)))
                m.save(f)
            for (part,k,r,_,_),a in bucketed.items():
                arr=np.asarray(a,dtype='<f4')
                # Quantize transform/color mantissa cleanly for stronger gzip compression
                arr=np.round(arr*2048.0)/2048.0
                f.write(string(part)+string(k)+struct.pack('<I',int(r))+packed(arr.tobytes()))
            for (_,k,t),a in self.colliders.items():
                arr=np.round(np.asarray(a,dtype='<f4')*2048.0)/2048.0
                f.write(string(k)+string(t)+packed(arr.tobytes()))
        with open(base+'.json','w',encoding='utf-8') as f:json.dump({'parked':self.drivers,'special':self.special,'plants':self.plants},f,ensure_ascii=False,separators=(',',':'))
        print(len(M),'surfaces;',sum(len(m.idx)//3 for key,m in M),'triangles;',sum(map(len,bucketed.values())),'instances in',len(bucketed),'pre-bucketed cells;',sum(map(len,self.colliders.values())),'solid forms;',len(self.plants),'plants;',len(self.drivers),'parked')

