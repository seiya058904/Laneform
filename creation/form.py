"""Body shop. Geometry primitives are swept meshes with physical dimensions (metres)."""
import json,struct,math
from collections import defaultdict
import numpy as np
from math import *
from mesh import *
def transform(p,b):
    return add(scale(b[0],p[0]),add(scale(b[1],p[1]),scale(b[2],p[2])))
def ranges(length,bevel,n):
    if not bevel:return (-length,length)
    return np.r_[np.linspace(-length,-length+bevel,n+1),np.linspace(length-bevel,length,n+1)]
def loop(a,b,n):
    return [a+(b-a)*u/n for u in range(n)]
def fillet(pts,rounding=.24,steps=3,closed=True):
    new=[]
    if not closed:new.append(pts[0])
    for j,p in enumerate(pts):
        if not closed and (j==0 or j==len(pts)-1):continue
        a,b=pts[j-1],pts[(j+1)%len(pts)]
        delta=min(math.dist(p,a),math.dist(p,b))*rounding
        a=add(p,scale(norm(sub(a,p)),delta));b=add(p,scale(norm(sub(b,p)),delta))
        new.extend(mix(mix(a,p,t),mix(p,b,t),t) for t in np.linspace(0.,1.,steps))
    if not closed:new.append(pts[-1])
    return new
class Shop:
    def __init__(self,lod=0):
        self.lod=lod
        self.group='shell'
        self.parts=defaultdict(Mesh)
    def get(self,k):
        return self.parts[self.group,k]
    def count(self,n,m=3):
        return n if not self.lod else max(m,round(n/(2.55 if self.lod==1 else 5.6)))
    def skin(self,k,points,col,outer=None,flip=False,periodic=False,tex=None,colors=None):
        if outer is not None:
            a=len(points)//2;b=len(points[0])//2
            p=points[a][b]
            d=cross(sub(p,points[a-1][b]),sub(p,points[a][b-1]))
            flip=dot(outer,d)<0
        self.get(k).skin(points,col,flip,periodic,tex,colors)
    def sheet(self,k,points,col,normal=None):
        self.get(k).face(points,col,side=normal)
    def tube(self,k,path,r,col,hint=(0,1,0),n=8,closed=False,caps=False,radii=None):
        # Minimal-twist transported frame with cap polygons.
        axis=None
        rows=[]
        tex=[]
        cnt=self.count(n)
        pts=list(path)
        if len(pts)<2:return
        length=0.
        for j,p in enumerate(pts):
            if j:length+=math.dist(pts[j-1],p)
            tangent=norm(sub(pts[(j+1)%len(pts) if closed else min(j+1,len(pts)-1)],pts[j-1] if j or closed else p))
            if j==0:axis=hint
            if abs(dot(axis,tangent))>.973:axis=(1,0,0) if abs(tangent[0])<.8 else (0,0,1)
            v=norm(cross(tangent,axis)); axis=norm(cross(v,tangent))
            width=radii[j] if radii is not None else r
            R=width if isinstance(width,tuple) else (width,width)
            rows.append([add(p,add(scale(axis,R[0]*cos(a)),scale(v,R[1]*sin(a)))) for a in loop(0.,tau,cnt)])
            tex.append([(length,k/cnt) for k in range(cnt)])
        if closed:rows.append(rows[0]);tex.append(tex[0])
        self.get(k).skin(rows,col,flip=True,periodic=True,tex=tex)
        if caps and not closed:
            self.get(k).face(rows[0],col,side=sub(pts[0],pts[1]))
            self.get(k).face(rows[-1],col,side=sub(pts[-1],pts[-2]))
    def round_box(self,k,center,dims,r,col,basis=mat(),steps=2):
        steps=self.count(steps,1)
        if self.lod==2:r=0
        ext=tuple(.5*d for d in dims)
        rad=min(.998*min(ext),r)
        local=[ranges(l,rad,steps) for l in ext]
        m=self.get(k)
        for sign in (-1,1):
            for a in range(3):
                i=(a+1)%3;j=(i+1)%3
                offset=len(m.pos)
                # Analytic normals ensure a tangent-continuous specular highlight.
                for ii,x in enumerate(local[i]):
                    for jj,y in enumerate(local[j]):
                        p=[0.,0.,0.]
                        p[a]=ext[a]*sign;p[i]=x;p[j]=y
                        normal=scale(basis[a],sign)
                        if rad:
                            begin=[min(l-rad,max(-l+rad,u)) for u,l in zip(p,ext)]
                            n=norm(sub(p,begin));p=add(begin,scale(n,rad))
                            normal=transform(n,basis)
                        t=add(center,transform(p,basis))
                        v=m.vertex(t,normal,(x/dims[i]+.5,.5-y/dims[j]),col)
                        if ii*jj:
                            h=len(local[j]);u=v-h-1
                            m.idx.extend((u,u+1,v,v,v-1,u) if sign>0 else (u,v,u+1,v,u,v-1))
    def spindle(self,k,p,axis,profile,color,n=36,ends=True):
        # Radius vs signed axial station; increasing axial coordinate produces an outer wall.
        direction=norm(axis)
        e=norm(cross(direction,(1,0,0) if abs(direction[0])<.82 else (0,1,0)))
        f=cross(direction,e)
        N=self.count(n,8)
        directions=[add(scale(e,cos(t)),scale(f,sin(t))) for t in loop(0,tau,N)]
        rows=[[add(add(p,scale(direction,u)),scale(d,r)) for d in directions] for u,r in profile]
        m=self.get(k)
        m.skin(rows,color,flip=True,periodic=True)
        if ends:
            m.face(rows[0],color,side=scale(direction,-1))
            m.face(rows[-1],color,side=direction)
    def cylinder(self,k,p,axis,r,h,col,n=26,bevel=0.):
        b=min(r*.99,h*.46,bevel)
        prof=[(-h*.5,r-b),(-h*.5+b,r),(h*.5-b,r),(h*.5,r-b)] if b else [(-h*.5,r),(h*.5,r)]
        self.spindle(k,p,axis,prof,col,n)
    def ellipsoid(self,k,p,r,col,b=mat(),n=22,steps=12):
        theta=loop(0,tau,self.count(n,8))
        rows=[[add(p,transform((cos(t)*cos(v)*r[0],sin(t)*r[1],cos(t)*sin(v)*r[2]),b)) for v in theta] for t in np.linspace(-pi*.5+.00025,pi*.5-.00025,self.count(steps,5)+1)]
        self.get(k).skin(rows,col,periodic=True)
    def decal(self,k,center,right,up,col='ffffff',uv=(0,0,1,1),side=None):
        # V axis down. Texture front is right x up.
        p=sub(sub(center,scale(right,.5)),scale(up,.5))
        u,v,a,b=uv
        self.get(k).quad(p,add(p,right),add(add(p,right),up),add(p,up),col,uv=((u,b),(a,b),(a,v),(u,v)),side=side)
    def save(self,path):
        parts=[(g,k,m) for (g,k),m in self.parts.items() if m.idx]
        with open(path+'.bin','wb') as f:
            f.write(b'JXC2'+struct.pack('<I',len(parts)))
            for g,k,m in parts:
                assert np.isfinite(np.asarray(m.pos)).all()
                f.write(string(g)+string(k))
                m.save(f)
        count=sum(len(m.idx)//3 for g,k,m in parts)
        print(path,len(parts),'material groups',count,'triangles')

