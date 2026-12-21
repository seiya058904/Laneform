"""Run from project root. Read every decoded frame and audit road ROI at 4 Hz."""
import glob,cv2 as c,numpy as np,csv,json
v=c.VideoCapture(glob.glob('D:/下载/Record_2026-12-21-09-20*.mp4')[0])
nodes=json.load(open('world/path.json',encoding='utf8'))['nodes']
T,X,Z,A,S=zip(*nodes)
n=0;last=None;t0=0
f=open('report/flow.csv','w',newline='',encoding='utf-8-sig')
w=csv.writer(f);w.writerow(['录屏秒','帧号','平均灰度变化','有效轨迹','水平中位位移px','垂直中位位移px','西m插值','北m插值','航向插值','上一锚点'])
d=[]
while True:
 ok,b=v.read()
 if not ok:break
 n+=1;t=v.get(c.CAP_PROP_POS_MSEC)/1000
 g=c.cvtColor(b[329:460,112:620],c.COLOR_BGR2GRAY)
 if n>1:d.append((c.absdiff(g,prev).mean(),round(t,3)))
 prev=g
 if t<t0:continue
 t0+=.25
 if last is not None:
  p=c.goodFeaturesToTrack(last,140,.015,6)
  vel=np.empty((0,2))
  if p is not None:
   q,st,e=c.calcOpticalFlowPyrLK(last,g,p,None)
   vel=(q-p).reshape(-1,2)[(st.ravel()==1)&(e.ravel()<20)]
  w.writerow([round(t,3),n,round(c.absdiff(g,last).mean(),2),len(vel),*(np.median(vel,0).round(2) if len(vel) else ['','']),*([round(np.interp(t,T,a),2) for a in [X,Z,A]]+[S[np.searchsorted(T,t,side='right')-1]] if 94<=t<=403 else ['','','','非行驶'])])
 last=g
print('decoded',n,'duration',t)
print('top changes',[(round(float(i),1),j) for i,j in sorted(d,reverse=True)[:20]])

