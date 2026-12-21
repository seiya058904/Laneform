"""Parametric four-door driving-school sedan. See studies/vehicle-links.json for proportions."""
from form import *
from scipy.interpolate import PchipInterpolator
from functools import lru_cache
B='ffffff'
TRIM='202125'
BLACK='101115'
SILVER='c6cacf'
CHROME='ebece6'
def spline(points):
    f=PchipInterpolator(*zip(*points))
    return lru_cache(None)(lambda t:float(f(t)))
# Crown and feature lines from side profile, at axle coordinates +/-1.302. Roof 1.469 above road.
BACK=-2.209
NOSE=2.009
WIDTH=spline([(BACK,.714),(-2.135,.786),(-1.93,.827),(-1.53,.841),(-1.302,.844),(-.74,.842),(.36,.841),(1.302,.844),(1.63,.836),(1.84,.814),(1.96,.772),(NOSE,.708)])
BELT=spline([(BACK,.996),(-1.72,.998),(-1.3,.994),(-.73,.979),(-.22,.963),(.38,.94),(.91,.912),(1.09,.892),(1.5,.861),(1.79,.838),(1.959,.795),(NOSE,.752)])
CROWN=spline([(BACK,1.047),(-2.15,1.076),(-2.025,1.079),(-1.838,1.089),(-1.697,1.105),(-1.62,1.135),(-1.34,1.268),(-1.12,1.363),(-.868,1.429),(-.646,1.457),(-.326,1.469),(-.08,1.464),(.118,1.448),(.257,1.411),(.513,1.284),(.822,1.105),(1.057,.977),(1.163,.953),(1.46,.926),(1.68,.899),(1.9,.859),(NOSE,.807)])
WARP=spline([(BACK,-.098),(-2.02,-.042),(-1.665,-.052),(-1.01,-.043),(-.65,-.014),(.145,.029),(.887,.114),(1.03,.116),(1.43,.064),(1.87,.066),(NOSE,.107)])
LOW=spline([(BACK,.258),(-2.11,.243),(-1.75,.194),(-1.02,.175),(0.,.174),(1.16,.177),(1.69,.20),(1.93,.183),(NOSE,.193)])
def lip(x):
    # Sill turns inward below the door shut. Smooth return at the cut edge of each wheel arch.
    base=LOW(x)
    d=abs(abs(x)-1.302)
    if d<.368:return .314+.349*sqrt(1.-(d/.368)**2)
    if d<.398:return base+(.314-base)*(1.-(d-.368)/.03)
    return base
def normal_width(x,y):
    upper=BELT(x);a=upper-y
    # Fold and shadow line below the glazing, shallow reverse curvature at the rocker.
    f=WIDTH(x)-.002
    f-=.047*max(0.,1.-a/.126)**2
    f-=.0052*exp(-((a-.117)/.016)**2)
    f+=.0072*exp(-((a-.093)/.022)**2)
    f-=.018*exp(-((y-.436)/.094)**2)
    f+=.005*exp(-((y-.298)/.021)**2)
    f-=.043*max(0.,1.-(y-LOW(x))/.109)**1.35
    radial=hypot(abs(x)-1.302,(y-.315)*1.044)
    f+=.008*exp(-((radial-.398)/.033)**2)
    return f
def side(x,y,sign,off=0.):
    return (x,y,sign*(normal_width(x,y)+off))
def high(x):
    return CROWN(x)-min(.055,max(.024,(CROWN(x)-BELT(x))*.099))
def cross_width(x):
    return normal_width(x,BELT(x))-.404*(high(x)-BELT(x))+.009
def jamb(x,y,sign,off=0.):
    base=normal_width(x,BELT(x))
    t=(y-BELT(x))/max(.0002,high(x)-BELT(x))
    return (x,y,sign*(base+t*(cross_width(x)-base)+.013*sin(t*pi)+off))
def canopy(x,q):
    return (x+WARP(x)*(1-q*q),CROWN(x)-(CROWN(x)-high(x))*q*q,cross_width(x)*q)
