"""Estimate centreline from bilateral lane-paint ridges, then compare with both model generations.
Openings and bridges without bilateral observations are excluded. Residuals are fits, not GPS errors.
"""
import sys,cv2 as cv,numpy as np,json,csv
from regions import areas,where
sys.path.insert(0,'creation')
import grade
from scipy.ndimage import gaussian_filter1d
from scipy.signal import find_peaks
from shapely.geometry import Polygon, Point
from course import plans
centres=json.load(open('baseline/world/path.json',encoding='utf8'))['axis']
def old(x):return np.interp(x,*zip(*centres))
def measure():
 rows=[]
 for name,a,b in [('exit',26,406),('rail',426,974),('lights',1000,1457),('west',1468,1986),('turn',1994,2180)]:
    X,Z,W,H,q=areas[name]
    image=cv.imread(str(where/(name+'-source.jpg')),cv.IMREAD_GRAYSCALE)
    d=np.arange(15,-15,-.1)
    for x in range(a,b,12):
        if (1120<x<1216 or 1321<x<1390 or 682<x<873 or 88<x<128):continue
        u=np.arange(x-6,x+6,.164)
        z=grade.SURVEY(u)+d[:,None]
        raw=cv.remap(image,np.float32(np.broadcast_to((X-u)*q,z.shape)),np.float32((Z-z)*q),cv.INTER_LANCZOS4).astype('f')
        contrast=raw-gaussian_filter1d(raw,4.5,axis=0)
        edge=np.percentile(contrast,85,axis=1)
        peaks=find_peaks(edge,distance=6,height=5.78,prominence=5.12)[0]
        # Broad sign/epoch prior to resolve a whole-lane ambiguity. All peaks selected from the image.
        prior=-1.35 if x<=524 or x>=1360 else .54 if x<995 else -.34 if x<1133 else .56
        mids=[];ds=[];pairs=[]
        for radius in (5.11,8.61,12.31):
            uv=[]
            for sign in (-1,1):
                band=[k for k in peaks if abs(d[k]-prior-radius*sign)<1.24]
                if not band:break
                k=max(band,key=lambda i:edge[i])
                uv.append(d[k])
            if len(uv)==2 and abs((uv[1]-uv[0])*.5-radius)<.76:
                mids.append(np.mean(uv));ds.append(.5*(uv[1]-uv[0]));pairs.append([round(c,2) for c in uv])
        if len(mids)<1 or max(mids)-min(mids)>.84:continue
        reference=float(grade.SURVEY(x)+np.median(mids))
        rows.append([x,name,round(reference,3),len(mids),str(pairs),*[round(f(x)-reference,3) for f in [old,grade.SURVEY,grade.mid]]])
 with open('report/stripe-residuals.csv','w',encoding='utf-8-sig',newline='') as f:
    w=csv.writer(f);w.writerow(['x_m','survey','ridge_mid_z','stripe_pairs','relative_pair_offsets','V1_z_error','V2_hedge_axis_error','V2_z_error']);w.writerows(rows)
 for a,b in [(0,2200),(0,500),(500,1015),(1020,1440),(1460,2190)]:
    rr=np.array([r[-3:] for r in rows if a<=r[0]<=b])
    print(a,b,len(rr),np.round(np.percentile(abs(rr),[50,95,100],axis=0),3).tolist())
def swept():
 from shapely.affinity import translate,rotate
 p,_=plans()
 mask=p[p[:,3]>2174]
 for X in np.arange(2181.6,2183.6,.2):
    rect=Polygon([(-2.36,-.854),(2.16,-.854),(2.16,.854),(-2.36,.854)])
    geo=[translate(rotate(rect,yaw*180/np.pi,origin=(0.,0.)),xoff=x+X-2182.385,yoff=z-grade.mid(x)) for x,z,yaw in mask[:,[3,5,6]]]
    for_a=Polygon([(2160,-1.52),(2182.,-1.52),(2182.,1.52),(2160,1.52)]).buffer(-1.11).buffer(1.11)
    for_b=Polygon([(2190.92,-1.52),(2197.16,-1.52),(2197.16,1.52),(2190.92,1.52)]).buffer(-1.28).buffer(1.28)
    print(round(X,3),round(min(g.distance(for_a) for g in geo),2),round(min(g.distance(for_b) for g in geo),2))
if __name__=='__main__':measure();swept()
