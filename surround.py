# Executed by generate.py, all coordinates in local metres.
exec(open('references/survey.py',encoding='utf8').read().split('for id,t,a')[0])
polys=[]
for ident,t,a in ways():
 b=[(round((116.2957-i)*85600,2),round((j-39.76166)*111030,2)) for i,j in a]
 if not any(-650<x<2850 and abs(z-mid(x))<850 for x,z in b):continue
 if 'highway' in t:
  for p,q in zip(b,b[1:]):
   x,z=np.mean([p,q],axis=0)
   if min(abs(v-mid(w)) for w,v in (p,q,(x,z)))<49 or (-230<x<270 and 0<z<300):continue
   w={'primary':9,'secondary':8,'footway':2,'cycleway':2}.get(t['highway'],5)
   beam((p[0],-.108,p[1]),(q[0],-.108,q[1]),w,.092,'9c9790','tar')
  continue
 if b[0]!=b[-1] or len(b)<4:continue
 x,z=np.mean(b,axis=0)
 if 'building' in t:
  if -180<x<210 and 40<z<300:continue
  h=float(t.get('building:levels',pick([2,3,4])))*3.35
  polys.append([b[:-1],h,'ccc6ba',ident])
  for p,q in zip(b,b[1:]):
   l=math.dist(p,q)
   if l<6:continue
   beam((p[0],h,p[1]),(q[0],h,q[1]),.4,.48,iron)
   for j in np.arange(2,h-1,3.35):
    beam((p[0],j,p[1]),(q[0],j,q[1]),.13,1.42,'59636a')
 elif t.get('landuse')=='forest' or t.get('natural') in ['scrub','wood']:
  pts=np.array(b,dtype=np.float32)
  center=pts.mean(0)
  for i in range(min(170,int(cv2.contourArea(pts)/94))):
   x,z=[u(lo,hi) for lo,hi in zip(pts.min(0),pts.max(0))]
   if abs(z-mid(x))>54 and cv2.pointPolygonTest(pts,(x,z),False)>0 and not (-210<x<260 and 0<z<316):
    canopy(x,0,z,u(5,15),i%4==0)
 elif t.get('natural')=='water':polys.append([b[:-1],-.068,'63858b',ident])
json.dump(polys,open('world/site.json','w'))
# fill terrain around depressed road without capping trench
for lo,hi in [(-1250,470),(1060,3550)]:box((lo+hi)/2,-.54,0,hi-lo,.82,2800,'828353','ground')
for side in [-1,1]:
 for x in range(470,1060,10):box(x+5,-.54,mid(x+5)+side*712,10,.82,1390,'777a4a','ground')
 for x in range(285,2500,29):
  if junction(x) or 635<x<858:continue
  for j in range(6):
   z=mid(x)+side*u(60,206)
   if abs(x-741-(z-mid(741))*.8)<80:continue
   canopy(x+u(-10,10),0,z,u(8,21),True)
for x in range(300,2175,28):
 if 620<x<850 or junction(x):continue
 for j in range(7):
  box(x+j*3.5,-.074,mid(x)-125,2.6,.104,124,pick(['949458','8f8347','869046']),'ground',.07)
for x in range(2256,2530,12):
 for z in [32,-31]:canopy(x,0,mid(x)+z,u(12,19),True)
for x in range(320,2190,6):
 if junction(x) or 552<x<996:continue
 for side in [-1,1]:
  if 1890<x<2010 and side<0:continue
  if x%24==2:canopy(x,.1,mid(x)+side*14.25,u(5.8,8.5))
  for j in range(3):
   box(x+j*1.95,.93,mid(x)+side*24,2,.93,1,pick(['5c722c','545e24','748c2a']),'bush')
for x in range(90,270,8):
 canopy(x,0,81,u(8,13))
for z in [244,257]:
 for i in range(7):
  x=104+3*i
  box(x,.2,z,.42,.49,.42,'bc5125','p')
  box(x,.31,z,.44,.085,.44,white,'p')
for x in range(106,182,6):
 box(x,3.4,233.31,.19,6.6,.21,'849699')
 if x%12==10:
  for i in range(6):
   for j in range(5):box(x+.88*j,1.0+i*.68,233.37,.74,.68,.12,'c99c3b')
for x in range(100,210,5):
 pole(x,0,296,1.6,.055,white)
 for y in [.6,1.54]:box(x,y,296,5,.09,.09,white)
for x in [85,107,119,131]:
 for z in [79,300]:pole(x,0,z,9,.08)
# recessed bridge wall grooves and safety rail
for x in range(488,1040,4):
 for d in [-1,1]:
  h=-height(x)
  if h<.36:continue
  box(x,h*-.5,mid(x)+d*12.15,.042,h,.035,'796f61')
  for a in [.4,1.4]:
   if h>a:strip(x,x+4,12.15*d,.13,.115,h-a,'a79987')
  for j in range(4):pole(x+j,.42,mid(x+j)+12.42*d,.59,.033,iron)
for x in (2210,1128,1358):
 for z in [-26,26]:
  sign(*road(x,z),'walk',z<0)


# detail pass, rail supports, terminal spur, planted verges
for s in [-1,1]:
 for x in range(2252,2601,6):
  box(x,.063,mid(x)+s*11.65,6.2,.17,14.3,'858544','ground',-.065)
  if x%12==8:canopy(x,.12,mid(x)+s*8,u(7,11))
 for x in range(289,2181,8):
  if junction(x) or 484<x<1060:continue
  z=mid(x)+s*23.8
  for y in [.28,.87]:box(x,y,z,8.06,.043,.06,'737561','b',atan2(mid(x+4)-mid(x-4),8))
  for j in [-4,0]:pole(x+j,0,mid(x+j)+s*23.8,.94,.047,'686955')
  for i in range(5):
   box(x+u(-4,4),.61,mid(x)+s*u(24,26),u(1,3.2),u(.74,1.61),u(1.2,2.2),pick(['596927','6b7c34','4f6a21','788138']),'bush')