def cutoff(front):return NOSE if front else BACK
def end_point(front,y,z,offset=0.):
    x=cutoff(front)
    t=min(1.,(y-LOW(x))/(high(x)-LOW(x)))
    if y>BELT(x):w=jamb(x,y,1)[2]
    else:w=normal_width(x,y)
    q=min(1.,abs(z)/w)
    r=(1.-q*q)
    if front:
        delta=.141-.033*(t**6)-.014*exp(-((y-.39)/.07)**2)
        delta-=.029*exp(-((y-.635)/.113)**4)*exp(-(q/.79)**8)
        delta-=.036*exp(-((y-.21)/.045)**2)
        delta-=.025*exp(-((y-.437)/.087)**2)*exp(-((q-.85)/.23)**2)
    else:
        # A recessed license frame, pressed lid, cut bumper line and tucked lower valance.
        delta=.142-.044*(t**5)-.055*exp(-((y-.797)/.131)**6)*exp(-(q/.697)**8)
        delta-=.016*exp(-((y-.612)/.023)**2)
        delta-=.015*exp(-((y-.329)/.039)**2)
        delta-=.072*exp(-((y-.231)/.069)**2)
        delta-=.018*exp(-((y-.741)/.148)**2)*exp(-((q-.74)/.11)**2)
    x+=(1 if front else -1)*(delta*(r**.72*(1.-t**7)+r*t**7)+offset)
    return x,y,z
