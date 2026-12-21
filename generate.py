from route import *
import random as R
R.seed(125)
u=R.uniform
pick=R.choice
from math import sin,cos,atan2,hypot,pi
items=[]
def box(x,y,z,w,h,d,col,k='b',yaw=0,slope=0):
 items.append([k,col,*[round(float(i),4) for i in (x,y,z,w,h,d,yaw,slope)]])
def beam(a,b,w,h,col,k='b'):
 x,y,z=a;X,Y,Z=b
 box((x+X)/2,(y+Y)/2,(z+Z)/2,math.dist(a,b),h,w,col,k,atan2(Z-z,X-x),atan2(Y-y,hypot(X-x,Z-z)))
def road(x,z,y=0):return x,height(x)+y,mid(x)+z
def strip(x,X,z,w,h,y,col,k='b'):
 beam(road(x,z,y-h/2),road(X,z,y-h/2),w,h,col,k)
white='eeeade';iron='b9bdba';stone='b4afa4';asph='736f6d';blue='135d97';glass='385464';dark='27323a'
def pole(x,y,z,h,r=.09,col=iron):box(x,y+h/2,z,r*2,h,r*2,col,'p')
def sign(x,y,z,s,rev=0,w=1.35,h=1.5):
 pole(x,y,z,2.45+h/2,.06)
 box(x,y+2.55+h/2,z,.1,h,w,iron)
 box(x+(.06 if rev else -.06),y+2.55+h/2,z,w,h,1,'ffffff',s,-pi/2 if rev else pi/2)
def crossing(x):
 for i in range(-14,15):strip(x-2,x+2,i*.88,.44,.016,.021,white)
 strip(x-5,x-4.6,6.5,10.6,.02,.021,white)
def canopy(x,y,z,s,pop=False):
 pole(x,y,z,s*.5,s*.012,'706253')
 pole(x,y,z,1.18,s*.0125,'e7e4d3')
 a=u(0,pi)
 for j in range(3):
  t=a+j*pi/3
  box(x+u(-.084,.084)*s,y+s*u(.53,.69),z+u(-.084,.084)*s,s*(.42 if pop else 1.11),s*u(.86,1.15),1,pick(['b6bc95','c1d19e','9fa880','e8e1ad']),'leaf'+str(j),t)
def hedge(x,y,z,l,w,h,col):
 box(x,y+h*.45,z,l,h*.72,w,col,'hedge')
 for j in range(0,int(l),2):
  box(x-l/2+j+1,y+h*.71,z,2.7,h*u(.71,.94),w*1.09,col,'bush')
def lights(x):
 for side in [-1,1]:
  X,y,z=road(x,side*13)
  pole(X,y,z,10.6,.105)
  beam((X,y+10,z),(X,y+11,z-side*2.9),.09,.09,iron)
  box(X,y+11,z-side*3,.32,.17,1,white)
def signal(x):
 X,y,z=road(x,13)
 pole(X,y,z,7,.16)
 beam((x,6.3,z),(x,6.3,z-13),.21,.21,iron)
 for d in (3,6.5,10):
  box(x,6.2,mid(x)+d,.32,1.5,.53,'222831')
  for i in range(3):box(x-.18,6.2+i*.45-.45,mid(x)+d,.09,.34,.34,'ffffff','lamp'+str(i))
def arrow(x,z):
 strip(x,x+3.6,z,.23,.02,.024,white)
 for j in [-1,1]:beam(road(x+2.4,z+.48*j,.013),road(x+3.7,z,.013),.21,.02,white)
def junction(x):return 1131<x<1215 or 1335<x<1367 or 2184<x<2250
# cut, shoulder and parallel service lanes
for x in range(-300,2600,4):
 X=x+4;m=x+2;y=height(m);c=mid(m)
 if m>2250:
  strip(x,X,0,25,.36,0,asph,'tar')
  strip(x,X,0,.14,.02,.021,'d6bc52')
  continue
 strip(x,X,0,25,.36,0,asph,'tar')
 for side in [-1,1]:
  d=side
  for z in [1.35,11.8]:
   if not junction(m) and not (d==1 and z>10 and 110<m<147):strip(x,X,z*d,.14,.014,.018,white)
  for z in [4.75,8.25]:
   if not junction(m) and (m%12<4 or 1080<m<1140 or 2120<m<2184 or 1300<m<1340):strip(x,X,z*d,.15,.015,.02,white)
  gap=junction(m) or (65<m<150 and d>0)
  strip(x,X,16*d,8,.29,-.016,'929091','tar')
  if abs(m-2223)>14 and not (d<0 and abs(m-1174)<14):strip(x,X,22*d,5,.3,.10,'b7aca1')
  if not gap:
   for z in [12.05,15.1,19.8]:strip(x,X,z*d,.24,.23,.15,'d0cbc2')
   strip(x,X,13.6*d,2.9,.25,.105,'778043','hedge')
   if y<-.16:
    strip(x,X,12.42*d,.47,.48-y,.48-y,'cec8b8')
    for h in [.52,1.05]:strip(x,X,12.42*d,.41,.18,h-y,'dad8cd')
    box(m,.69,c+12.42*d,.22,1,.3,iron)
    box(m,y/2,c+17*d,4.1,-y,8,stone)
    box(m,.002,c+17.8*d,4.05,.1,5.85,asph,'tar')
   elif m%8==2 and not 382<m<433:
    hedge(m,y+.15,c+d*13.8,3.8,2,u(.46,.82),pick(['8eab32','65813a','b5bf3c','687540']))
   if m%8==2 and (y==0 or m<640 or m>843):canopy(m,.1,c+21.5*d,u(7.4,11.8))
  if (m>285 or d<0) and not junction(m):
   box(m,-.28,c+d*135,4.03,.44,222,'838050' if d<0 else '64753f','ground')
   if m%8==2 and not 630<m<860:
    for j in range(2):canopy(m+u(-2,2),0,c+d*u(25,53),u(8,16),j==0)
 if not junction(m):
  strip(x,X,0,2.42,.26,.15,'b7b4a3')
  if y>-.4:hedge(m,.12,c,4,2.22,u(1.22,1.55),pick(['51632a','536930','4f6329']))
  else:
   strip(x,X,0,.8,.88,.88,stone)
   strip(x,X,0,.26,.14,1.2,iron)
   pole(m,y,c,1.2,.07)
 if m%36==2 and not junction(m) and y>-.2:lights(m)
