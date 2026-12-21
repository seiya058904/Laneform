"""Daxing school: planted forecourt, parking compound, concourse and testing shed."""
from architecture import *
from street import islands,line
import random
R=random.Random(1192)
def planter(s,x,z,width,depth,top=.436,hedge_height=.71):
    s.box(x,top-.306,z,width,.591,depth,'787565','kerb',block='solid',r=380)
    s.box(x,top,z,width+.096,.103,depth+.095,'a8a699','kerb',r=430)
    s.box(x,top+.037,z,width-.19,.093,depth-.19,'4d473a','rubber',r=400)
    if hedge_height:s.plants.append(['hedge',x,top+.081,z,width-.158,depth-.154,hedge_height,0.,'box'])
def fence(s,a,b,height=1.067,spacing=2.842,offset=0.,tone='e5e4de',portable=False):
    w=Wall(s,a,b); n=max(1,round(w.length/spacing))
    length=w.length/n
    for i in range(n):
        pos=(i+.5)*length
        for h in [.154,height-.068]:
            w.box(pos,h+offset,0,length,.048,.039,tone,'painted',r=405)
        k=round(length/.16)
        for d in range(k):
            w.box(pos+((d+.5)/k-.5)*length,.5*(height+.118)+offset,0,.021,height-.186,.021,tone,'painted',r=190)
        s.blocker(w.p(pos,.5*height+offset),(length,height,.057),mat(w.yaw),'fence')
    for i in range(n+1):
        w.box(i*length,.5*height+offset,0,.079,height,.079,tone,'painted',r=300)
        if portable:
            w.box(i*length,.056+offset,0,.291,.112,.429,'343431','rubber',r=280)
        else:w.box(i*length,.113+offset,0,.187,.228,.177,'918e85','kerb',r=310)

