"""Local visual review only. Never put basemap imagery in world/ or build/."""
from pathlib import Path
import math,requests,cv2 as c,numpy as np
from PIL import Image,ImageDraw,ImageFont
# rectified inspection windows: (western edge, northern edge, width m, height m, px/m)
areas={'yard':(300,320,360,320,4),'exit':(420,122,440,180,4),'rail':(990,145,580,320,3),
       'lights':(1480,94,500,300,3),'west':(2010,60,560,320,3),'turn':(2360,-20,390,230,4),
       'training':(534,520,860,660,2),'east':(65,380,470,390,4),'orchard':(760,505,580,480,2.8),
       'inner':(1410,435,716,680,2.15),'rail_south':(836,-38,510,450,2.1),'approach':(2710,406,1300,640,1.35),'southgate':(584,88,1140,536,1.65),'south':(2610,-5,980,550,1.5)}
where=Path('artifacts/audit')
def loc(x,z):
 return (116.2957-x/85600,39.76166+z/111030)
def fetch(id):
 X,Z,W,H,q=areas[id]
 name=where/(id+'-source.jpg')
 if not name.exists():
  lo,la=loc(X,Z-H)
  hi,ha=loc(X-W,Z)
  r=requests.get('https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/export',params={'bbox':','.join(map(str,[lo,la,hi,ha])),'bboxSR':'4326','imageSR':'3857','format':'jpg','size':f'{int(W*q)},{int(H*q)}','f':'image'},timeout=40)
  r.raise_for_status()
  if not r.headers.get('content-type','').startswith('image'):raise ValueError(r.text[:200])
  name.write_bytes(r.content)
 im=Image.open(name)
 d=ImageDraw.Draw(im,'RGBA')
 f=ImageFont.truetype('arial.ttf',14)
 for i in range(X-W,X+1):
  if i%10:continue
  u=int((X-i)*q)
  d.line((u,0,u,H*q),fill=(190,230,240,80 if i%50==0 else 28))
  if i%20==0:
   for j in (2,int(H*q)-22):d.text((u,j),str(i),fill='yellow',font=f,anchor='mt',stroke_width=1,stroke_fill='black')
 for j in range(Z-H,Z+1):
  if j%10:continue
  v=int((Z-j)*q)
  d.line((0,v,W*q,v),fill=(190,230,240,80 if j%50==0 else 28))
  if j%20==0:
   for i in (0,int(W*q)-40):d.text((i,v),str(j),fill='yellow',font=f,anchor='lm',stroke_width=1,stroke_fill='black')
 d.text((50,21),'Esri World Imagery  /  private survey',font=f,stroke_width=1,stroke_fill='black')
 im.save(where/(id+'.jpg'),quality=95)
if __name__=='__main__':
 for id in areas:
  fetch(id)
  print(id,flush=True)