for x in (1137,1209,1340,1362,2220):crossing(x)
for x in [1050,1090,1120,1260,1300,1325,2070,2110,2150]:
 for z in [3,6.5,10]:arrow(x,z)
for x in [1202,2240]:signal(x)
for x,s in [(141,'merge'),(302,'speed'),(419,'bus'),(555,'grade'),(1090,'walk'),(1314,'walk'),(1646,'straight'),(2040,'turn')]:sign(*road(x,12.9),s,0,1.55,2.15)
for x,s in [(2100,'speed'),(2040,'walk'),(1930,'bus')]:sign(*road(x,-13),s,1)
for x in (1174,2223):
 w=26
 box(x,-.177,mid(x)-(125 if x==1174 else 0),w,.35,300 if x==1174 else 550,asph,'tar')
 for d in [-1,1]:
  for j in range(24,25 if x==1174 and d>0 else 250,10):
   box(x,.01,mid(x)+d*j,.16,.018,6,'e8b742')
   for a in [-1,1]:canopy(x+a*(w*.5+3),0,mid(x)+d*j,u(7,12))
# skew rail decks, Warren trusses and catenary
for x in [678,730,749,770,800]:
 def rail(z,h,off=0):return (x+z*.8+off,h,mid(x)+z)
 tr=x in [678,800]
 for j in range(-300,300,20):
  beam(rail(j,-.56),rail(j+20,-.56),8 if tr else 17,1.06,'74828a' if tr else '999591')
  for a in [-2,2]:beam(rail(j,.14,a),rail(j+20,.14,a),.17,.22,'665857')
  pole(*rail(j,0,4),6,.12,'717979')
  beam(rail(j,5.5),rail(j+20,5.5),.04,.04,dark)
 for a in [-5,5]:
  if tr:
   for h in [0,6.5]:beam(rail(-41,h,a),rail(41,h,a),.51,.69,'287599')
   for j in range(-40,40,4):
    h=6.5 if j%8 else 0
    beam(rail(j,h,a),rail(j+4,6.5-h,a),.38,.5,'398bae')
    beam(rail(j,6.5,-5),rail(j+4,6.5,5),.28,.34,'376b82')
  else:
   beam(rail(-20,-3.6,a-4),rail(-20,-3.6,a+4),2,6,'a59988')
   box(x+a,-3.6,mid(x),3,6,1.85,'aba595')
for side in [-1,1]:
 for j in range(42,300,5):box(741+side*j*.8,-3,mid(741)+side*j,153,5.85,5.1,'726f50','ground')

# campus
box(0,-.27,201,572,.46,302,'aaa49a','tar')
box(93,-.086,150,13,.15,211,'898481','tar')
for z in range(98,238,6):
 box(93,.015,z,.12,.022,5,'ecca52')
 for x in (87.4,98.6):
  box(x,.025,z,.12,.04,6,white)
  if x>95 or z<178:
   for h in (.17,.99):box(x,h,z,.042,.055,6,white)
   for j in range(24):pole(x,0,z+j/4-3,1,.019,white)
   for j in (-3,0):box(x,.07,z+j,.4,.15,.3,'686464')
for j in range(14):box(87.9+j*.8,.022,91,.42,.03,4,white)
for z in [58,239]:
 x=101 if z==58 else 85
 box(x,1.48,z,2.7,3,2.6,'c7cac8')
 box(x,1.86,z,2.76,1.38,2.66,glass)
 box(x,3.1,z,3.2,.25,3,white)
 for a in [-1,1]:box(x+a,1.6,z, .1,2.95,2.75,white)
for x in (92,98):
 box(x,.57,57,.48,1.16,.55,'e9a321')
 box(x,3,57,.09,4,.15,white)
