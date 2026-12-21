from saloon import *
from grade import *
from form import *
import random
from collections import defaultdict

def pack(c):
    # Collapse 20+ painted/rubber/steel surfaces to one material with roughness + metallic attributes.
    group=defaultdict(Mesh)
    masses={'alloy':(.27,.73),'steel_brush':(.423,.64),'obsidian':(.23,.32),'trim':(.394,.19),'liner':(.79,.02),
        'coach':(.27,.09),'glass':(.121,.38),'windscreen':(.139,.39),'lens':(.142,.52),'red_glass':(.23,.25),'brake':(.194,.26)}
    for (_,k),m in c.parts.items():
        if k in ('exam_door','exam_roof','exam_plate','street_plate'):group['shell',k]=m;continue
        if k.startswith('mirror'):k='glass'
        part=group['shell','fleet_finish']
        a=len(part.pos)
        part.pos.extend(m.pos);part.normal.extend(m.normal);part.idx.extend([a+i for i in m.idx])
        for color,pos in zip(m.color,m.pos):
            p=masses.get(k,(.64,.067))
            if k in ['windscreen','glass']:
                color=mul('293742',.47+.87*smooth((pos[1]-.88)*1.8))
            if k=='lens':
                color=mul('8796a4',.78+.22*sin(29*pos[2]))
            if k=='coach':color=tuple(list(color[:3])+[1.])
            else:color=tuple(list(color[:3])+[0.])
            part.color.append(color);part.tex.append(p)
    c.parts=group
def smooth(t):
    return max(0.,min(1.,t))
def parked(s):
    rng=random.Random(819)
    colors={'white':'e8eae9','training':'ebebe6','black':'252731','silver':'929da6','ash':'686669','blue':'465875','brown':'625755'}
    for i,(x,y,z,yaw,col) in enumerate(s.drivers):
        vehicle='learner' if col=='training' else 'roadcar'
        if col in ['white','training'] and 220<z<299:
            vehicle='fleet' if (i%4 in [0,1,3] and not 146<x<155) else 'learner'
        if col=='black' and rng.random()>.52:col='blue'
        dims=(1.,1.,1.)
        if vehicle=='fleet':dims=(1.015,.994,1.026)
        if vehicle=='roadcar':dims=(rng.uniform(.96,1.08),rng.uniform(.97,1.065),rng.uniform(.984,1.044))
        if abs(z-mid(x))<=23:
            def h(u,v):return yroad(u,v-mid(u))
            ax,_,az=mat(yaw)
            pitch=atan((h(x+ax[0],z+ax[2])-h(x-ax[0],z-ax[2]))/2.)
            roll=atan((h(x+az[0]*.74,z+az[2]*.74)-h(x-az[0]*.74,z-az[2]*.74))/1.48)
        else:pitch=0.;roll=0.
        basis=mat(yaw,pitch,roll)
        s.instance(vehicle,'fleet_finish',(x,y,z),basis,dims,mul(colors[col],rng.uniform(.88,1.03)),340)
        p=(x,y,z)
        for xc,yc,l,h,w in [(-.079,.533,4.105,.719,1.664),(-.088,.539,4.501,.476,1.318),(-.249,1.066,2.097,.571,1.347),(-.244,1.385,1.359,.143,1.204)]:
            s.blocker(add(p,transform((xc*dims[0],yc*dims[1],0),basis)),(l*dims[0],h*dims[1],w*dims[2]),basis,'parked')
        if vehicle!='roadcar':
            s.blocker(add(p,transform((-.12,1.573*dims[1],0),basis)),(.305,.2,.675),basis,'parked')
        # Shallow contact plane on local slope; does not extend above the curb.
        m=s.mesh('underbody',x,z,range_m=215)
        m.face([add(p,transform((u*5.46*dims[0],.009,v*2.76*dims[2]),basis)) for u,v in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]],'ffffff',uv=[(0,0),(1,0),(1,1),(0,1)],side=(0,1,0))