for x in range(190,2184,4):
 if junction(x) or 484<x<1050:continue
 for j in range(4):
  box(x+j,1.37+u(-.1,.1),mid(x+j)+u(-.5,.5),u(1.3,2.2),u(.45,.94),u(1.15,1.66),pick(['496129','586e2e','6a7c34','536324']),'bush')
for x in [418,1646,1930]:
 for j in range(9):
  pole(x,0.25*j,mid(x)+(12.9 if x<1800 else -13),.25,.076,white if j%2 else 'bf3227')
for x,z in [(108,241),(94,54),(409,mid(409)+16),(2010,mid(2010)-16)]:
 for j in range(4):box(x+j,.022,z,.52,.025,.16,'f3c548')
for x in range(106,187,6):
 for y in [1,3,5,7]:box(x,y,232.99,6,.057,.148,'acc0c9')
for x in [678,800]:
 for a in [-4,4]:
  for z in range(-42,42,4):
   beam((x+.8*z+a,.25,mid(x)+z),(x+.8*(z+4)+a,.25,mid(x)+z+4),.29,.23,'507183')
   pole(x+.8*z+a,.2,mid(x)+z,1,.043,'6c8894')
   beam((x+.8*z+a,1.2,mid(x)+z),(x+.8*(z+4)+a,1.2,mid(x)+z+4),.055,.06,'566d74')
for x in [730,749,770]:
 for a in [-6,-3,0,3,6]:
  beam((x-11+a,-1.1,mid(x)-14),(x+11+a,-1.1,mid(x)+14),.52,.48,'787568')
for z in [152,205]:
 for x in [80,102]:
  pole(x,0,z,8,.119)
  box(x,8,z,2.5,.14,.29,'cfccc3')
for z in range(105,238,5):
 hedge(77,0,z,3.4,5,.88,'4d6429')
for i in range(20):
 x=103+i*5
 box(x,.43,86,4.97,.85,1.26,'627836','hedge')
for i in range(4):
 x=83+6*i
 box(x,.03,89,.38,.063,1.2,'dedad1')

# median break, no through street; staggered north access
for x in [1096,1771]:
 beam((x,0,mid(x)+19),(x+33,0,mid(x)+188),7,.045,'96918a','tar')
for x in range(1336,1368,4):
 for d in [-1,1]:
  strip(x,x+4,19.9*d,.21,.25,.15,stone)
  canopy(x,0,mid(x)+24*d,u(7,10))
for x in range(1140,1213,6):
 canopy(x,0,mid(x)+24,u(8,13))
for x in (1174,2223):
 for side in [-1,1]:
  if x==1174 and side>0:continue
  for j in range(-13,14):
   box(x+j*.89,.031,mid(x)+side*26,.44,.025,4,white)
  for d in [-1,1]:
   for j in range(32,235,12):box(x+6.4*d,.023,mid(x)+side*j,.145,.019,5,white)
# industrial courtyards and grain tanks on south side
for x,z,w,d in [(1650,-202,119,165),(2496,-303,254,205)]:
 box(x,-.049,z,w,.06,d,'b5aa97','tar')
 for s in [-1,1]:
  box(x+s*w/2,1,z,.31,2.1,d,'adab9c')
  box(x+s*(w/4+6),1,z+d*.5,w/2-12,2.1,.29,'b5ac99')
for x,z,w,d,h,col in [(1647,-245,94,62,9,'aebcc1'),(1682,-151,35,16,6,'b7bcbb'),(2440,-266,119,64,10,'bc7057'),(2515,-219,87,43,11,'b9b098'),(2510,-383,154,47,12,'af6558'),(1634,-178,21,42,5,'b4b4a3')]:
 building(x,z,w,d,h)
 for i in range(int(w/4)):box(x-w/2+2+i*4,h+.33,z,3.98,.24,d+1,col)
 for j in range(int(w/7)):box(x-w/2+4+j*7,h+.49,z,.29,.09,d,white)
for i in range(4):
 for j in range(2):
  x=2483+15*i;z=-315-j*16
  pole(x,0,z,13,6.5,'d5d0bc')
  box(x,13,z,13.3,3.8,13.3,'d9d5c7','round')
  for y in [4,9,12.7]:pole(x,y,z,.21,6.63,'797a77')
for x in range(1400,2180,6):
 if 1570<x<1740:continue
 for j in range(4):
  canopy(x+u(-2,2),0,mid(x)-u(36,133),u(4,9),True)
for x in range(105,270,9):
 for z in [97,218]:
  if x>170 and x<200:canopy(x,0,z,u(8,12))
for x,z,w,d in [(57,149,32,96),(111,165,20,92),(-75,94,104,24),(-87,211,111,22),(132,202,26,26)]:
 h=8 if x==57 else 14
 for a in [-1,1]:
  box(x+a*w/2,h+.5,z,.31,.7,d,'c8c6bd')
  box(x,h+.5,z+a*d/2,w,.7,.31,'c8c6bd')
 for j in range(3):
  box(x+u(-w*.33,w*.33),h+.72,z+u(-d*.34,d*.34),3.7,1.12,3,'a3abae')