for z,s in [(179,'school'),(94,'walk'),(60,'right')]:
 pole(99,0,z,3.6)
 box(99,3,z,1.18,1.22,1,'ffffff',s,0)
# mapped building wings
def building(x,z,w,d,h,col='d4d4cf'):
 box(x,h*.5,z,w,h,d,col)
 box(x,h,z,w+.55,.4,d+.55,'a9afb0')
 for i in np.arange(2.35,h-1,3.55):
  for a in [-1,1]:
   for j in np.arange(-w/2+2,w/2-1,3.6):box(x+j,i,z+a*d/2,2.35,1.8,.13,glass)
   for j in np.arange(-d/2+2,d/2-1,3.6):box(x+a*w/2,i,z+j,.14,1.8,2.35,glass)
for b in [(57,149,32,96,8),(38,116,31,23,8),(31,209,45,21,9),(-75,94,104,24,14),(-25,144,23,90,14),(-98,156,71,22,12),(-87,211,111,22,14),(-99,292,80,27,9),(111,165,20,92,14),(132,202,26,26,14),(152,156,11,83,7),(230,143,38,57,6),(250,164,22,85,8),(920,-112,30,78,7),(840,-104,39,28,8),(2290,6,55,60,8),(2310,76,70,29,7)]:building(*b)
for z in [123,153,186]:
 box(100.6,6.6,z,.8,13,14,'d2a739')
 for i in range(9):
  for j in range(10):box(100.16,i*1.32+1,z+j*1.34-6,.13,.68,.7,'594b33')
for z in (138,169,201):
 box(100.6,6,z,.6,12,13,'355564')
 for j in range(10):box(100.26,6,z+j*1.32-6,.12,12,.08,'96aaab')
box(100,13.9,165,6,.55,99,'dad5cb')
box(145,4,231,86,8,4,'c1b9a6')
box(145,3,233.1,85,4,.25,glass)
box(146,6.5,233.3,33,3,1,'ffffff','campus')
for x in range(104,190,3):
 for z in [239,262,274,285]:
  box(x,.005,z,.11,.02,6,white)
  if abs(x+1.5-168)>2.8 or z!=262:box(x+1.5,0,z,1,1,1,'ffffff','car',-pi/2 if z!=239 else pi/2)
for x in range(105,245,7):
 box(x,0,65,1,1,1,pick([white,'b4b5b1','40474d']),'car',0)
 canopy(x,0,76,u(7,11),True)
for z in range(110,350,7):
 canopy(81,0,z,u(7,12))
 for x in range(200,290,9):canopy(x,0,z,u(9,18),True)
for x in range(20,265,6):canopy(x,0,299,u(14,22),True)
for x in range(137,310,4):
 hedge(x,.1,mid(x)+13.7,4,2.4,.58,'b4bf3c')
for x in range(86,110,4):hedge(x,.12,mid(x)+13.7,4,2.3,.65,'719329')
for x in (1902,1910,1917,2021,2029):box(*road(x,-10.45),1,1,1,white,'car',pi-.09)
exec(open('surround.py',encoding='utf8').read())
json.dump(items,open('world/scene.json','w'),separators=(',',':'))
print(len(items))
# procedural perforated crowns
for k in range(3):
 im=Image.new('RGBA',(512,512))
 d=ImageDraw.Draw(im)
 def limb(x,y,a,l,n):
  X=x+l*sin(a);Y=y-l*cos(a)
  d.line((x,y,X,Y),fill='#746556',width=max(1,n*2-2))
  if n:
   for b in [-.72,.02,.72]:limb(X,Y,a+b+u(-.33,.33),l*u(.57,.81),n-1)
  else:
   v=u(.64,1.23)*(1.33-Y/520)
   for j in range(125):
    q=R.gauss(X,12);r=R.gauss(Y,11)
    f=v*u(.61,1.32)*(1+(Y-r)*.012)
    d.ellipse((q,r,q+u(2,8),r+u(3,9)),tuple(int(i*f) for i in (88,118,52)))
 for a in [-1,-.57,0,.57,1]:limb(256,364,a,82,4)
 im.save('world/leaf%d.png'%k)
for s,t in dict(campus='东方时尚驾驶学校',right='↱',turn='前方掉头\n↶',walk='人行横道\n△',school='前方学校',straight='直线行驶\n100 m',grade='下坡路段\n↘',speed='60',merge='主路\n↖',bus='公交车站\n▣').items():
 w=1536 if s=='campus' else 256
 im=Image.new('RGB',(w,256),'#075790' if s!='speed' else 'white')
 d=ImageDraw.Draw(im);d.rounded_rectangle((4,4,w-5,251),14,outline='white',width=6)
 if s=='speed':d.ellipse((3,3,253,253),outline='#cc3325',width=24)
 d.multiline_text((w/2,125),t,font=ImageFont.truetype('msyhbd.ttc',145 if w>300 else 101 if len(t)<3 else 52),anchor='mm',align='center',fill='black' if s=='speed' else 'white')
 im.save('world/'+s+'.png')


