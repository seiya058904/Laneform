"""Detect dark evergreen slashes in the winter survey by main road station and shoulder.
Output approximate centres only. Seasonal colour, shade and individual plant sizes are uncertain.
"""
import numpy as np, cv2, csv, sys
sys.path.insert(0,"creation")
from regions import where,areas
from grade import SPLINE
from scipy.ndimage import gaussian_filter, label
from pathlib import Path
def capture():
 out=[]
 fig=[]
 for name,a,b in [('exit',-16,419),('rail',418,535),('lights',1000,1473),('west',1470,2005),('turn',2000,2180)]:
  x,z,w,h,q=areas[name]
  image=cv2.imread(str(where/(name+'-source.jpg')))
  for side in [1,-1]:
   u=np.arange(a,b,.25)
   d=np.arange(17.75,12.11,-.25)[:,None]
   Y=(z-SPLINE(u)-side*d)*q
   X=np.broadcast_to((x-u)*q,Y.shape)
   im=cv2.remap(image,X.astype('f'),Y.astype('f'),cv2.INTER_LINEAR)
   b_,g,r=cv2.split(im.astype('f'))
   # Exclude neutral pavement and washout
   field=gaussian_filter(.41*g+.34*r+.25*b_,1.)
   ridge=gaussian_filter(np.clip((101-field)*.031+(g-r)*.027+.24,0,1),[1.2,2.3])
   cut=(ridge>.52)&(d<17.55)&(d>12.35)
   m,n=label(cut)
   for j in range(1,n+1):
    J,I=np.where(m==j)
    if np.ptp(I)<27 or len(I)<142:continue
    a0,hi=u[min(I)],u[max(I)]
    if hi-a0>25:continue
    grad,off=np.polyfit(u[I]-(a0+hi)/2.,d[J,0],1)
    if not .065<abs(grad)<.49:continue
    out.append((a0,hi,side,round(off,2),round(grad,3),round(len(I)/16,2)))
    for i in range(min(I),max(I)+1):
     j=round((17.75-(grad*(u[i]-(a0+hi)/2)+off))*4)
     if 0<=j<len(im):im[j,i]=(50,220,255)
   draw=np.zeros((42,2280,3),'uint8')
   draw[:len(im),:len(u)]=im
   for i in range(a,b):
    if i%50:continue
    cv2.putText(draw,str(i),(int((i-a)*4),36),0,.41,(162,238,245))
   fig.append(draw)
 cv2.imwrite('artifacts/audit/hedge.png',np.concatenate(fig,axis=0))
 out.sort()
 with open('studies/hedges.csv','w',newline='') as f:
  writer=csv.writer(f);writer.writerow(('x0','x1','side','d','gradient','area'));writer.writerows(out)
 print(len(out),'likely evergreen diagonals')
if __name__=='__main__':capture()
