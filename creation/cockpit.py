"""Physical cabin and controls. All interior dimensions are fit to the shared shell."""
from saloon import *
DARK='1a1b20'
DASH='26282e'
KNIT='2e3036'
HIDE='23252b'
PALE='c0bcb5'
GRAIN='36383e'
E=(1,0,0)
U=(0,1,0)
Z=(0,0,1)
BACKWARD=(-1,0,0)
def polar(center,r,a):
    return add(center,(0,r*cos(a),r*sin(a)))
def ring(c,p,rad,size,col,k='alloy',n=68):
    c.tube(k,[polar(p,rad,t) for t in loop(0,tau,n)],size,col,hint=E,n=10,closed=True)
def squircle(c,k,center,radii,basis,col,power=.52,n=48):
    def f(t):return copysign(abs(t)**power,t)
    rows=[]
    for v in np.linspace(-pi*.5+.0003,pi*.5-.0003,21):
        row=[]
        for u in loop(0,tau,n):
            p=(radii[0]*f(cos(v))*f(cos(u)),radii[1]*f(sin(v)),radii[2]*f(cos(v))*f(sin(u)))
            row.append(add(center,transform(p,basis)))
        rows.append(row)
    c.skin(k,rows,col,periodic=True)
def vent(c,y,z,x):
    p=(x,y,z)
    c.cylinder('vinyl',p,E,.069,.067,DARK,56,.005)
    p=add(p,(-.035,0,0))
    ring(c,p,.061,.007,'47494b','trim')
    ring(c,p,.0588,.0036,CHROME)
    ring(c,p,.0477,.002,'575759','trim')
    c.cylinder('liner',p,E,.056,.004,'111217',52)
    for j in range(-3,4):
        off=.014*j
        w=sqrt(.053**2-off**2)*2
        c.round_box('trim',add(p,(-.003,off,0)),(.017,.0047,w),.0013,'282932',mat(0,-.3))
    for i in [-1,1]:
        c.round_box('liner',add(p,(.002,0,.022*i)),(.014,.082,.004),.0012,'17181b')
    c.round_box('obsidian',add(p,(-.014,0,0)),(.012,.014,.055),.005,'292a2e')
    c.round_box('alloy',add(p,(-.020,.001,0)),(.002,.0038,.044),.0006,'888b8b')
