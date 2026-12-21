"""Periodic moulded vinyl, woven seat and a compact analytic underbody occlusion mask."""
from scipy.spatial import cKDTree
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
def store(h,name,scale):
    h=gaussian_filter(h,.68,mode='wrap')
    x=np.roll(h,1,1)-np.roll(h,-1,1)
    y=np.roll(h,1,0)-np.roll(h,-1,0)
    norm=np.stack((x*scale,y*scale,np.ones_like(h)),2)
    norm=norm/np.maximum(np.linalg.norm(norm,axis=2,keepdims=True),1.e-7)
    mat=np.stack((norm[:,:,0]*.5+.5,norm[:,:,1]*.5+.5,h),2)
    Image.fromarray(np.uint8(np.clip(mat,0.,1.)*255)).save('world/maps/'+name+'.png')
def texture():
    rng=np.random.default_rng(9449)
    n=512
    y,x=np.mgrid[:n,:n]
    nodes=rng.uniform(0,n,(2600,2))
    points=np.stack([x+gaussian_filter(rng.normal(size=x.shape),7,mode='wrap')*69,y+gaussian_filter(rng.normal(size=y.shape),5,mode='wrap')*56],2)
    d=cKDTree(nodes,boxsize=n).query(points,k=2)[0]
    grain=np.clip((d[:,:,1]-d[:,:,0])*.327,0.,1.)**.48
    store(.28+.52*grain+.152*rng.normal(size=x.shape),'hide_grain',1.6)
    weave=np.sin(np.pi*x/3.2)*np.sin(np.pi*y/4.)+.38*np.sin(.5*np.pi*y)+.36*np.cos(.5*np.pi*x+.6)
    store(.49+.26*weave+.18*rng.normal(size=x.shape),'seat_grain',.98)
def shadow():
    z,x=np.mgrid[-1.55:1.55:320j,-2.91:2.91:600j]
    h=np.exp(-((np.abs(x+.06)/2.32)**6+(np.abs(z)/.944)**4))
    a=1.-.72*h
    for xx in [-1.302,1.302]:
        for zz in [-.74,.74]:
            d=((x-xx)/.295)**2+((z-zz)/.18)**2
            a*=1.-.71*np.exp(-d)-.21*np.exp(-.36*d)
    pixels=np.full((320,600,4),16,dtype=np.uint8)
    pixels[:,:,3]=np.uint8(np.clip(1-a,0,1)*255)
    Image.fromarray(pixels).save('world/maps/contact.png')
if __name__=='__main__':texture();shadow()
