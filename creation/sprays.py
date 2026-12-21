"""Original botanical textures. Leaves and forks drawn in local twig space, no photos."""
from pathlib import Path
from math import *
import cv2 as cv
import random
import numpy as np
R=random.Random(39342)
u=R.uniform
S=1536
def v(a,l):return (cos(a)*l,sin(a)*l)
def add(p,q):return (p[0]+q[0],p[1]+q[1])
def point(p,a,l):return add(p,v(a,l))
def ivec(p):return (int(p[0]),int(p[1]))
def rgb(c,b):
 return tuple(min(255,max(0,int(a*b))) for a in c)+(255,)
def wood(im,p,q,i,b):
 cv.line(im,ivec(p),ivec(q),rgb((135,100,68),b),max(1,int(i)),cv.LINE_AA)
 cv.line(im,ivec(add(p,(0,-i*.22))),ivec(add(q,(0,-i*.16))),rgb((189,161,115),b),max(1,int(i*.31)),cv.LINE_AA)
def blade(im,p,a,l,r,b,tone,serr=0.):
 # One folded lamina, with an offset midrib, cut serrations and a light-facing side.
 bend=u(-.31,.31)
 side=u(-.55,.55)
 w=v(a+pi/2,1.)
 def f(t,d):
  x=point(p,a,t*l)
  z=bend*sin(t*2.16)*t*l + r*d
  return add(x,(w[0]*z,w[1]*z))
 def radius(t,j):
  return (sin((t**u(.8,1.2))*pi)**.83)*(1+j*side*.5)*(.93+.15*cos(3*t))
 y=R.choice([-1,1])
 for j in (-1,1):
  pts=[f(k/22.,j*radius(k/22.,j)*(1.-serr*(k%2))) for k in range(23)]
  pts+=[f(k/22.,-.025*j) for k in range(22,-1,-1)]
  cv.fillPoly(im,[np.int32(pts)],rgb(tone,b*(1.+.132*j*y)),lineType=cv.LINE_AA)
  if l>68:
   for k in (.19,.32,.46,.57,.68):
    cv.line(im,ivec(f(k,0)),ivec(f(k+.16,j*.86*radius(k+.16,j))),rgb(tone,b*(1.09+.102*j*y)),1,cv.LINE_AA)
 cv.polylines(im,[np.int32([f(k/12.,0) for k in range(12)])],False,rgb(tone,b*1.19),max(1,int(.011*l)),cv.LINE_AA)
def spray(im,p,a,l,thick,n,kind=0,depth=0,shade=1.):
 broad=kind in (0,1,2,4)
 tone=(222,233,188) if kind!=2 else (248,245,222)
 slope=u(-.28,.28)
 for i in range(n):
  t=(i+1)/n
  A=a+slope*t+u(-.09,.09)
  q=point(p,A,l/n)
  wood(im,p,q,thick*(1.-.76*t),.75+.22*t)
  p=q
  s=(-1 if i%2 else 1)
  if depth>0:
   G=A+s*(u(.72,1.11) if depth==1 else u(.78,1.19))*(1.-.28*t)
   length=l*(.417 if depth==1 else .463)*(1.12-.55*t)*u(.82,1.21)
   spray(im,p,G,length,thick*.44,R.randrange(5,9),kind,depth-1,shade*u(.75,1.16))
  else:
   nn=1 if broad else 7
   for k in range(nn):
    angle=A+(s if broad else R.choice([-1,1]))*u(.55,1.28)*(1.15-.32*t)
    length=(S*(.077 if kind==0 else .058 if kind==1 else .054 if kind==2 else .049 if kind==4 else .039))*u(.62,1.235)
    width=length*u(.17,.433) if broad else length*u(.031,.064)
    petiole=length*(.145 if broad else .08)
    start=point(p,angle,petiole)
    wood(im,p,start,2.,.94)
    blade(im,start,angle+u(-.21,.21),length,width,shade*u(.62,1.13)*(.8+t*.32),tone,.085 if kind in (0,1) else 0.)
def tuft(im):
 for i in range(390):
  x=R.uniform(.09,.91)*S
  p=(x,.96*S)
  dx=u(-.24,.24)*S*(1.-abs(x/S-.5))
  h=S*u(.45,.84)*(1.-abs(x/S-.5))
  a=atan2(-h,dx)
  length=hypot(h,dx)
  bend=u(-.45,.38)
  radius=u(.0027,.0073)*S
  color=(190+R.randrange(-16,40),224,160+R.randrange(-23,50))
  light=u(.53,1.32)
  def f(t,z):return add(point(p,a+bend*t,length*t),v(a+pi/2,radius*z*(1.-t*t)))
  for k in range(6):
   pts=[f(t/6,j) for t,j in [(k,-1),(k,1),(k+1,1),(k+1,-1)]]
   cv.fillPoly(im,[np.int32(pts)],rgb(color,light*(.38+.102*k)),lineType=cv.LINE_AA)
def main():
 dst=np.zeros((2048,3072,4),np.uint8)
 for k in range(6):
  im=np.zeros((S,S,4),np.uint8)
  if k==5:tuft(im)
  else:
   if k in (2,4):
    for j in range(7 if k==4 else 5):
     p=(u(.22,.78)*S,.932*S)
     spray(im,p,-pi*.5+u(-.22,.22),u(.5,.76)*S,14,R.randrange(10,17),k,1,u(.69,1.09))
   else:
    spray(im,(.5*S,.97*S),-pi*.5,.799*S,28.,10 if k!=3 else 9,k,2)
    for j in [-1,1]:
     spray(im,(.5*S,.813*S),-pi*.5+j*u(.361,.883),u(.365,.584)*S,12,11,k,1,.93)
   # Fit botanical bounding box to a two percent gutter.
   rect=cv.boundingRect(im[:,:,3])
   x,y,w,h=rect
   im=cv.copyMakeBorder(im[y:y+h,x:x+w],24,24,24,24,cv.BORDER_CONSTANT)
  # Preserve colour in subpixel alpha. Padding protects the outer silhouette at mip transitions.
  im=cv.resize(im,(1024,1024),interpolation=cv.INTER_AREA)
  mask=im[:,:,3].astype('f')/255.
  rgb0=im[:,:,:3].astype('f')/np.maximum(mask[:,:,None],.35)
  rgb0=np.clip(rgb0,0,255).astype('uint8')
  for i in range(4):
   rgb0=np.where((mask>0.2)[:,:,None],rgb0,cv.dilate(rgb0,np.ones((3,3),'uint8')))
   mask=cv.dilate(mask,np.ones((3,3),'uint8'))
  im[:,:,:3]=np.where(mask[:,:,None]>.01,rgb0,(154,177,124))
  im[:,:,3]=np.clip(im[:,:,3].astype('f')*1.1,0,255)
  print(k,round(np.mean(im[:,:,3]/255),3))
  x=(k%3)*1024;y=k//3*1024
  dst[y:y+1024,x:x+1024]=im
 cv.imwrite('world/maps/leaf.png',cv.cvtColor(dst,cv.COLOR_RGBA2BGRA))
 small=cv.resize(dst,(960,640),interpolation=cv.INTER_AREA)
 bg=np.uint8(small[:,:,:3]*small[:,:,3:4].astype('f')/255+(1.-small[:,:,3:4]/255)*48)
 cv.imwrite('artifacts/audit/sprays.jpg',cv.cvtColor(bg,cv.COLOR_RGB2BGR))
if __name__=='__main__':main()
