"""Median proxies, separately scored from buildings and height. Local QA only."""
import sys,csv,json,math
from pathlib import Path
sys.path.insert(0,'creation')
import grade as g
from profiles import sample,old,approx,areas,where
import numpy as np,cv2 as cv
def audit():
 rows=[]
 for x,r in sample():
    if not any(a<=x<=b for a,b in [(20,510),(550,670),(850,950),(1215,1310),(1390,1440),(1480,2140)]):continue
    v=np.arange(34,-34,-.25)
    bright=(530<=x<=975) or 1140<=x<1320
    signal=(r-125 if bright else (67 if x<530 else 83)-r)
    weights=np.clip(signal,0,50)*(abs(v)<8)
    if weights.sum()<30:continue
    east=approx(x)+np.average(v,weights=weights)
    # hedges cast a partial northward shadow in the reference, report raw and compensated values
    z=east-(0 if bright else .48)
    rows.append([x,east,z,old(x),g.mid(x),old(x)-z,g.mid(x)-z,bright])
 with open(where/'median.csv','w',encoding='utf-8-sig',newline='') as f:
    w=csv.writer(f)
    w.writerow(['西m','原始带中心北m','估计中线北m','旧模型','新模型','旧偏差','新偏差','亮带'])
    w.writerows(rows)
 A=np.array(rows)
 for a,b in [(20,510),(550,950),(1215,1440),(1480,2140),(20,2140)]:
    m=A[(A[:,0]>=a)&(A[:,0]<=b)]
    def metric(k,s):return np.round(np.percentile(abs(m[:,k]-m[:,s]),[50,95,100]),2)
    print('x',a,b,'n',len(m),'old/new P50 P95 max',metric(3,2),metric(4,2),'raw',metric(3,1),metric(4,1))
 for name in ['yard','exit','rail','lights','west','turn']:
    x,z,w,h,q=areas[name]
    im=cv.imread(str(where/(name+'-source.jpg')))
    def line(fn,color,width):
        pts=np.array([[(x-i)*q,(z-fn(i))*q] for i in range(x-w,x+1)])
        cv.polylines(im,[np.round(pts).astype(np.int32)],False,color,width,cv.LINE_AA)
    line(old,(30,82,239),2)
    line(g.mid,(248,207,0),2)
    for d in [-12.6,12.6]:line(lambda x:g.mid(x)+d,(185,232,90),1)
    pts=np.array([[(x-i)*q,(z-j)*q] for t,i,j,a,n in g.route_nodes()])
    cv.polylines(im,[np.round(pts).astype(np.int32)],False,(10,237,253),2,cv.LINE_AA)
    for s,c,u in [('V1',(30,82,239),25),('V2',(248,207,0),105),('lane',(185,232,90),185),('drive',(10,237,253),285),('Esri World Imagery   /   local review',(230,230,230),396)]:
        cv.putText(im,s,(u,40),0,.72,(0,0,0),4,cv.LINE_AA)
        cv.putText(im,s,(u,40),0,.72,c,2,cv.LINE_AA)
    cv.imwrite(str(where/(name+'-compare.jpg')),im)
if __name__=='__main__':audit()
