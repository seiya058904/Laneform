"""Tree library. Curved leader, scaffold limbs, radial secondary shoots and bent leaf sprays.
Each mesh has shared LOD index buffers. Coordinates in metres, full-size trees 10 m nominal.
"""
from form import *
from scipy.spatial import cKDTree
import random
from collections import namedtuple
Tree=namedtuple('Tree','stem spread crown n taper leaf shoot')
SPECS={'poplar':Tree(.116,1.76,2.31,30,.42,1,.785),'plane':Tree(.193,3.68,2.412,21,.21,0,1.072),
 'maple':Tree(.182,3.298,2.481,17,.16,1,1.13),'plum':Tree(.157,3.322,2.148,24,.155,1,1.012),
 'pine':Tree(.146,2.661,1.085,46,.91,3,1.035),'willow':Tree(.208,3.485,2.517,20,.368,1,.962)}
up=(0,1,0)
def out(a,b=0.):return (cos(a)*cos(b),sin(b),sin(a)*cos(b))
def colour(rgb,a=1.):return tuple(float(min(.99,max(0,c*a))) for c in rgb[:3])+(1.,)
def frond(m,origin,u,w,k,nor,shade,flat=False,twist=.113):
    # Each cluster bends along its midrib. Ambient visibility + diffuse normals track the crown.
    nx=norm(nor)
    v=cross(w,u)
    v=scale(v,twist*math.sqrt(max(.1,dot(u,u)))/max(.001,math.sqrt(dot(v,v))))
    verts=(0.,1.) if flat else (0.,.47,1.)
    base=len(m.pos)
    for i,y in enumerate(verts):
        mid=add(origin,scale(u,y))
        for j,x in enumerate((0.,1.)):
            side=scale(w,x-.5)
            curl=scale(v,sin(pi*y)*.81+(x-.5)*(.48-y))
            pos=add(add(mid,side),curl)
            n=norm(add(nx,add(scale(side,.45),scale(u,.32*(y-.4)))))
            uv=(((k%3)+x)/3.,((k//3)+1.-y)/2.)
            m.vertex(pos,n,uv,colour(shade,.75+.31*y))
        if i:
            q=base+2*(i-1)
            m.idx.extend((q,q+1,q+2,q+1,q+3,q+2))
def branch(tree,seed):
    R=random.Random(seed)
    u=R.uniform
    dim=SPECS[tree]
    pine=tree=='pine'
    pillar=tree=='poplar'
    willow=tree=='willow'
    plum=tree=='plum'
    leader=[]
    limbs=[]
    sprouts=[]
    sprays=[]
    distant=[]
    # Slight inclination and annual, nonperiodic growth around the main trunk.
    drift=out(u(0,tau))
    lean=u(.117,.382) if not pillar else .176
    for k in range(dim.n+1):
        y=dim.crown+(8.91-dim.crown)*(k/dim.n)
        leader.append(add(add(scale(drift,lean*(y*.1)**1.32),(u(-.038,.043),y,u(-.024,.049))),scale(out(1.261*y),.054)))
    path=[(0,-.124,0),(.003,.041,0),(-.002,.25,.021),(.012,1.14,.018)]+leader
    radii=[dim.stem*v for v in (1.64,1.399,1.091,1.)]+[dim.stem*(1.-.963*(k/dim.n))**1.04 for k in range(dim.n+1)]
    for i in range(6):
        a=i*tau/6+u(-.45,.46)
        e=out(a)
        p=scale(e,dim.stem*u(.35,.811))
        q=scale(e,dim.stem*u(1.813,3.423))
        sprouts.append(([add(p,(0,.339,0)),mix(add(p,(0,.109,0)),q,.41),add(q,(0,-.047,0))],[dim.stem*f for f in (.658,.47,.105)]))
    az=u(0,tau)
    for j,base in enumerate(leader):
        t=j/dim.n
        az+=u(2.07,2.69)
        # Caliper tapers faster on young twigs. Branch widths follow an ellipsoidal envelope.
        aspect=(1.-.915*t**1.87)**dim.taper*(1 if pine or pillar else min(1.,.749+1.45*t))
        reach=dim.spread*aspect*u(.63,1.04)
        h=(1.-t)*u(1.18,2.71)+u(.035,.613)
        if pillar:h=u(1.63,3.46)*(1.-t*.83)
        if pine:h=u(-.34,.517)+t*.533
        radius=dim.stem*(.487 if not pine else .277)*u(.7,1.)*(1.-.79*t)
        axis=out(az)
        bow=u(-.247,.328)
        bend=u(.07,.29) if not pine else u(-.214,-.09)
        nodes=[base]
        for i in range(1,6):
            b=i/5
            unit=out(az+bow*b+u(-.038,.037))
            tip=add(base,add(scale(unit,b*reach),(0,h*(b+bend*sin(pi*b))+u(-.12,.128),0)))
            nodes.append(tip)
        limbs.append((nodes,[radius*v for v in (1.,.823,.659,.47,.283,.106)]))
        for i in range(1 if pine else 2,6):
            b=i/5
            pt=nodes[i]
            sign=(-1)**(j+i)
            alpha=az+sign*u(.448,1.398)
            slope=u(-.27,.61) if pine else u(.479,1.29) if pillar else u(-.241,1.033)
            side=out(alpha,slope)
            wide=(.613+.36*(1.-b)) if pillar else 1.079
            lng=u(.526,1.103)*wide*(1.-t*.23)
            end=add(pt,scale(side,lng))
            if willow:end=add(end,(0,-b*.72,0))
            branchlet=[pt,add(mix(pt,end,.58),(u(-.096,.112),u(.014,.211),u(-.093,.112))),end]
            sprouts.append((branchlet,[max(.013,.39*radius),.014,.0049]))
            v0=u(.765,1.145)
            clump=[]
            for k in range(3 if pine else 6 if not pillar else 4):
                theta=alpha+u(-1.951,1.873)
                d=out(theta,u(-.11,1.52) if not willow else u(-1.529,.179))
                start=mix(branchlet[k%2],branchlet[1+k%2],u(.28,1.09))
                span=dim.shoot*u(.727,1.216)
                width=span*u(.768,1.064)
                if start[1]>8.674 and d[1]>.36:d=norm((d[0],d[1]*.67,d[2]))
                side=norm(cross(out(theta+1.57,u(-1.292,1.42)),d))
                side=norm(add(scale(side,.612),scale(out(theta+1.57),.838 if k%2 else -.86)))
                side=norm(sub(side,scale(d,dot(side,d))))
                card=(start,scale(d,span),scale(side,width),dim.leaf,v0*u(.746,1.162))
                sprays.append(card)
                clump.append(len(sprays)-1)
            if not pine or i%2 or t>.86:
                distant.append(clump[-1])
    # Approximate hemispherical occlusion per spray. Outer and high leaves are usually lighter.
    pts=np.asarray([add(a,scale(b,.55)) for a,b,*_ in sprays])
    neighbors=cKDTree(pts).query_ball_point(pts,2.65)
    normals=[]
    shades=[]
    for i,(p,idx) in enumerate(zip(pts,neighbors)):
        rays=pts[idx]-p
        lengths=np.linalg.norm(rays,axis=1)+.092
        incoming=(rays[:,1]/lengths*.48+.52)/lengths
        sky=np.exp(-np.sum(incoming)*(.012 if pillar else .023))
        radial=p-np.array([0.,5.762 if not pine else 4.61,0.])
        radial[1]*=.54
        normal=norm(add(add(scale(norm(radial),.51),scale(norm(-np.sum(rays,axis=0)),.91)),(0,.308,0)))
        normals.append(normal)
        shades.append(.911*(.315+.685*sky)*(.621+p[1]*.044)*sprays[i][-1])
    levels=[]
    for lod in range(3):
        b=Shop()
        color='d2cbb6' if pillar else 'b2ada0' if plum else 'ada892' if pine else 'c3baa6'
        ids=sorted(set([0,1,2,3]+list(range(4,len(path),[1,3,9][lod]))+[len(path)-1]))
        if lod==2:ids=[0,4,len(path)//2,len(path)-1]
        b.tube('bark',[path[k] for k in ids],.1,color,(1,0,0),[14,8,5][lod],radii=[radii[k] for k in ids],caps=lod==0)
        if lod<2:
            for limb,r in limbs:
                idxs=[0,1,2,3,4,5] if not lod else [0,2,5]
                b.tube('bark',[limb[k] for k in idxs],.1,color,n=7 if lod==0 else 4,radii=[r[k] for k in idxs])
        else:
            for limb,r in limbs[::3]:
                b.tube('bark',[limb[0],limb[-1]],.08,color,n=3,radii=[r[0],.013])
        if lod==0:
            for p,r in sprouts:
                b.tube('bark',p,.013,color,n=5,radii=r)
        m=b.get('canopy')
        for i in range(len(sprays)) if lod!=2 else distant:
            pos,v,w,k,shade=sprays[i]
            n=normals[i]
            a=shades[i]
            if lod==2:
                pos=add(pos,scale(v,-.36))
                v=scale(v,1.93);w=scale(w,1.931)
                a*=1.12
            frond(m,pos,v,w,k,n,(a,a,a),lod>0)
        levels.append([b.get('bark'),m])
    return levels
def bundle(f,part,levels,metric):
    base=levels[0]
    indices=[]
    for m in levels[1:]:
        indices.append(np.int32(m.idx)+len(base.pos))
        for attr in ('pos','normal','tex','color'):getattr(base,attr).extend(getattr(m,attr))
    f.write(string(part)+struct.pack('<I',len(indices)))
    for d,index in zip(metric,indices):
        f.write(struct.pack('<f',d)+packed(index.astype('<i4').tobytes()))
    base.save(f)
def topiary(seed,clipped=False,tuft=False):
    r=random.Random(seed)
    u=r.uniform
    cards=[]
    n=6 if tuft else 92 if clipped else 108
    for i in range(n):
        theta=i*tau*.381966
        A=out(theta)
        side=out(theta+pi*.5)
        if tuft:
            base=scale(A,u(.0,.33))
            length=u(.11,.22)
            cards.append((add(base,(0,-.02,0)),add((0,length,0),scale(A,length*.125)),scale(side,length*1.624),5,norm(add(A,up)),u(.63,1.02)))
            continue
        y=u(.016,.803) if i>=12 else u(-.092,.232)
        slope=u(.668,1.534) if y>.55 else u(.136,1.233)
        if clipped:
            az=theta
            dist=.5/max(abs(A[0]),abs(A[2]))
            off=dist*u(.457,.872)
            p=add(scale(A,off),(0,y,0))
            limit=dist-off
            v=add(scale(A,min(u(.146,.43)*cos(slope),limit+.049)),(0,min(.24+.241*sin(slope),1.-y+u(-.062,.08)),0))
            width=u(.283,.56)
        else:
            radius=.49*max(.32,max(0.,1.-(2.*y-1.)**2)**.5)
            p=add(scale(A,radius*u(.172,.763)),(0,y*.927,0))
            v=add(scale(A,min(.516-hypot(p[0],p[2]),(.71-y*.56)*cos(slope))),(0,min(.293+.16*sin(slope),1.-y+u(-.071,.129)),0))
            width=u(.319,.524)
        n0=norm(add(A,scale(up,y*2-1.14 if y<.7 else 1.46)))
        w=add(scale(side,width),scale(up,u(-.174,.146)))
        cards.append((p,v,w,4 if clipped else 2,n0,u(.572,.937)*(.493+.737*y)))
    levels=[]
    for i in range(3):
        m=Mesh()
        for p,v,w,k,n0,val in cards[::[1,3,9][i]]:
            t=[1.,1.274,1.866][i]
            frond(m,add(p,scale(v,(1-t)*.48)),scale(v,t),scale(w,t),k,n0,(val,val,val),i>0)
        levels.append(m)
    return levels
def sprig(seed):
    r=random.Random(seed)
    sections=[]
    for i in range(7):
        a=i*tau/7
        foot=scale(out(a),r.uniform(.116,.316))
        p=add(foot,(0,-.04,0))
        q=add(foot,(r.uniform(-.071,.06),.144,r.uniform(-.071,.07)))
        t=add(q,scale(out(a+r.uniform(-1.,1.),r.uniform(.771,1.281)),r.uniform(.164,.388)))
        sections.append([p,q,t])
        for k in (-1,1):
            end=add(q,scale(out(a+k*1.24,1.14),.326))
            sections.append([q,mix(t,end,.55),end])
    levels=[]
    for lod in range(3):
        b=Shop()
        for i,pts in enumerate(sections):
            if i%3 and lod>0 or i>=12 and lod==2:continue
            if lod:pts=[pts[0],pts[2]]
            rad=.025 if i%3==0 else .013
            b.tube('bark',pts,.014,'94815a',n=5 if not lod else 3,radii=[rad,rad*.684,.006] if not lod else [rad,.011])
        levels.append(b.get('bark'))
    return levels
VARIANTS={'poplar':3,'plane':3,'maple':2,'plum':2,'pine':2,'willow':1}
def main():
    out={}
    for i,(kind,n) in enumerate(VARIANTS.items()):
        for variant in range(n):
            path=kind+str(variant)
            levels=branch(kind,1851+i*912+variant*107)
            for j,name in enumerate(('bark','canopy')):
                out[path+'_'+name]=([l[j] for l in levels],[.015,.103])
            print(path,*[sum(len(m.idx)//3 for m in l) for l in levels],flush=True)
    # Several basal stems and timber forks survive under a top-trimmed hedge.
    out['hedgewood']=(sprig(3567),[.012,.045])
    for k in range(2):out['buxus'+str(k)]=(topiary(394+k,True),[.007,.033])
    out['yew']=(topiary(767),[.009,.036])
    out['meadow']=(topiary(125,tuft=True),[.005,.018])
    with open('world/geo/plants.bin','wb') as f:
        f.write(b'JXL1'+struct.pack('<I',len(out)))
        for k,(ms,metric) in out.items():bundle(f,k,ms,metric)
if __name__=='__main__':main()