def hall(s):
    # North face and glazed returns, fitted to the image footprint over the OSM outline 1157346624.
    north,west,south,east=block(s,100.61,153.74,191.4,215.83,8.15,'7b8488',roof='918e83')
    north.curtain(0,53.13,.15,6.47,'315475',rows=3)
    north.cassette(0,53.13,6.306,8.58,'d6d3c9',w=2.5,h=1.11)
    for a,b in [(19.24,25.61),(30.39,37.02),(6.04,12.32)]:north.lattice(a,b)
    for x in (2.85,27.989,39.304):north.door(x,3.31,3.36,.183)
    north.canopy(26.57,6.16,53.63,1.115)
    for x in [14.3,17.882,42.99,50.84]:
        north.box(x,3.22,.283,.76,6.38,.378,'ced1cf','panel',block='solid')
        north.box(x,.27,.318,.843,.602,.426,'9b9fa0','kerb')
    for x,l in [(9.16,5.66),(16.31,3.73),(25.36,2.14)]:
        planter(s,100.61+x,217.519,l,1.252,.354,.662)
    # Entrance steps and a narrow rain awning
    for x in [27.989,39.304]:
        north.canopy(x,3.384,4.37,2.24,'c9cdd1',False)
        for j in [-1,1]:s.post(*north.p(x+j*2.08,.091,2.007),3.279,.067,'a9abad','steel','solid')
        for j in range(3):north.box(x,.064-j*.039,1.21+j*.369,4.73,.123,.383,'b8b6ad','kerb',r=287,block='curb')
    # Marking text is deliberately limited to the name of the site.
    north.surface(23.2,7.36,12.8,.79,.205,'sign_schoolname','ffffff',r=490)
    west.cassette(.055,west.length,.45,8.26,'b4b6b5',w=2.741)
    for i in range(8):
        west.window(1.675+2.892*i,4.96,1.92,2.05,.128,'324c60')
        if i%3==2:west.air(1.7+2.892*i,2.47,.496)
    west.door(3.98,1.967,2.79,.167)
    for x in range(3,18,3):south.window(x,4.27,2.159,3.11,.011)
    south.door(7.21)
    east.curtain(0,east.length,.29,6.339,rows=3)
    east.cassette(0,east.length,6.121,8.61,'cccac4')
    east.canopy(12.31,6.116,24.717,1.147)
    for i in range(4):
        u=i*5.86+2.64
        east.box(u,3.108,.162,.318,6.522,.326,'6a8188','alu',block='solid')
        if i!=1:planter(s,99.99,191.4+u,.679,3.441,.249,.581)
    # Recessed plant on flat roof, air handling, translucent roof bays, stair cores
    for x in [105.46,115.682,126.86,137.653,148.88]:
        s.box(x,8.349,207.16,7.23,.319,6.075,'74838a','window',r=930)
        for i in np.arange(-3.6,3.7,.91):s.box(x+i,8.526,207.16,.069,.048,6.142,METAL,'steel',r=469)
    for x in [105.72,120.65,139.96,149.26]:rooftop(s,x,212.51,8.14,1.351)
    block(s,120.22,129.15,201.99,213.814,10.86,'a4a6a4',base=8.235)
    block(s,103.16,117.67,192.49,200.2,9.61,'babeaf',base=8.18)
    block(s,128.41,152.97,192.209,199.95,10.127,'b1b4b0',base=8.334)
    # Glazed connecting hall and thinner cross wing on the west side of the road
    w=block(s,101.32,125.285,123.1,191.41,7.472,'6f7d82',roof='a2a19d')
    east=w[3]
    east.curtain(0,68.31,.24,6.414,'385068',rows=3)
    east.cassette(0,68.31,6.058,7.94,'cecbc2',2.884,1.087)
    east.canopy(34.145,5.96,68.61,1.683)
    for a,b in [(3.969,9.874),(11.664,17.567),(20.363,24.915),
                (48.336,53.518),(55.489,60.678),(62.684,67.93)]:
        east.lattice(a,b,y1=5.92,out=.501)
    for u in [1.34,18.964,26.26,39.98,45.68,54.382,61.747]:
        east.box(u,3.06,.108,.32,6.032,.286,METAL,'alu',block='solid')
    for u in [28.28,43.748]:
        east.door(u,2.93,3.061,.176)
        east.canopy(u,3.149,4.989,1.991)
    for u in [31.894,35.627,39.2]:
        planter(s,100.56,123.1+u,1.129,3.236,.37,.554)
        s.plants.append(['tree',100.238,.443,123.1+u,4.88,'pine'])
    w[2].curtain(0,23.95,.5,6.094,rows=3)
    w[2].door(6.51,2.98,3.46,.195)
    w[2].cassette(0,23.94,6.091,7.871,'cfcbc1')
    w[2].canopy(12,5.89,24.3,1.875)
    for u in (4.3,11.7,18.36):w[2].box(u,3.115,.193,.412,6.412,.429,'d1d2c8','panel',block='solid')
    for z in [140.676,168.313]:
        s.box(111.46,7.594,z,12.89,.34,15.77,'656865','window',r=1100)
        for dx in np.arange(-5.9,6.5,1.431):s.box(111.46+dx,7.794,z,.123,.15,15.789,'a9a79e','zinc',r=673)
    block(s,119.243,125.232,122.1,190.219,9.325,'b6bab9',base=7.553)
    for i in range(6):rooftop(s,121.689,131.148+i*9.772,9.367)
    annex=block(s,125.242,133.459,134.035,185.171,7.158,'b5b3ac')
    for j in range(15):
        u=1.79+3.352*j
        annex[1].window(u,4.866,2.122,1.973,.09,'4a6069')
        if j%5==2:annex[1].air(u,2.292)
    for z in (137.33,167.968,181.87):
        annex[1].door(185.171-z,1.981,2.821)
    # Drainpipes, louvres and planted service court on the far side
    for x,z in [(133.69,136.087),(133.69,184.258),(154.032,193.883),(154.032,211.412)]:
        s.post(x,.139,z,6.992,.079,'888b82','steel')
    for z in [135,146,165,179]:s.plants.append(['tree',137.73,-.14,z,7.432,'plane'])