def steering(c):
    # left hand drive, nominal diameter .37 m; shares column angle with the state-dependent hub
    c.group='steer'
    points=[];radii=[]
    for a in loop(0,tau,156):
        y=.173*cos(a)
        if y<-.154:y=-.154+(y+.154)*.35
        grip=exp(-((abs(y)-.069)/.029)**2)
        points.append((-.0055*grip,y,.173*sin(a)))
        radii.append((.018+.003*grip,.0168+.002*grip))
    c.tube('leather',points,.017,HIDE,E,n=24,closed=True,radii=radii)
    for a in [1.303,1.838,4.49,4.985]:
        pi0=polar((0,0,0),.173,a)
        c.tube('liner',[add(pi0,(-.001+.0182*sin(t),.017*cos(t)*cos(a),.017*cos(t)*sin(a))) for t in loop(0,tau,18)],.00085,'18191b',n=5,closed=True)
    def pad(pts,x,k,col,r=.21,width=.005):
        contour(c,lambda z,y:(x+.13*z*z+.11*y*y,y,z),pts,k,col,BACKWARD,r,5,(k,width,col) if width else None)
    for d in [-1,1]:
        p=[(.03,.033),(.149,.04),(.165,.029),(.173,-.019),(.092,-.031),(.069,-.047),(.039,-.038)]
        pad([(z*d,y) for z,y in p],-.01,'obsidian','1f2126',.26,.008)
        c.tube('trim',[(.013,-.011,.063*d),(.01,.002,.095*d),(.006,.008,.166*d)],(.024,.034),'232327',n=16)
        pad([(z*d,y) for z,y in [(.092,.034),(.139,.036),(.15,.012),(.128,.002),(.095,.007)]],-.013,'trim','2b2c31',.35,.003)
        c.tube('alloy',[(-.016,-.011,.088*d),(-.014,-.013,.116*d),(-.012,-.004,.151*d)],.0014,'6e7173',n=8)
        c.tube('obsidian',[(-.005,-.045,.055*d),(-.003,-.084,.041*d),(-.001,-.152,.024*d)],(.014,.014),'17181d',n=14)
    pad([(-.042,-.088),(.042,-.088),(.025,-.147),(-.024,-.147)],-.006,'obsidian','25262a',.36,.007)
    c.cylinder('liner',(.019,0,0),E,.076,.071,'292b30',44,.009)
    shield=[(-.079,.042),(-.043,.062),(.041,.062),(.079,.042),(.083,.006),(.051,-.056),(.029,-.079),(-.027,-.079),(-.052,-.057),(-.082,.003)]
    pad(shield,-.024,'alloy','aaa99e',.628,.0027)
    pad(shield,-.029,'leather','393a3f',.65,.0029)
    pad([(z*.986,y*.978) for z,y in shield],-.038,'leather','38393d',.68,.0019)
    badge(c,(-.042,.019,0),.326,False)
    # embossing below hub
    for z in [-1,1]:
        c.tube('trim',[(-.039,-.035,z*.018),(-.039,-.035,z*.026)],.0008,'505259',n=6)
    c.group='inside'
    c.cylinder('liner',(.538,.845,-.361),(.922,-.387,0),.061,.249,'1f2125',48,.006)
    for d in [-1,1]:
        c.tube('trim',[(.49,.89,-.361+d*.047),(.461,.903,-.361+d*.119),(.448,.92,-.361+d*.161)],.012,TRIM,n=16)
        p=(.444,.92,-.361+d*.176)
        c.round_box('trim',p,(.028,.025,.068),.011,'25272d',mat(.26*d,0,0),steps=3)
        c.cylinder('trim',add(p,(0,0,.025*d)),Z,.015,.008,'15171a',32)
        c.cylinder('trim',add(p,(0,0,.03*d)),Z,.015,.002,'686b6e',32)
def gauges(c):
    p=(.721,.928,-.361)
    c.round_box('liner',p,(.094,.175,.324),.038,'151519',steps=4)
    # Padded gauge hood, undercut rim
    rows=[]
    for x in np.linspace(.563,.825,23):
        j=1.-(x-.563)/.262
        row=[]
        for a in np.linspace(-pi*.5-.185,pi*.5+.185,58):
            row.append((x+.079*j*(1.-cos(a)),.91+(.104+j*.026)*cos(a),-.361+.171*sin(a)))
        rows.append(row)
    c.skin('vinyl',rows,'22242a',outer=U)
    c.tube('leather',rows[0],(.013,.011),HIDE,E,n=16)
    c.tube('obsidian',[(x+.007,y-.011,z) for x,y,z in rows[0]],.004,'1b1b20',E,n=10)
    for i in [-1,1]:
        pos=(.662,.93,-.361+.096*i)
        c.cylinder('liner',pos,E,.068,.059,'14161a',76,.006)
        center=add(pos,(-.032,0,0))
        c.decal('tacho' if i<0 else 'speed',center,(0,0,.127),(0,.127,0))
        ring(c,add(center,(-.001,0,0)),.0633,.0032,'8b8f92')
        ring(c,add(center,(-.001,0,0)),.066,.0026,'28292c','trim')
        c.group='speed_needle' if i>0 else 'tach_needle'
        c.tube('needle',[(0,0,-.012),(-.001,0,.007),(-.001,0,.053)],.0023,'e73a20',n=7,radii=[.003,.002,.00084],caps=True)
        c.cylinder('liner',(-.004,0,0),E,.009,.008,TRIM,18,.002)
        c.cylinder('alloy',(-.008,0,0),E,.005,.002,'6c7275',22)
        c.group='inside'
    c.round_box('obsidian',(.667,.927,-.361),(.079,.112,.068),.004,'17181d')
    c.decal('driver_display',(.626,.926,-.361),(0,0,.058),(0,.097,0))
    for d in [-1,1]:
        c.decal('arrow_l' if d<0 else 'arrow_r',(.629,.976,-.361+d*.054),(0,0,.024*d),(0,.013,0),side=BACKWARD)