def shell(c):
    n=c.count(164,24)
    grid=sorted(set(list(np.linspace(BACK,NOSE,n+1))+[BACK,NOSE,1.965,-2.183,-2.14,-1.85,1.827,1.928]+[s*(1.302+t*a) for s in [-1,1] for t in [-1,1] for a in [.368,.371,.382,.398,.402,.359,.337]]))
    for sign in (-1,1):
        outside=(0,0,sign)
        rows=[]
        for x in grid:
            lo,hi=lip(x),BELT(x)
            levels=np.linspace(lo,hi,c.count(42,8))
            rows.append([side(x,y,sign) for y in levels])
        c.skin('coach',rows,B,outside)
        # bevel into wheel wells
        paths=[[side(x,lip(x),sign,.0002),side(x,lip(x)-.003,sign,-.006),side(x,lip(x)-.006,sign,-.033)] for x in grid]
        c.skin('coach',paths,'c6c7c8',outer=(0,-1,0))
        for a in [-1,1]:
            subset=sorted(set([a*1.302-.398,a*1.302+.398]+[x for x in grid if abs(x-a*1.302)<.398]))
            if not c.lod:
                c.tube('coach',[side(x,lip(x)+.006,sign,.0007) for x in subset],.0057,'dee1e3',n=7)
            rows=[[side(x,lip(x)+.005,sign,-.025),(x,lip(x)+.02,.508*sign)] for x in subset]
            c.skin('liner',rows,'232326',outer=(0,-1,0))
            c.sheet('liner',[(x,lip(x)+.014,sign*.512) for x in subset],BLACK,outside)
        # Solid lower flanges and lower door crease
        c.round_box('coach',(0,.206,sign*.755),(1.798,.079,.088),.027,'e7e8eb')
        def side_strip(a,b,low,up,k='coach',col=B,offset=0.,cuts=4,N=32):
            nodes=np.linspace(a,b,c.count(N,4))
            rows=[[jamb(x,y,sign,offset) for y in np.linspace(low(x),up(x),c.count(cuts+1,2))] for x in nodes]
            c.skin(k,rows,col,outside)
            return nodes
        for a,b in [(BACK,-1.361),(.998,NOSE)]:
            side_strip(a,b,BELT,high,N=39)
        def base(x):return BELT(x)+.015
        def crown(x):
            edge=max(0.,.123-(x+1.361))
            return max(base(x)+.004,high(x)-.046-4.3*edge*edge)
        for a,b in [(-1.361,-.326),(-.23,.998)]:
            side_strip(a,b,BELT,base,cuts=2)
            xx=side_strip(a,b,base,crown,'glass','ffffff',cuts=9)
            side_strip(a,b,crown,high,cuts=3)
            if not c.lod:
                for y in [base,crown]:
                    c.tube('liner',[jamb(x,y(x),sign,.002) for x in xx],(.013,.009),TRIM,n=10)
                    c.tube('coach',[jamb(x,y(x),sign,.003) for x in xx],.0036,'6f7377',n=8)
            for x in (a,b):
                c.tube('liner',[jamb(x,y,sign,.003) for y in np.linspace(base(x),crown(x),7)],.016,TRIM,n=9)
        side_strip(-.326,-.23,BELT,high,'pillar','191a1e')
        side_strip(-1.158,-1.133,base,crown,'liner','272831',offset=.004,N=2)
        # window return, shut lines, C-pillar and turn-up to the leading edge
        if not c.lod:
            for x in (-.277,):
                c.tube('liner',[jamb(x,y,sign,.005) for y in np.linspace(BELT(x),high(x),12)],.0036,BLACK)
            c.tube('liner',[jamb(x,high(x),sign,.0003) for x in np.linspace(-1.219,.898,50)],.0034,'656767')
        for path in [
              [(.949,.911),(.959,.864),(.968,.721),(.942,.513),(.893,.32),(.878,.265)],
              [(-.274,.967),(-.251,.803),(-.226,.59),(-.205,.405),(-.2,.273)],
              [(-1.362,.992),(-1.33,.924),(-1.265,.822),(-1.006,.579),(-.926,.372),(-.871,.258)],
              [(-.88,.258),(-.734,.261),(-.21,.265),(.851,.265),(.878,.265)]]:
            pts=[]
            for a,b in zip(path,path[1:]):
                for x,y in np.linspace(a,b,1 if c.lod else 7,endpoint=False):
                    pts.append(side(x,y,sign,.0008))
            pts.append(side(*path[-1],sign,.0009))
            c.tube('shut',pts,.00365 if not c.lod else .0053,'393a3c',outside,n=7)
        for x in [-1.073,-.091]:
            y=BELT(x)-.128
            pos=side(x,y,sign,.004)
            c.ellipsoid('shut',pos,(.101,.029,.009),'878782',n=22,steps=8)
            c.round_box('coach',add(pos,(0,.008,sign*.009)),(.173,.027,.037),.013,'f6f7f2',steps=3)
            if not c.lod:
                c.round_box('liner',add(pos,(-.058,.008,sign*.012)),(.004,.027,.039),.001,'3a3d3c')
        if sign==1:
            outline=[]
            for x,y in fillet2([(-1.821,.801),(-1.671,.799),(-1.653,.941),(-1.809,.946)],.33):
                outline.append(side(x,y,sign,.002))
            c.tube('shut',outline,.0027,'474645',outside,n=6,closed=True)
    # Shell including windscreen, roof, C-pillars, mirrors and trunk.
    for a,b,is_glass in [(BACK,-1.696,False),(-1.696,-.915,True),(-.915,.217,False),(.217,1.035,True),(1.035,NOSE,False)]:
        xx=np.linspace(a,b,c.count(37,6))
        def seam(x):return .917-.008*cos(pi*(x-a)/(b-a)) if a>0 else .878-.062*cos(pi*(x-a)/(b-a))
        for j in (-1,0,1):
            def section(x):
                q=seam(x) if is_glass else .89
                return [(-1,-q),(-q,q),(q,1)][j+1]
            rows=[[canopy(x,u) for u in np.linspace(*section(x),c.count(38 if j==0 else 6,3))] for x in xx]
            k='windscreen' if is_glass and j==0 else 'coach'
            c.skin(k,rows,B,outer=(0,1,0))
            if k=='windscreen':
                for row in [rows[0],rows[-1],[r[0] for r in rows],[r[-1] for r in rows]]:
                    c.tube('liner',row,.011 if a<0 or row!=rows[-1] else .025,BLACK,n=9)
                if not c.lod and a<0:
                    for x in np.linspace(a+.10,b-.11,16):
                        u=seam(x)*.98
                        c.tube('heater',[canopy(x,v) for v in np.linspace(-u,u,32)],.00073,'6f564a',n=4)
        if not is_glass:
            for d in (-1,1):
                c.tube('shut',[canopy(x,.907*d) for x in xx],.0036,'4d5354',n=6)
            if a>0:
                for d in (-1,1):
                    c.tube('coach',[canopy(x,min(.819,.57+(x-a)*.25)*d) for x in xx],.0039,'eceeec',n=6)
    c.round_box('liner',(-.055,.197,0),(3.889,.032,1.101),.014,BLACK)
    c.round_box('liner',(-1.911,.281,0),(.565,.029,1.371),.014,BLACK)
    c.round_box('liner',(1.807,.202,0),(.349,.034,1.301),.014,BLACK)
    for front in [False,True]:
        x=cutoff(front)
        rows=[]
        for y in np.linspace(LOW(x),high(x),c.count(42,10)):
            progress=(y-LOW(x))/(high(x)-LOW(x))
            w=jamb(x,y,1)[2] if y>BELT(x) else normal_width(x,y)
            rows.append([add(end_point(front,y,t*w),(0,(CROWN(x)-high(x))*(1.-t*t)*progress**6,0)) for t in np.linspace(-1,1,c.count(63,14))])
        c.skin('coach',rows,B,outer=(1 if front else -1,0,0))
        # Deliberately closed endpoint row to eliminate a sub-mm crack at the bonnet lip
        c.skin('coach',[rows[-1],[canopy(x,t) for t in np.linspace(-1,1,len(rows[-1]))]],B,outer=(0,1,0))