def testing(s):
    # Opposing facade identified as testing services building on OSM 1157189888.
    north,west,south,east=block(s,42.091,78.965,101.,196.83,8.512,'c6c9c7',roof='aaa9a3')
    west.cassette(0,west.length,.713,8.987,'d4d7d8',w=3.668,h=1.603)
    west.box(48,1.319,.135,95.61,2.056,.065,'797d7f','panel')
    for i in range(26):
        z=1.87+i*3.685
        west.window(z,4.00,1.725 if i<15 else 2.736,2.192,.151,'303c42','666c70',split=2,bars=True)
        if i%5==0:west.box(z-1.484,4.409,.209,.11,8.812,.223,'a2a6a5','steel')
    west.box(46.998,6.373,.137,93.415,.103,.114,'d8d9da','steel')
    # Parapet chase, rainwater piping and wall fixtures.
    for u in [1.02,17.655,33.1,65.994,94.09]:
        s.post(*west.p(u,.21,.336),8.902,.067,'a0a29e','steel')
    for u in [3.85,31.55,67.175,84.34]:
        west.box(u,7.164,.387,.751,.664,.171,'898e94','steel',pitch=.079,roll=.21)
        west.box(u,7.178,.48,.687,.592,.019,'434e60','window',pitch=.079,roll=.21)
    for x in [44.25,51.66,58.96,66.183,73.48]:
        for j in range(7):
            s.box(x,8.811,139.86+7.882*j,4.908,.471,5.98,'b6b9b5','render',r=840)
            s.box(x,9.059,139.86+7.882*j,4.779,.065,5.763,'d5d3bc','window',r=708)
    for x in [50.6,61.022,72.083]:rooftop(s,x,191.54,8.58,1.338)
    # Testing bays opening toward the cross lane.
    south.cassette(0,36.8,5.703,8.975,'c5c8c8',w=3.1,h=1.)
    for j in range(5):
        u=3.634+7.27*j
        south.box(u,2.873,.067,6.448,5.56,.189,'323f44','panel')
        for i in range(23):south.box(u,.21+.227*i,.187,6.161,.211,.054,'82979f' if i in [8,9,10] else 'aeb2ae','steel',r=364)
        south.box(u,5.726,.39,6.934,.197,1.251,METAL,'steel',block='solid')
        for sign in [-1,1]:
            s.post(*south.p(u+sign*3.22,-.048,.516),1.559,.098,'c3a745','painted','bollard')
            for k in [.38,.784,1.19]:s.post(*south.p(u+sign*3.22,k,.516),.177,.101,'31332d',r=174)
    for i in range(22):east.window(2.429+i*4.211,4.449,2.612,2.406)
    for u in [8.24,39.15,77.8]:east.door(u,2.28)
    east.canopy(38.6,3.409,6.307,2.)
    for u in [15.7,27.44,49.48,68.98]:east.air(u,2.109)
    low=block(s,24.941,42.145,108.62,133.0,5.7,'b5b7b9')
    for u in [3.386,9.14,14.29]:low[2].door(u,3.4)
    service=block(s,40.27,66.243,196.82,223.457,6.87,'bec0c1')
    for u in range(2,26,3):
        service[1].window(u,3.84,1.948,2.679)
        service[0].window(u,4.31,2.35,1.902)
    for z in [199.193,203.362,207.437,211.429,215.441,219.477]:
        s.box(52.15,7.168,z,22.442,.533,2.66,'677c84','window')
        for x in range(42,64,2):s.box(x,7.461,z,.12,.082,2.68,'bec0bf','alu',r=362)
    block(s,19.44,40.25,205.596,222.1,5.452,'a6b2b4')
    block(s,32.92,63.086,234.04,243.967,4.184,'bcbcba')
    block(s,14.655,28.244,235.576,242.433,3.754,'89969c')
    # Low hedge and intermittent ornamental crabapples below ribbon of dark windows.
    for z in np.arange(106.25,196.8,5.657):
        planter(s,81.552,z,4.333,5.633,.234,.829)
        s.plants.append(['tree',81.726,.297,z+R.uniform(-.416,.505),R.uniform(3.58,4.731),'plum'])
    for z in (202.81,214.41,224.22,233.69):
        s.plants.append(['tree',80.35,0,z,R.uniform(9.1,13.8),'plane'])
    for z in [211.26,229.548,241.197]:
        planter(s,82.09,z,3.252,10.95,.213,1.203)