def dashboard(c):
    # Loft a padded, curved dash from glovebox return to windscreen.
    dash_profile=[(.787,.477),(.742,.492),(.628,.65),(.609,.779),(.599,.854),(.608,.931),(.635,.975),(.696,1.001),(.83,1.011),(.96,.989),(1.169,.899)]
    rows=[]
    for z in np.linspace(-.764,.764,61):
        q=abs(z)/.764
        xoff=.038*q*q-.045*exp(-(z/.169)**4)+.199*exp(-((z+.361)/.178)**12)
        rows.append([(x+xoff*(1.-j/12)-.1*q**3*(j/10)**4,y-.039*q*q,z) for j,(x,y) in enumerate(dash_profile)])
    c.skin('vinyl',rows,'373941',outer=(-1,1,0))
    c.round_box('vinyl',(.839,.704,0),(.406,.417,1.462),.051,'212329',steps=4)
    # Dash top vents and defroster slots
    for i in [-1,1]:
        path=[]
        for z in np.linspace(.065,.556,25):
            path.append((.943-.133*z*z,.993-.068*z*z,z*i))
        c.tube('liner',path,(.015,.005),'1e1f24',E,n=10)
        c.ellipsoid('liner',(.751,.987,.648*i),(.069,.006,.042),'232429',n=32)
    # Gloss line and passenger fascia
    for d in [-1,1]:
        g=[(.60-.036*exp(-(z/.18)**4)+.024*z*z,.826+.017*abs(z),d*z) for z in np.linspace(.016,.741,38)]
        c.tube('trim',g,(.006,.013),'22232a',E,n=12)
        c.tube('alloy',[(x-.001,y+.005,z) for x,y,z in g],.0026,'808080',n=8)
    c.round_box('liner',(.598,.711,.428),(.071,.219,.494),.023,'25262d',steps=3)
    c.round_box('vinyl',(.584,.715,.428),(.054,.205,.479),.018,'34363c',steps=3)
    c.round_box('trim',(.55,.763,.428),(.026,.024,.113),.009,'1d1f23',steps=3)
    for z in [-.641,-.100,.1,.641]:
        vent(c,.917 if abs(z)<.3 else .904,z,.587 if abs(z)<.3 else .638)
    c.round_box('liner',(.564,.877,0),(.051,.041,.051),.006,'282a2f')
    c.tube('needle',[(.538,.867,-.013),(.538,.89,0),(.538,.867,.013)],.0018,'b73228',E,n=6,closed=True)
    c.round_box('obsidian',(.595,.719,0),(.143,.235,.354),.036,'262629',steps=5)
    c.round_box('trim',(.548,.72,0),(.067,.207,.321),.02,'39393b',steps=4)
    c.round_box('liner',(.531,.757,0),(.042,.108,.306),.009,'17191b',steps=3)
    c.decal('console',(.509,.753,0),(0,0,.231),(0,.088,0))
    for z in [-.137,.137]:
        c.cylinder('alloy',(.497,.729,z),E,.017,.036,'9c9991',38,.002)
        c.cylinder('obsidian',(.489,.729,z),E,.014,.027,'26262a',40,.002)
        for dy in [.761,.784]:c.round_box('trim',(.509,dy,z),(.012,.018,.024),.003,'343334')
    for z in [-.089,0,.089]:
        p=(.511,.65,z)
        c.cylinder('liner',p,E,.04,.043,TRIM,48,.004)
        ring(c,add(p,(-.02,0,0)),.036,.0024,'acaca7')
        c.cylinder('vinyl',add(p,(-.023,0,0)),E,.027,.021,'35363c',40,.004)
        c.round_box('trim',add(p,(-.034,0,0)),(.008,.049,.011),.004,'202124',mat(0,0,.3+z*8))
    # Air and headlight controls, pedals under dash
    c.cylinder('trim',(.594,.762,-.641),E,.055,.101,'24262b',52,.005)
    c.cylinder('alloy',(.544,.762,-.641),E,.032,.024,'898a89',56)
    c.round_box('trim',(.531,.762,-.641),(.022,.06,.024),.007,TRIM,mat(0,0,.31))
    for z in (-.39,-.287):
        c.tube('steel_brush',[(.712,.681,z),(.755,.498,z),(.686,.404,z)],.01,'5a5552')
        c.round_box('rubber',(.68,.408,z),(.02,.082,.046),.008,'28282b',mat(0,.35))
    gauges(c);steering(c)