def fillet2(points,r=.186):
    return [(x,y) for x,y,z in fillet([(x,y,0.) for x,y in points],r,5)]

def contour(c,project,outline,k,col,normal,rounding=.18,n=5,bead=None):
    nodes=fillet2(outline,rounding) if rounding else outline
    poly=[]
    for a,b in zip(nodes,nodes[1:]+[nodes[0]]):
        nseg=max(1,ceil(math.dist(a,b)/(.062 if not c.lod else .136)))
        poly.extend(np.linspace(a,b,nseg,endpoint=False))
    cen=np.mean(nodes,axis=0)
    if c.lod >= 2:
        if k in ('lens','red_glass'):
            n=3
        else:
            poly=outline; n=2
    elif c.lod == 1 and k not in ('lens','red_glass'):
        poly=outline; n=2
    points=[[project(*mix2(cen,p,t)) for p in poly] for t in np.linspace(.01,1.,n)]
    orientation=0.
    for a,b in zip(points[-1],points[-1][1:]+points[-1][:1]):
        orientation+=dot(cross(sub(a,project(*cen)),sub(b,project(*cen))),normal)
    c.skin(k,points,col,flip=orientation<0,periodic=True)
    c.sheet(k,points[0],col,normal)
    if bead:c.tube(bead[0],points[-1],bead[1],bead[2],hint=normal,n=8,closed=True)
def mix2(a,b,t):
    return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
def plate(c,front,training=True):
    d=1 if front else -1
    p=(2.144,.466,0) if front else (-2.308,.794,0)
    c.round_box('liner',p,(.022,.161,.464),.008,'292b2d',steps=2)
    c.decal('exam_plate' if training else 'street_plate',add(p,(d*.012,0,0)),(0,0,-d*.44),(0,.14,0))
    if not c.lod:
        for y in [-1,1]:
            for z in [-1,1]:
                c.cylinder('alloy',add(p,(d*.013,y*.057,z*.11)),(d,0,0),.005,.004,'a59d81',12)
def badge(c,p,scale_factor,front=True):
    d=1 if front else -1
    def make(z,y,off):
        return (p[0]+d*off*scale_factor,p[1]+y*scale_factor,p[2]-z*scale_factor*d)
    def crest(pts,height,k,col,edge=None):
        contour(c,lambda z,y:make(z,y,height),pts,k,col,(d,0,0),.13,2,edge)
    crest([(-.116,.042),(.116,.042),(.035,-.047),(-.039,-.047)],0,'obsidian','151515',('alloy',.006*scale_factor,CHROME))
    crest([(-.086,.027),(.081,.027),(.021,-.03),(-.029,-.03),(-.038,-.017),(.003,-.017),(.042,.014),(-.074,.014)],.004,'alloy',CHROME)
    c.tube('alloy',[make(z,y,.008) for z,y in [(-.027,-.021),(.013,-.021),(.059,.019)]],.008*scale_factor,CHROME,n=10)
