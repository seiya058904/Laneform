import json,math,cv2,numpy as np
from PIL import Image,ImageDraw,ImageFont
axis=[[-400,23],[90,30],[305,36],[360,35],[440,30],[600,3],[680,-4],[820,-16],[900,-23],[1170,-49],[1350,-64],[1650,-78],[1770,-88],[2000,-110],[2225,-129],[2700,-155]]
def mid(x):return float(np.interp(x,*zip(*axis)))
def height(x):return -6.65*min(1,max(0,(x-480)/205,(0))) * min(1,max(0,(1050-x)/245))
# time, west, absolute north for campus / offset north for roadway, camera heading degrees
nodes=[
(94,168,258,-90,'考试车位'),(98,163,251,-160,'左转出位'),(103,133,251,-180,'停车通道'),(111,102,251,-180,'岗亭前'),(115,95,246,-105,'右转'),(120,95,225,-90,'综合楼北端'),(130,95,183,-90,'学校区域'),(143,95,127,-90,'黄格栅'),(152,95,91,-90,'校内横道'),(161,95,66,-90,'道闸'),(167,95,56,-90,'右转牌'),(171,101,50,-20,'辅路'),(175,116,17,-18,'分流岛'),(181,148,10,1,'汇入'),(190,208,10,1,'右车道'),(200,290,6.5,1,'限速60'),(212,416,6.5,-6,'公交站'),(225,555,6.5,-6,'下坡'),(235,665,6.5,-6,'东桁架'),(241,736,6.5,-6,'下穿'),(246,801,6.5,-6,'西桁架'),(255,920,6.5,-6,'上坡'),(270,1118,6.5,-5,'信号前'),(276,1171,6.5,-5,'信号路口'),(281,1220,6.5,-5,'出口横道'),(292,1350,6.5,-5,'第二过街口'),(303,1485,3,-5,'内道'),(315,1640,3,-5,'直线预告'),(325,1775,3,-4,'直线起点'),(333,1875,3,-4,'直线结束'),(344,2015,3,-4,'指路牌'),(351,2100,3,-4,'信号前'),(359,2187,3,-4,'掉头口'),(362,2193,0,-90,'掉头'),(366,2187,-7,-184,'回正'),(373,2148,-6.5,-184,'返程中道'),(382,2068,-6.5,-184,'返程标牌'),(388,2012,-6.5,-184,'靠边口令'),(395,1968,-10,-184,'右移'),(403,1944,-10.55,-184,'停车')]
data=[[t,x,round(z+(mid(x) if t>=175 else 0),3),a,s] for t,x,z,a,s in nodes]
json.dump(dict(axis=axis,nodes=data),open('world/path.json','w',encoding='utf8'),ensure_ascii=False,indent=1)
with open('report/points.csv','w',encoding='utf-8-sig') as f:
 print('录屏秒,场景,西m,北m,高m,从西向北角度,WGS84估计经度,纬度,依据',file=f)
 for t,x,z,a,s in data:print(t,s,x,z,round(height(x),2),a,round(116.2957-x/85600,6),round(39.76166+z/111030,6),'视频事件+影像约束插值',sep=',',file=f)
im=Image.new('RGB',(3072,512));d=ImageDraw.Draw(im)
for i in range(2):im.paste(Image.open('references/geo%d.jpg'%i),(1536*i,0))
def p(x,z):return (round(2809-1.089*x),round(309-1.089*z))
d.line([p(x,z) for t,x,z,a,s in data],fill='#0dfaf6',width=3)
for t,x,z,a,s in data:
 u,v=p(x,z);d.ellipse((u-4,v-4,u+4,v+4),'orange')
 if t in [94,120,152,181,212,235,246,276,292,325,351,362,388]:
  d.text((u-18,v-30),str(t)+'s','white',font=ImageFont.truetype('arial.ttf',18),stroke_width=2,stroke_fill='black')
d.text((20,15),'N ^    WGS84    |    Esri World Imagery / data providers    |    Local review only',font=ImageFont.truetype('arial.ttf',21),stroke_width=2,stroke_fill='black')
im.save('report/overlay.jpg',quality=94)