def passenger_monitor(c):
    p=(.455,.836,.394)
    b=mat(.251,-.13)
    def center(x,y,z):return add(p,transform((x,y,z),b))
    c.tube('trim',[(.593,.736,.384),(.519,.809,.398),(.481,.842,.381)],.025,'252629',n=16)
    c.round_box('rubber',p,(.035,.204,.295),.012,'24262e',b,4)
    c.round_box('trim',center(-.006,.006,0),(.035,.194,.285),.012,'323742',b,3)
    c.decal('exam_display',center(-.024,.007,0),scale(b[2],.261),scale(b[1],.152))
    c.round_box('trim',center(-.029,.107,0),(.107,.012,.296),.005,'1d4574',b,3)
    for d in [-1,1]:
        c.round_box('trim',center(-.025,.021,d*.143),(.094,.178,.011),.005,'1f4675',b,3)
    c.round_box('trim',center(-.027,-.076,0),(.008,.022,.044),.004,'666d75',b,3)
    c.tube('liner',[center(0,-.1,.09),(.47,.628,.397),(.492,.572,.396),(.522,.511,.284),(.528,.571,.133)],.0045,'24242b')
def chairs(c):
    # Neutral cloth with separate bolsters, headrests and stitched welts.
    for d in [-1,1]:
        z=.35*d
        squircle(c,'fabric',(-.027,.444,z),(.284,.091,.253),mat(0,-.057),KNIT,.54)
        squircle(c,'weave',(-.026,.492,z),(.23,.051,.162),mat(0,.047),'47494d',.51)
        for sign in [-1,1]:
            squircle(c,'fabric',(-.063,.498,z+.185*sign),(.236,.059,.064),mat(0,.089),'35373b',.66)
        squircle(c,'fabric',(-.317,.801,z),(.108,.316,.237),mat(0,.222),KNIT,.51)
        squircle(c,'weave',(-.246,.791,z),(.052,.285,.166),mat(0,.229),'49494c',.54)
        for sign in [-1,1]:
            squircle(c,'fabric',(-.242,.737,z+.169*sign),(.089,.242,.063),mat(0,.219),'323338',.64)
            c.tube('weave',[(-.16,.597,z+.128*sign),(-.18,.719,z+.131*sign),(-.232,.891,z+.133*sign),(-.279,1.043,z+.124*sign)],.0024,'585858')
            c.cylinder('alloy',(-.389,1.122,z+.073*sign),(-.06,.997,0),.008,.148,'999c9b',24)
        squircle(c,'fabric',(-.367,1.215,z),(.086,.116,.145),mat(0,-.06),'292a30',.57)
        for sign in [-1,1]:
            c.tube('weave',[(-.29,1.149,z+sign*.095),(-.291,1.265,z+sign*.099),(-.313,1.315,z+sign*.101),(-.408,1.316,z+sign*.101)],.002,'47484a')
        c.round_box('liner',(-.146,.554,z-d*.244),(.063,.081,.049),.012,'26282c',mat(0,-.149))
        c.round_box('trim',(-.14,.596,z-d*.244),(.048,.018,.043),.004,'913429')
        c.round_box('liner',(-.077,.338,z),(.443,.157,.435),.044,'212226',steps=3)
        # rear seats
        squircle(c,'weave',(-1.054,.531,z),(.224,.09,.301),mat(0,.044),'393b3e',.61)
        squircle(c,'fabric',(-1.25,1.051,z),(.076,.106,.129),mat(0,.224),'2d2f34',.51)
    c.round_box('fabric',(-1.047,.443,0),(.554,.213,1.35),.066,KNIT,steps=5)
    c.round_box('fabric',(-1.25,.779,0),(.151,.509,1.38),.071,KNIT,mat(0,.263),steps=5)
    c.round_box('vinyl',(-1.47,1.017,0),(.475,.068,1.33),.025,'26282c')
    c.round_box('brake',(-1.53,1.082,0),(.044,.023,.227),.009,'842c21')
    # select lever, its gaiter and centre tunnel
    c.round_box('vinyl',(.03,.401,0),(.945,.198,.186),.052,'282a2d',steps=4)
    c.round_box('trim',(.26,.503,0),(.296,.035,.149),.014,'626365')
    c.round_box('obsidian',(.249,.521,0),(.221,.031,.104),.013,'1e1f23')
    c.spindle('leather',(.196,.501,0),U,[(0,.061),(.053,.054),(.084,.036),(.141,.015)],'343638')
    c.cylinder('alloy',(.196,.649,0),U,.014,.057,'9a9a9c')
    c.group='shifter'
    squircle(c,'leather',(0,0,0),(.046,.034,.033),mat(),'292b30',.58)
    c.round_box('alloy',(-.02,.017,0),(.06,.027,.059),.012,'868a8b',mat(0,-.2))
    c.group='inside'
    c.tube('leather',[(-.221,.495,.046),(-.091,.535,.044),(.06,.551,.043)],.019,'24252a',caps=True)
    c.cylinder('alloy',(.061,.551,.043),E,.012,.02,'afafaf')