def facings(c,training=True,alt=False):
    for front in [True,False]:
        sign=1 if front else -1
        def e(z,y,o=.006):
            return end_point(front,y,z,o)
        def patch(pts,k,col,off=.006,rad=.125,line=None):
            contour(c,lambda z,y:e(z,y,off),pts,k,col,(sign,0,0),rad,7,line)
        def seam(pts,o=.01,r=.003,col='343536',k='shut'):
            ln=[]
            for a,b in zip(pts,pts[1:]):
                for u in loop(0.,1.,max(1,ceil(math.dist(a,b)/.024))):
                    z,y=mix2(a,b,u)
                    ln.append(e(z,y,o))
            ln.append(e(pts[-1][0],pts[-1][1],o))
            c.tube(k,ln,r,col,n=7)
        plate(c,front,training)
        if front:
            grille=[(-.498,.751),(.498,.751),(.652,.684),(.44,.551),(.327,.54),(-.327,.54),(-.44,.551),(-.652,.684)]
            if alt:grille=[(-.545,.738),(.545,.738),(.426,.557),(.34,.525),(-.34,.525),(-.426,.557)]
            patch(grille,'obsidian','14171a',.008,.281,('alloy',.009,'c0c3c1'))
            if not alt:
                for i in range(-6,7):
                    for j in range(3):
                        z=(i+sign_value(i)*.36*(j%2))*.074
                        if abs(z)<.13 or abs(z)>.363+.047*j:continue
                        y=.573+.066*j
                        points=[(z+dx*sign_value(i),y+dy) for dx,dy in [(-.033,.014),(.014,.014),(.032,-.014),(-.014,-.014)]]
                        if not c.lod:
                            patch(points,'alloy','a7aaac',.013,.0)
                        else:seam(points[:2],.016,.006,'949698','alloy')
                badge(c,(2.126,.656,0),1.11,True)
            else:
                c.cylinder('alloy',(2.153,.651,0),(1,0,0),.062,.015,'878886',18)
            for d in [-1,1]:
                front_light=[(.434,.757),(.686,.776),(.733,.726),(.747,.634),(.582,.617),(.446,.703)]
                reflect=[(.477,.733),(.677,.754),(.71,.686),(.583,.655)]
                patch([(d*z,y) for z,y in front_light],'pillar','23262d',.011,.18,('shut',.006,'1b1d24'))
                patch([(d*z,y) for z,y in reflect],'alloy','c2c7cc',.016)
                if c.lod < 2:
                    # Keep projector housings & bulbs cleanly recessed BEHIND the .038 crystal glass lens!
                    for z,y,r in [(.546,.71,.036),(.635,.697,.042)]:
                        axis=(.96,0,d*.28)
                        c.cylinder('alloy',e(d*z,y,.015),axis,r,.018,CHROME,30,bevel=.004)
                        c.cylinder('lamp_front',e(d*z,y,.024),axis,r*.70,.012,'ede8d8',28,bevel=.004)
                        c.cylinder('lamp_front',e(d*z,y,.030),axis,r*.34,.008,'faf4e4',22)
                    # Sleek lower LED DRL accent strip inside the headlamp assembly
                    seam([(d*.485,.696),(d*.588,.632),(d*.718,.646)],.031,.005,'f2f5f8','lamp_front')
                patch([(d*z,y) for z,y in front_light],'lens','cbd5e0',.038,.18)
                patch([(d*z,y) for z,y in [(.683,.68),(.713,.688),(.73,.631),(.674,.635)]],'blinker_l' if d<0 else 'blinker_r','b38d42',.035)
                patch([(d*z,y) for z,y in [(.579,.468),(.718,.552),(.765,.38),(.75,.294),(.703,.293),(.57,.424)]],'obsidian','141519',.005,.19)
                seam([(d*.61,.425),(d*.736,.334)],.01,.006,'35363b','trim')
                side_glass(c,True,d)
            patch([(-.692,.287),(-.468,.373),(.468,.373),(.692,.287),(.604,.255),(-.58,.255)],'liner','101012')
            for y in [.276,.305,.334]:
                seam([(-.493,y),(.493,y)],.011,.005,'383739','trim')
            seam([(-.684,.768),(0,.791),(.684,.768)],.005,.004)
            seam([(-.457,.751),(.457,.751)],.014,.007,CHROME,'alloy')
        else:
            # Tailgate and bumper are separate, nested panels.
            badge(c,(-2.334,.957,0),.762,False)
            seam([(-.42,.903),(-.285,.898),(.285,.898),(.42,.903)],.009,.011,'29272a','liner')
            for d in [-1,1]:
                seam([(d*.619,1.016),(d*.555,.819),(d*.525,.689),(d*.454,.622),(d*.401,.612),(0,.612)],.007)
                seam([(d*.741,.553),(d*.503,.545),(0,.541)],.003,.002,'b3b8bd','coach')
                tail=[(.299,.894),(.493,.909),(.56,.944),(.675,.951),(.742,.899),(.747,.778),(.564,.796),(.339,.832)]
                patch([(d*u,v) for u,v in tail],'red_glass','64191c',.012,.17,('shut',.006,'2a191b'))
                patch([(d*u,v) for u,v in [(.332,.885),(.518,.897),(.534,.859),(.45,.847),(.36,.856)]],'reverse','b7b5a8',.021,.3)
                patch([(d*u,v) for u,v in [(.549,.908),(.673,.937),(.728,.889),(.731,.817),(.553,.833)]],'brake','a22221',.017,.13)
                patch([(d*u,v) for u,v in [(.528,.916),(.586,.935),(.581,.837),(.541,.837)]],'blinker_l' if d<0 else 'blinker_r','8e2817',.022,.22)
                for j in range(3):
                    seam([(d*(.583+.038*j),.853),(d*(.606+.039*j),.919)],.024,.007,'8d181c','red_glass')
                seam([(d*.557,.925),(d*.542,.791)],.029,.004)
                side_glass(c,False,d)
                seam([(d*.693,.386),(d*.51,.389),(d*.358,.374),(0,.374)],.005,.022,'141516','liner')
                patch([(d*u,v) for u,v in [(.433,.377),(.54,.416),(.722,.405),(.747,.332),(.462,.358)]],'liner','262829',.007)
                seam([(d*.594,.377),(d*.719,.366)],.014,.009,'8f1d20','red_glass')
            if not c.lod:
                # Relief badges and a fictional examination plate keep the source plates private.
                for a,b,k in [(-.395,.205,'marque_cn'),(.391,.218,'marque_rear')]:
                    p=e(a,.729,.019)
                    c.decal(k,p,scale(norm((-.104*sign_value(a),0,1)),b),(0,.025,0))
                lip_points=[e(z,.311-.015*abs(z),.008) for z in np.linspace(-.52,.52,40)]
                c.tube('trim',lip_points,.006,'999d9f',n=6)
            c.round_box('liner',(-2.011,.234,.141),(.292,.088,.512),.041,'3b3833')
            c.cylinder('steel_brush',(-2.147,.203,-.47),(-1,0,0),.035,.117,'656262',20)
            c.cylinder('liner',(-2.209,.203,-.47),(-1,0,0),.032,.01,BLACK,20)
