extends RefCounted
## Naturally aspirated 1.5 l, 82 kW at 6100 rpm, 145 Nm at 4000 rpm.
## Converter stall, losses, gear steps and final drive are estimated, not a scanned TCU.
const STEPS=[3.39,4.148,2.37,1.556,1.155,.859,.686]
const FINAL=3.684
const IDLE=790.
const LIMIT=6450.
const CURVE=[[0.,66.],[810.,93.],[1500.,111.],[2200.,125.],[2800.,136.],[4000.,145.],[4900.,141.5],[5600.,136.],[6100.,128.38],[6470.,103.]]
var rpm:=IDLE
var load:=0.
var braking:=1.
var ratio_index:=1
var gear:=1
var change_time:=0.
var gear_lock:=0.
var drive:=0.
var converter:=0.

func reset(speed:float,reverse:bool):
	gear=-1 if reverse else 1
	ratio_index=0 if reverse else 1
	if not reverse:
		while ratio_index<6 and speed*31.67*STEPS[ratio_index]*FINAL>2750.:
			ratio_index+=1
	rpm=maxf(IDLE,absf(speed)*31.67*STEPS[ratio_index]*FINAL)
	load=0.
	braking=0.
	change_time=0.
	gear_lock=0.
	converter=0.
	drive=0.

func torque(r:float)->float:
	for i in range(1,CURVE.size()):
		var a=CURVE[i-1]
		var b=CURVE[i]
		if r<=b[0]:
			return lerpf(a[1],b[1],inverse_lerp(a[0],b[0],r))
	return 0.

func step(dt:float,omega:float,speed:float,pedal:float,brake:float)->float:
	var v=speed*gear
	var demand=pedal*maxf(0.,1.-brake*2.)
	load=lerpf(load,demand,1.-exp(-dt*(8.1 if demand>load else 14.5)))
	braking=move_toward(braking,brake,dt*(7.5 if brake>braking else 10.))
	change_time=maxf(0.,change_time-dt)
	gear_lock=maxf(0.,gear_lock-dt)
	var shaft=maxf(0.,omega*gear)*9.5493
	if gear==1 and change_time<=0. and gear_lock<=0.:
		var path=shaft*STEPS[ratio_index]*FINAL
		var next=ratio_index
		if path>1950.+4130.*pow(load,1.56) and v>3. and ratio_index<6:
			next+=1
		elif ratio_index>1:
			var low_rpm=shaft*STEPS[ratio_index-1]*FINAL
			if (path<1130. or (load>.69 and path<960.+load*1700.)) and low_rpm<maxf(2350.,1880.+load*3570.):
				next-=1
		if next!=ratio_index:
			ratio_index=next
			change_time=.32
			gear_lock=1.33
	var ratio:float=STEPS[ratio_index]*FINAL
	var driveline=clampf((v-.35)/6.3,0.,1.)
	var coupled=shaft*ratio
	var target=lerpf(maxf(coupled,IDLE+1100.*load),maxf(IDLE,coupled),driveline)
	target+=load*maxf(0.,200.-3.*v)
	rpm=lerpf(rpm,minf(LIMIT,target),1.-exp(-dt*(9.2 if rpm<target else 7.4)))
	var slip=clampf(1.-coupled/maxf(IDLE,rpm),0.,1.)
	converter=1.+slip*.23
	var resistance=lerpf(8.,24.,rpm/LIMIT)*smoothstep(870.,1600.,coupled)
	var creep=15.6*(1.-smoothstep(.2,2.28,v))*(1.-brake)
	var shift=1.-.72*sin(PI*change_time/.32)
	var torque_available=load*torque(rpm)*converter
	torque_available*=1.-smoothstep(LIMIT-225.,LIMIT,maxf(coupled,rpm))
	if gear<0:
		torque_available*=.64*(1.-smoothstep(4.1,6.0,v))
		resistance+=smoothstep(5.,7.,v)*50.
	drive=(torque_available*shift+(1.-load)*(creep-resistance))*ratio*gear*.896
	return drive