def lining(c):
    c.round_box('fabric',(-.041,.269,0),(2.47,.139,1.372),.036,'15161a')
    for d in [-1,1]:
        # Door cards follow the belt line, dark upper return hides the lower glass seal.
        for a,b in [(-1.339,-.271),(-.265,.98)]:
            rows=[]
            for x in np.linspace(a,b,38):
                y=BELT(x)
                rows.append([(x,h,d*w) for h,w in [(.233,.771),(.245,.695),(.3,.682),(.501,.677),(.598,.691),(.731,.684),(.796,.695),(y-.028,.708),(y-.011,.72),(y,.753),(y+.005,.798)]])
            c.skin('vinyl',rows,'2a2b32',outer=(0,0,-d))
            c.tube('rubber',[(x,BELT(x)+.008,d*.772) for x in np.linspace(a,b,24)],.013,'191a1b',E)
            x=(a+b)/2
            c.round_box('leather',(x,.67,d*.666),((b-a)*.74,.074,.113),.034,'353539',steps=4)
            c.tube('trim',[(x-.097,.69,d*.641),(x+.074,.729,d*.638),(x+.19,.79,d*.663)],.029,'37393d',n=18)
            c.round_box('liner',(x+.103,.816,d*.681),(.211,.069,.028),.013,'141519')
            c.tube('alloy',[(x+.029,.812,d*.661),(x+.103,.826,d*.657),(x+.157,.826,d*.661)],.0075,'8c9190')
            c.cylinder('speaker',(b-.288,.486,d*.676),Z,.089,.016,'1e1e23',48,.003)
            c.round_box('liner',(a+.322,.415,d*.683),(.383,.109,.09),.042,'212127')
            for j in range(3):
                c.round_box('trim',(x+.202+j*.041,.712,d*.635),(.027,.016,.046),.006,'15151a')
        # Continuous headlining, sill trim and inner A/B/C pillars
        inner=[[add(jamb(x,y,d),(0,-.002,-d*.01)) for y in np.linspace(BELT(x),high(x),12)] for x in np.linspace(-1.656,-1.333,12)]
        c.skin('headliner',inner,PALE,outer=(0,0,-d))
        A=[add(canopy(x,.933*d),(-.029,-.034,-.021*d)) for x in np.linspace(.172,1.052,43)]
        c.skin('headliner',[[add(canopy(x,t*d),(-.020,-.024,-.010*d)) for t in np.linspace(.93,1,5)]+[add(jamb(x,high(x)-.048,d),(0,0,-.016*d))] for x in np.linspace(.202,1.023,41)],PALE,outer=(0,-1,0))
        c.tube('headliner',A,(.031,.030),PALE,Z,n=24,radii=[(.034+.014*(i/42)**4,.029+.012*(i/42)**4) for i in range(43)])
        c.tube('liner',[(x,y+.005,z+.032*d) for x,y,z in A],.011,'222328',U,n=9)
        c.tube('headliner',[add(canopy(x,.867*d),(0,-.052,-.020*d)) for x in np.linspace(-1.655,-.851,36)],(.056,.034),PALE,Z,n=20)
        c.tube('headliner',[add(canopy(x,.952*d),(0,-.056,-.018*d)) for x in np.linspace(-1.277,.348,43)],(.038,.034),PALE,Z,n=18)
        c.tube('pillar',[(-.263,.592,.72*d),(-.276,.941,.737*d),(-.276,1.139,.678*d),(-.276,1.396,.599*d)],(.058,.034),'26282c',E,n=18)
        c.tube('headliner',[(-.272,1.058,.678*d),(-.274,1.224,.628*d),(-.264,1.38,.564*d)],(.047,.022),PALE,E,n=16)
        c.tube('fabric',[(-.22,.449,.671*d),(-.267,.963,.704*d),(-.27,1.195,.631*d)],(.025,.006),'18191e',E,n=8)
    roof=[[add(canopy(x,t),(0,-.034,0)) for t in np.linspace(-1,1,22)] for x in np.linspace(-.948,.223,25)]
    c.skin('headliner',roof,'c6c0b5',outer=(0,-1,0))
    for d in [-1,1]:
        c.round_box('headliner',(.104,1.386,d*.306),(.185,.041,.359),.02,'b4afa6',mat(0,-.076),steps=3)
        c.round_box('trim',(.036,1.357,d*.297),(.046,.019,.114),.008,'797879')
    c.round_box('headliner',(.121,1.376,0),(.214,.054,.191),.026,'b7b4ad',steps=4)
    c.round_box('trim',(.149,1.351,0),(.075,.017,.126),.006,'98958d')
    # rear view mirror on a ball-adjustable arm, plus examination recorder
    c.tube('liner',[(.452,1.303,0),(.439,1.26,0),(.373,1.248,0)],.015,'272728',n=16)
    p=(.377,1.256,-.016)
    b=mat(.267,.052,0)
    c.round_box('liner',p,(.045,.081,.252),.02,'25262a',b,steps=4)
    c.decal('mirror_c',add(p,scale(b[0],-.024)),scale(b[2],.229),scale(b[1],.062))
    c.round_box('liner',(.355,1.21,-.022),(.023,.016,.048),.005,'212125',b)
    c.round_box('liner',(.394,1.318,.004),(.057,.042,.048),.007,'1b1b20')
    c.cylinder('obsidian',(.363,1.32,.003),E,.015,.027,'13141b',32)
    c.tube('liner',[(.396,1.319,0),(.356,1.328,-.048),(.287,1.358,-.095),(.256,1.392,-.157),(.169,1.393,-.371)],.0024,'252526')
def interior(c):
    c.group='inside'
    lining(c)
    chairs(c)
    dashboard(c)
    passenger_monitor(c)