def side_glass(c,front,d):
    a=[(2.006,.766),(1.906,.791),(1.774,.743),(1.853,.639),(2.009,.634)] if front else [(-2.209,.924),(-2.159,.93),(-2.008,.879),(-2.043,.758),(-2.209,.781)]
    if front:
        contour(c,lambda x,y:side(x,y,d,.0095),a,'steel_brush','46474a',(0,0,d),.16,5)
        c.tube('alloy',[side(1.837,.711,d,.005),side(1.921,.735,d,.005),side(2.009,.744,d,.005)],.007,'8f9091')
    contour(c,lambda x,y:side(x,y,d,.012),a,'lens' if front else 'red_glass','717a84' if front else '6d1516',(0,0,d),.16,5,('shut',.004,'2b282b'))
def sign_value(x):return -1 if x<0 else 1

def rim(c,x,z,sign,windmill=False):
    p=(x,.3015,z)
    if c.lod < 2:p=(0.,0.,0.)
    def wheel(u=0.,r=0.,a=0.):
        return add(p,(r*cos(a),r*sin(a),u*sign))
    axis=(0,0,sign)
    # 185/60R15. Shoulder radius, side wall, bead, rim and four circumferential grooves.
    profile=[(-.078,.17),(-.084,.202),(-.095,.251),(-.093,.277),(-.088,.289),(-.077,.298)]
    if not c.lod:
        for t in [-.056,-.019,.019,.056]:
            profile.extend([(t-.004,.302),(t-.003,.296),(t+.003,.296),(t+.004,.302)])
    profile.extend([(.077,.298),(.088,.289),(.093,.277),(.096,.248),(.091,.209),(.083,.199),(.07,.161)])
    c.spindle('rubber',p,axis,profile,'232426',96 if not c.lod else 49,False)
    c.cylinder('liner',wheel(.018),axis,.196,.114,'232427',60)
    c.spindle('alloy',p,axis,[(.049,.19),(.082,.198),(.091,.201),(.092,.191),(.085,.177),(.079,.175)],'bfc1be',74,False)
    c.cylinder('alloy',wheel(.09),axis,.075,.017,'c1c3ca',52,bevel=.005)
    if not c.lod:
        for r,t in [(.253,.095),(.22,.094),(.272,.093),(.222,.094)]:
            c.tube('rubber',[wheel(t,r,a) for a in loop(0,tau,88)],.00165,'242729',axis,5,True)
        for j,a in enumerate(loop(0,tau,72)):
            for o in [-1,1]:
                path=[wheel(.034*o,.3018,a-.06),wheel(.073*o,.3001,a),wheel(.087*o,.289,a+.012)]
                c.tube('tread',path,.00157,'161719',axis,n=4)
    if c.lod < 2:
        c.cylinder('steel_brush',wheel(.061),axis,.131,.018,'777775',36 if c.lod else 52)
        c.cylinder('liner',wheel(.072),axis,.084,.017,'373534',28 if c.lod else 36)
        c.group='caliper_l' if sign<0 else 'caliper_r'
        c.round_box('trim',add(p,(.093,.04,sign*.067)),(.057,.108,.032),.012,'444443')
        c.group='wheel_left' if sign<0 else 'wheel_right'
    for a in loop(0,tau,5):
        if not c.lod:
            c.cylinder('obsidian',wheel(.10,.047,a),axis,.013,.015,'303334',19,bevel=.002)
            c.cylinder('alloy',wheel(.107,.047,a),axis,.0087,.012,'a9acb2',6)
        for j in [-1,0,1]:
            b=a+.628+j*.335
            center=wheel(.088,.122,b)
            if not c.lod:
                basis=mat(0,b,0)
                c.round_box('alloy',center,(.135,.028,.017),.0068,'c9cacc',basis,2)
                c.round_box('alloy',wheel(.082,.146,b),(.083,.039,.012),.004,'9b9b9a',basis)
            else:
                c.sheet('alloy',[wheel(.095,.055,b-.249),wheel(.091,.192,b-.081),wheel(.091,.192,b+.081),wheel(.095,.055,b+.249)],'c7cad2',axis)
    c.cylinder('obsidian',wheel(.106),axis,.03,.012,'252528',34,bevel=.003)
    if not c.lod:
        for p1,p2 in [((-.017,.006),(.017,.006)),((.017,.006),(.003,-.006)),((.003,-.006),(-.005,-.006))]:
            c.tube('alloy',[add(p,(a,b,sign*.114)) for a,b in (p1,p2)],.0026,CHROME,n=6)
