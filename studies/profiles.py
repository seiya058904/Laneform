"""Rectified luminance sampling for road-width and alignment QC, local annotations only."""
import numpy as np,cv2 as cv,json,csv
from regions import where,areas
sheets=['training','yard','exit','rail','lights','west','turn']
data=json.load(open('baseline/world/path.json',encoding='utf8'))
def old(x):return np.interp(x,*zip(*data['axis']))
# candidate centre clicks before checking gradients
marks=[(-300,24),(-140,27),(0,29),(100,31),(200,34),(320,35),(420,29),(520,20),(620,11),(700,4),(800,-6),(900,-16),(1000,-25),(1100,-32),(1200,-42),(1300,-51),(1400,-59),(1500,-66),(1650,-80),(1800,-92),(1900,-99),(2000,-108),(2100,-116),(2200,-125),(2500,-142)]
def approx(x):return np.interp(x,*zip(*marks))
def sample():
 out=[]
 for name in sheets:
  x,z,w,h,q=areas[name]
  im=cv.imread(str(where/(name+'-source.jpg')),0)
  lo,hi={'training':(-300,-50),'yard':(-40,0),'exit':(10,420),'rail':(430,970),'lights':(990,1440),'west':(1450,1990),'turn':(2000,2300)}[name]
  for i in range(lo,hi+1,10):
   u=np.arange(i-7,i+7,.25)
   v=np.arange(34,-34,-.25)[:,None]
   Y=(z-approx(u)-v)*q
   X=np.broadcast_to((x-u)*q,Y.shape)
   line=np.median(cv.remap(im,X.astype('f'),Y.astype('f'),cv.INTER_LINEAR),axis=1)
   out.append((i,line))
 tile=np.stack([a for _,a in out]).T
 m=cv.resize(tile.astype('uint8'),(len(out)*7,len(tile)*2),interpolation=cv.INTER_NEAREST)
 m=cv.cvtColor(m,cv.COLOR_GRAY2BGR)
 for j,(i,line) in enumerate(out):
  if i%100==0:cv.putText(m,str(i),(7*j,18),0,.43,(0,255,230),1)
  if i%50==0:
   print('%5d'%i,'ref %5.1f'%approx(i),' '.join('%3d'%k for k in line[104:169:4]))
   cv.line(m,(7*j,22),(7*j,30),(0,255,230))
  for v in [0,12.5,-12.5]:
   m[round((34-v)*8),7*j:7*j+6]=(30,175,70)
  m[round((34-old(i)+approx(i))*8),7*j:7*j+5]=(0,40,230)
 cv.imwrite('artifacts/audit/section.png',m)
 return out
if __name__=='__main__':sample()