def cabin(s,x,z,paint='dedfd7'):
    faces=block(s,x-.894,x+.894,z-1.11,z+1.11,2.897,paint,base=-.081,detail=False)
    for j,w in enumerate(faces):
        if j!=2:
            w.window(w.length/2,1.623,w.length-.449,1.265,.032,'425662','eceeea',split=2,shadow=False,r=270)
        else:w.door(w.length/2,.926,2.381,.023,False)
        w.box(w.length*.5,.361,.071,w.length,.695,.162,'a4abb2','panel')
        w.box(w.length*.5,2.604,.126,w.length+.12,.188,.311,'d0d1c9','painted')
    s.box(x,2.83,z,2.473,.187,2.814,'f1f1ed','panel')
    s.box(x,2.948,z,2.138,.068,2.519,'777d7a','steel')
    for d in [-1,1]:
        for f in [-1,1]:
            s.post(x+d*.884,0,z+f*1.105,2.897,.071,'e1e2d9','steel')
def barrier(s,x,z,side=1):
    s.box(x,.516,z,.312,1.063,.273,'dca43a','enamel',block='solid')
    s.box(x,.082,z,.366,.164,.312,'343333','rubber')
    s.box(x,1.077,z,.337,.107,.304,'edbb37','enamel')
    s.box(x,1.152,z,.186,.117,.161,'292929','rubber')
    for j in range(13):
        s.box(x+side*(.103+.015*j),1.282+j*.246,z+.149,.253,.089,.058,'e3e2d8' if j%3 else 'bc502f','painted',pitch=pi*.5-.061*side)
    s.blocker((x+side*.193,2.76,z+.149),(3.15,.091,.06),mat(0,pi*.5-.061*side),'fence')
def bin_unit(s,x,z):
    s.post(x,-.03,z,.822,.272,'dca623','painted','bollard',230)
    s.post(x,.747,z,.107,.28,'473f30',r=190)
    s.post(x,.859,z,.034,.242,'2b2b2c','rubber',r=175)
