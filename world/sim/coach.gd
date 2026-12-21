extends RefCounted
## The driving aid issues pedals and a steering request. It never sets the body pose.
var course
var position:=0.
var error:=0.
var terminal:=false
var target:=0.
var integral:=0.
var wait:=0.
var blocked:=false
var enabled:=true
var max_speed:=99.
var signal_check:Callable

func _init(guide):
	course=guide

func reset(at:float):
	position=at
	error=0.
	terminal=false
	integral=0.
	wait=0.
	blocked=false
	target=0.

func sense(car):
	position=course.align(car,position)
	var a=car.position-car.basis.x*1.302
	error=Vector2(a.x,a.z).distance_to(course.rear(position))
	return course.sample(position,course.TIME)

func pilot(car,dt:float):
	var v=maxf(car.signed_speed,0.)
	var a=car.position-car.basis.x*1.302
	var p=Vector2(a.x,a.z)
	var lookahead=clampf(1.88+v*.51,2.68,9.9)
	var goal=course.rear(position+lookahead)
	if course.length-position<lookahead:
		var angle=course.sample(course.length,course.YAW)
		goal+=Vector2(cos(angle),sin(angle))*(lookahead-course.length+position)
	var offset=goal-p
	var turn=wrapf(offset.angle()-car.heading(),-PI,PI)
	var delta=atan(5.208*sin(turn)/maxf(1.1,offset.length()))
	var curvature=course.sample(position+v*.27,course.CURVE)
	delta+=curvature*v*v*.005
	var ahead=maxf(.16,v*.42)
	var desired=minf(course.sample(position+ahead,course.SPEED),max_speed)
	var remaining=course.length-position
	if signal_check.is_valid():desired=minf(desired,signal_check.call(position,v))
	if remaining<6.5:desired=minf(desired,sqrt(maxf(0.,1.9*(remaining-.25))))
	if remaining<.41 or (remaining<1. and v<.08):
		terminal=true
	if error>2.2:
		desired=minf(desired,2.25)
	if error>5.:
		blocked=true
	target=desired
	var dv=desired-car.signed_speed
	var grad=car.basis.x.y*9.81
	var slope=clampf((course.sample(position+ahead+1.,course.SPEED)-course.sample(position+ahead-.5,course.SPEED)),-1.,1.)
	var anticipation=clampf(slope*desired/1.5,-1.45,1.24)
	integral=clampf(integral+dt*clampf(dv,-.56,.56),-.68,.68)
	var accel=clampf(dv*1.52+integral*.5+grad+.175+anticipation*.58,-3.9,1.48)
	var available=car.transmission.torque(car.transmission.rpm)*car.transmission.STEPS[car.transmission.ratio_index]*car.transmission.FINAL*.896/(1315.*.3015)
	var idle=lerpf(.50,0.,smoothstep(.2,2.22,v))
	var drag=lerpf(0.,.32,smoothstep(2.,4.,v))
	var power=clampf((accel-idle+drag)/maxf(.8,available+drag-idle),0.,.75)
	var brake=clampf((idle-drag-accel)/10.74,0.,.85)
	if desired<.08:brake=maxf(brake,.42)
	if terminal or blocked:
		car.command(0.,.72 if blocked else (.32 if v<.095 else .157),0.)
		return
	car.command(power,brake,delta)
