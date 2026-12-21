"""Constrained multi-frame camera fit from manually matched Warren nodes.
Pixels measured on the private 636x358 footage crop; no license plate tracks used.
All residuals are image space. The printed values depend on gauge and scene priors.
"""
import sys,json,math
sys.path.insert(0,'creation')
from rail import *
from scipy.optimize import least_squares
import numpy as np
from pathlib import Path

# t, upper chord - left portal points then I, II, ... (left-right)
# Intervals of the far panels are uncertain under rear-view mirror.
OBS={
    231.48:[(-1,202,128),(0,219,124),(.5,232,160),(1,245,128),(1.5,262,161)],
    233.48:[(-1,167,111),(0,187,108),(.5,206,156),(1,222,114),(1.5,244,158),(2,261,117),(2.5,282,159),(3,297,119),(3.5,307,160),(4.5,334,161),(5.5,355,162),(6.5,373,163)],
    234.48:[(-1,120,98),(0,150,94),(.5,174,151),(1,197,101),(1.5,230,155),(2,248,106),(2.5,276,157),(3,292,110),(3.5,313,159)],
}
T=list(OBS)
def evaluate(pars,baseline=False,debug=False):
    intercept,skew,kind,y=TRACKS[0]
    span=Railway(intercept,skew,kind,y)
    f,x0,v,acc,base,deck,top,centre_d,half,panel,u0,z0,cam_h=pars
    res=[]; repro=[]
    for t,pts in OBS.items():
        dt=t-233.48
        x=x0+dt*v+.5*dt*dt*acc
        delta=mid(x)+centre_d
        C=np.array([x,pave(x,centre_d)+cam_h,delta])
        forward=np.array(mat(heading(x),math.atan(.5*(trench(x+1)-trench(x-1))))[0])
        across=np.array(mat(heading(x))[2])
        up=np.cross(across,forward)
        if debug:print('t',t,'x',round(x,2))
        for idx,U,V in pts:
            off=half if idx>=0 else -half
            p=span.point(base+max(0,idx)*panel,off,(top if idx%1==0 else deck)-y)
            Q=np.array(p)-C
            dep=Q@forward
            u=u0+f*(Q@across)/dep
            j=z0-f*(Q@up)/dep
            if debug:print(idx,(U,V),np.round([u,j],1))
            res.extend([(u-U)/3,(j-V)/2.7])
            repro.append([t,idx,U,V,float(u),float(j)])
    if baseline:return repro
    # The profile, speed and heading are regularizers. A 720-pixel phone recording
    # of a cropped dash video does not calibrate absolute distance or height.
    res.extend([(x0+5.8*v+.5*5.8**2*acc-714.)/9.,(v-15.)/4.,acc/.84,(centre_d-6.83)/1.06,(half-4.25)/.43,(panel-12.2)/.48,(cam_h-1.28)/.16,(u0-325)/8,(z0-187)/6,(deck-1.1)/1.35,(top-deck-9.6)/1.5,(base+41.)/6.,(f-365)/95.])
    return res
p0=np.array([376.,605.,16.,0.,-41.,1.,10.,6.83,4.25,12.22,325.,187.,1.28])
if __name__=='__main__':
    sol=least_squares(evaluate,p0,loss='soft_l1',f_scale=1.5)
    repro=evaluate(sol.x,True,True)
    def stats(repro):
        U=np.array(repro)[:,2:]
        e=np.linalg.norm(U[:,:2]-U[:,2:],axis=1)
        return np.percentile(e,[50,85,95]).round(2)
    print(sol.x,stats(repro))
    Path('artifacts/audit/rail-fit.json').write_text(json.dumps(dict(params=list(sol.x),obs=repro,percentiles_px=list(stats(repro))),indent=1))