def campus(s):
    hall(s);testing(s)
    # Two guard houses, the first opposite the parking aisle, the second by the outbound arm.
    cabin(s,83.53,248.76)
    bin_unit(s,85.125,248.751)
    cabin(s,100.614,62.147,'d7dddd')
    bin_unit(s,102.345,60.628)
    fence(s,(99.34,56.73),(99.34,60.91),portable=True)
    fence(s,(99.34,63.62),(99.34,66.129),portable=True)
    barrier(s,98.576,57.52,-1)
    barrier(s,87.124,57.506,1)
    for x in [98.804,86.925]:
        islands(s,[(x-.487,55.865),(x+.519,55.865),(x+.507,60.038),(x-.483,60.033)],lambda x,z:-.012,'walk',rounded=.478)
    s.post(101.87,-.044,64.27,4.77,.069,'d5d6d2','steel','solid')
    s.beam((101.87,4.57,64.27),(100.99,4.57,64.27),.076,.082,'adb0ac','steel')
    s.box(100.994,4.461,64.27,.207,.157,.481,'c2c5c0','painted',roll=.31)
    s.box(100.994,4.383,64.531,.14,.11,.081,'282e2c','rubber',roll=.31)
    # Five moveable sections on a dropped kerb by the pedestrian crossing.
    fence(s,(99.368,92.187),(99.368,97.45),portable=True)
    fence(s,(72.34,63.665),(85.423,63.665),1.29,tone='b5c1b4')
    fence(s,(103.513,63.599),(212.27,65.141),1.691,tone='718574')
    fence(s,(214.,66.38),(298.21,68.36),1.73,tone='656e63')
    fence(s,(-119.76,61.713),(72.44,63.661),1.619,tone='888987')
    fence(s,(73.885,283.61),(83.45,283.61),1.486,tone='738272')
    for a,b in [(110.,126.782),(127.515,152.65)]:
        fence(s,(a,232.81),(b,232.81),height=1.148,tone='e9ebea',portable=True)
    fence(s,(101.719,218.284),(113.624,218.284),portable=True)
    fence(s,(109.219,285.26),(184.016,285.26),height=1.714,tone='868882')
    fence(s,(172.65,222.601),(172.65,282.764),height=1.343,tone='858b80')
    for z in [282.548,260.015,232.151]:
        for j in [-1,1]:
            u=169.117+j
            s.post(u,-.019,z,1.041,.071,'a9a99c','steel','bollard')
            s.post(u,.718,z,.095,.074,'a84826','painted')
    # Park apron, extra rows and large yellow parasols visible on the concourse
    for i in range(2):
        x=133.092+i*4.112
        s.post(x,-.01,225.643,3.22,.047,'b6aa82','steel','solid')
        s.post(x,-.023,225.643,.143,.377,'56544a','steel')
        m=s.mesh('plain',x,225.64,range_m=242)
        for a in range(10):
            p=2*pi*a/10.;q=p+2*pi/10.
            m.quad((x+.064*cos(p),3.273,225.643+.064*sin(p)),(x+.441*cos(p),1.221,225.643+.441*sin(p)),(x+.441*cos(q),1.221,225.643+.441*sin(q)),(x+.064*cos(q),3.273,225.643+.064*sin(q)),'e3b438' if a%2 else 'f7d361',side=(cos(p),0,sin(p)))
    for j in range(11):
        x=143.25+j*2.98
        if j!=4:s.drivers.append([x,-.007,228.45,pi/2,'white' if j%3 else 'silver'])
    for j in range(3):
        s.drivers.append([158.44+j*2.97,-.007,237.6,pi/2+R.uniform(-.05,.018),'white'])
    for x in [182,190,198,206]:
        for z in range(226,292,3):
            if R.random()<.33:continue
            s.drivers.append([x,-.038,z,0 if x%4 else pi,R.choice(['white','silver','black','ash'])])
    for x in range(27,86,3):
        if x>=78:continue
        for z in [72.,84.]:
            if R.random()<.2:continue
            s.drivers.append([x,-.038,z,pi/2,R.choice(['white','silver','black'])])
            for d in [-1,1]:line(s,(x+d*1.5,-.036,z-2.62),(x+d*1.5,-.036,z+2.62),.11)
    for i in range(4):
        z=98.644+i*2.893
        s.drivers.append([156.343,-.038,z,0.,'silver' if i%2 else 'white'])
    for x in range(104,170,6):
        for z in [291,298,304,311,318,325]:
            s.plants.append(['tree',x-.55+(z-291)*.22,-.08,z,R.uniform(10.,16.2),'poplar'])
    for z in [67.8,74.3,80.65,269.7,280.9]:
        x=81.012 if z<100 else 83.452
        planter(s,x,z,3.47,3.178,.173,.816)
        s.plants.append(['tree',x,.235,z,R.uniform(6.,9.4),'plane'])
    # Overtaken on approach to the school crossing in the film. Stand-ins for the queue at the left.
    for z in (139.794,128.468,121.679,114.167,107.801,99.279):
        s.drivers.append([85.111,-.038,z,pi/2+R.uniform(-.031,.022),'training'])
    for x in np.arange(-170,321,7.824):
        if 78<x<111 or -152<x<-102:continue
        s.plants.append(['tree',x,-.043,61.642+(x-63)*.0226,R.uniform(9.45,14.168),'poplar'])
    # Small U-shaped yard and low roofs to west
    for p in [(145.183,206.329,106.668,112.616),(202.612,209.076,112.624,182.945),(144.58,206.298,178.432,183.108)]:
        block(s,*p,3.331,'999f9f',roof='829798')
    islands(s,[(146.58,113.672),(202.43,113.672),(202.43,178.1),(146.58,178.1)],lambda x,z:-.027,'lawn',rounded=1.11)
    for _ in range(38):
        s.plants.append(['tree',R.uniform(147,201),.065,R.uniform(115,176),R.uniform(5.,10.),'maple'])
    for x in [110.69,152.74,168.218]:
        s.post(x,-.019,281.432,8.31,.102,'aab3af','steel','solid')
        for d in [-1,1]:
            s.beam((x,8.105,281.431),(x+d*1.286,8.719,281.431),.111,.141,'a4a9a7','steel')
            s.box(x+d*1.361,8.76,281.431,.867,.13,.44,METAL,'steel')

