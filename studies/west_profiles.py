"""Inspect both planted and bare edges using tangent-aligned swaths for the final turn."""
import sys,cv2 as cv,numpy as np
from regions import areas,where
sys.path.insert(0,'creation')
from grade import SPLINE
def swath(name,lo,hi):
    x0,z0,w,h,q=areas[name]
    x=np.arange(lo,hi,.25)
    d=np.arange(27,-27,-.125)[:,None]
    z=SPLINE(x)+d
    image=cv.imread(str(where/(name+'-source.jpg')))
    strip=cv.remap(image,np.float32(np.broadcast_to((x0-x)*q,z.shape)),np.float32((z0-z)*q),cv.INTER_LANCZOS4)
    return strip
if __name__=='__main__':
    p=swath('west',1550,1980)
    t=swath('turn',1980,2222)
    s=np.hstack((p,t))
    for i in range(0,s.shape[1],200):
        cv.putText(s,str(1550+i//4),(i,17),0,.59,(0,255,244))
    for i in [-17.4,-12.6,-8.6,-5.06,-1.52,1.52,5.06,8.6,12.6,17.4]:
        y=round((27-i)*8)
        for x in range(0,s.shape[1],16):s[y,x:x+8]=(50,170,209)
    cv.imwrite('artifacts/audit/west-axis.jpg',cv.resize(s,(1750,362),interpolation=cv.INTER_AREA))