def mirrors(c):
    for d in [-1,1]:
        p=(.832,1.008,d*.912)
        yaw=d*(.187 if d<0 else .38)
        b=mat(yaw,-.062)
        c.round_box('liner',(.859,.952,d*.788),(.157,.068,.119),.03,TRIM,mat(-.214*d))
        c.tube('liner',[(.876,.946,d*.784),(.866,.953,d*.918),(.816,.976,d*.952)],.029,'27282c',n=16)
        c.ellipsoid('liner',p,(.085,.065,.113),'22252a',b)
        c.ellipsoid('coach',add(p,(.014,.017,.001*d)),(.077,.054,.111),B,b)
        c.round_box('liner',add(p,scale(b[0],-.056)),(.059,.117,.22),.022,'1f2023',b,3)
        a=add(p,scale(b[0],-.087))
        c.decal('mirror_l' if d<0 else 'mirror_r',a,scale(b[2],.191),(0,.091,0))
        if not c.lod:
            outline=[add(a,add(scale(b[2],x),(0,y,0))) for x,y in fillet2([(-.097,-.045),(-.097,.045),(.097,.045),(.097,-.045)],.22)]
            c.tube('liner',outline,.0053,'292b30',b[0],n=8,closed=True)
        if c.lod < 2:
            # Additional instructor convex mirror above the normal left door mirror.
            if d<0:
                a=add(a,(.016,.102,.014))
                c.round_box('liner',add(a,scale(b[0],.022)),(.042,.072,.121),.016,'282a2b',b,3)
                c.decal('mirror_aux',a,scale(b[2],.105),(0,.058,0))
def roof_unit(c):
    # Small driving-test roof light box, white with red markings as in the supplied parking footage.
    for d in [-1,1]:
        for x in [-.274,.018]:
            c.round_box('liner',(x,1.479,d*.267),(.056,.054,.085),.015,TRIM)
    c.round_box('liner',(-.119,1.498,0),(.353,.029,.73),.014,'38393b',steps=3)
    c.round_box('sign_shell',(-.119,1.59,0),(.312,.167,.683),.04,'fff8e4',steps=4)
    for d in [-1,1]:
        c.decal('exam_roof',(-.119+d*.157,1.591,0),(0,0,-d*.592),(0,.116,0))
        c.round_box('sign_shell',(-.12,1.55,d*.343),(.214,.012,.005),.002,'b9442d')
    c.cylinder('obsidian',(.061,1.481,0),(0,1,0),.053,.035,'21232a',24)
    c.tube('liner',[(.059,1.493,0),(.055,1.534,0),(.033,1.575,0)],.006,'151519')
    for d in [-1,1]:
        # Door lettering is represented using an original graphic, without a real student ID.
        a=side(.412,.743,d,.004)
        c.decal('exam_door',a,(.604*d,0,0),(0,.088,0))
def exterior(c,training=True,alt=False):
    shell(c)
    facings(c,training,alt)
    mirrors(c)
    if training:roof_unit(c)
    if not c.lod:
        c.round_box('liner',(.189,.165,0),(1.338,.041,1.107),.024,'25282a')
        c.cylinder('steel_brush',(-.256,.126,-.308),(1,0,0),.022,2.86,'484642')
        for d in [-1,1]:
            for u in [-1,1]:
                c.tube('steel_brush',[(1.302*u,.307,.69*d),(1.302*u,.179,.449*d),(1.302*u,.16,.384*d)],.036,'282927')
        for d in [-1,1]:
            # Wiper arms park along the lower edge of the shared front glazing.
            p=[add(canopy(1.02-j*.013,d*(.69-.235*j)),(0,.009,0)) for j in range(4)]
            c.tube('liner',p,.007,TRIM,n=8)
            path=[add(canopy(.989,t*d),(0,.009,0)) for t in np.linspace(.086,.825,18)]
            c.tube('liner',path,(.011,.008),'17191c',n=9)
    for d in [-1,1]:
        if c.lod < 2:
            c.group='wheel_left' if d<0 else 'wheel_right'
            rim(c,0,0,d)
        else:
            for u in [-1,1]:rim(c,1.302*u,(.73 if u>0 else .75)*d,d)
    c.group='shell'

