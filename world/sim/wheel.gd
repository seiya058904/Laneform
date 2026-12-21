extends RefCounted
## Sprung body with four unilateral contacts. Cylinder sweep picks up the leading
## shoulder on vertical lips, plus a centre probe for flat triangle seams.
const R:=.3015
const FREE_TRAVEL:=.151
const MAX_TRAVEL:=.115
const WHEEL_MOMENT:=1.08
const WEIGHT:=9.80665
var front:bool
var anchor:Vector3
var corner_mass:float
var rate:float
var static_force:float
var cast=PhysicsShapeQueryParameters3D.new()
var probe=PhysicsRayQueryParameters3D.new()
var spin:=0.
var omega:=0.
var center_y:=R
var steering:=0.
var compression:=0.
var force:=0.
var travel_rate:=0.
var lateral:=0.
var longitudinal:=0.
var slip:=0.
var slip_angle:=0.
var surface:="none"
var impact:=0.
var mu:=.88
var resistance:=.0128
var velocity:=Vector3.ZERO
var normal:=Vector3.UP
var contact:=Vector3.ZERO
var forward:=Vector3.RIGHT
var right:=Vector3.BACK
var supported:=false
var brake_pulse:=0.

func _init(axle_front:bool,side:float,axle_mass:float):
	front=axle_front
	anchor=Vector3(1.302 if front else -1.302,0.,side*(.730 if front else .750))
	corner_mass=axle_mass*.5
	static_force=corner_mass*WEIGHT
	rate=29800. if front else 24400.
	var tire=CylinderShape3D.new()
	tire.radius=R
	tire.height=.172
	cast.shape=tire
	cast.collision_mask=4
	cast.margin=.0008
	probe.collision_mask=2
	probe.hit_back_faces=true

func reset(v:float):
	spin=0.
	omega=v/R
	center_y=R
	steering=0.
	compression=0.
	force=0.
	slip=0.
	slip_angle=0.
	travel_rate=0.
	impact=0.
	supported=false

func sense(state:PhysicsDirectBodyState3D,curvature:float,cm:Vector3):
	var t=state.transform
	var up=t.basis.y
	var middle=t*anchor
	var space=state.get_space_state()
	steering=atan(2.604*curvature/(1.-anchor.z*curvature)) if front else 0.
	forward=t.basis.x*cos(steering)+t.basis.z*sin(steering)
	right=forward.cross(up)
	var high=R+.251
	var low=R-FREE_TRAVEL
	probe.from=middle+up*.49
	probe.to=middle-up*(FREE_TRAVEL+.02)
	var best=space.intersect_ray(probe)
	var target=low
	if best:
		var radial=R/maxf(.87,best.normal.dot(up))
		target=(best.position-middle).dot(up)+radial
	# Sweep only against driveable curbs. Vertical guardrails go to the Jolt hull solver.
	cast.transform=Transform3D(Basis(forward,right,-up),middle+up*high)
	cast.motion=up*(low-high)
	var reach=space.cast_motion(cast)
	if reach.size()==2 and reach[0]<1.:
		var prediction=lerpf(high,low,reach[0])
		if prediction>=target-.0006:
			cast.transform.origin+=cast.motion*reach[1]-up*.002
			cast.motion=Vector3.ZERO
			var info=space.get_rest_info(cast)
			if info and info.normal.dot(up)>.15:
				target=prediction
				best={"position":info.point,"normal":info.normal,"collider":instance_from_id(info.collider_id)}
	supported=not best.is_empty() and target>low+.0002
	var prev=center_y
	center_y=clampf(target,low,R+MAX_TRAVEL)
	compression=target-R
	travel_rate=(center_y-prev)/state.step
	if not supported:
		force=0.
		surface="air"
		impact=0.
		return
	normal=best.normal.normalized()
	if normal.dot(up)<0.:normal=-normal
	surface=str(best.collider.get_meta("surface","pave")) if best.collider else "pave"
	# A vertical step unloads the contact patch at steep approach angles.
	contact=best.position
	velocity=state.linear_velocity+state.angular_velocity.cross(contact-cm)
	var vn=clampf(velocity.dot(normal),-3.3,3.3)
	var damping=2610. if vn>0 else 2040.
	if not front:damping*=.88
	var stop=maxf(0.,compression-.077)
	var spring=static_force+rate*compression+maxf(0.,stop)*minf(89500.,stop*1150000.)
	force=clampf(spring-vn*damping,0.,4.5*static_force)
	impact=maxf(0.,-vn-1.)
	match surface:
		"soil":
			mu=.49
			resistance=.056
		"walk","curb":
			mu=.73
			resistance=.021
		"gravel":
			mu=.58
			resistance=.039
		_:
			mu=.887
			resistance=.0129
	right=forward.cross(normal).normalized()
	forward=normal.cross(right).normalized()

func resolve(state:PhysicsDirectBodyState3D,torque:float,braking:float,bar:float):
	var dt=state.step
	longitudinal=0.
	lateral=0.
	var max_brake=braking*(1510. if front else 867.)
	if not supported or force<=0.:
		omega=move_toward(omega+torque*dt/WHEEL_MOMENT,0.,max_brake*dt/WHEEL_MOMENT)
		spin=wrapf(spin-omega*dt,-PI,PI)
		return
	force=clampf(force+bar,0.,static_force*4.55)
	var fx=velocity.dot(forward)
	var fy=velocity.dot(right)
	var tire_mu=mu*clampf(1.-.082*(force/static_force-1.),.80,1.1)
	var grip=tire_mu*force
	var sx=omega*R-fx
	slip=sx/maxf(1.,maxf(absf(fx),absf(omega*R)))
	slip_angle=atan2(fy,maxf(1.,absf(fx)))
	var kx=(84200. if front else 73100.)/maxf(2.2,maxf(absf(fx),absf(omega*R)))
	var ky=(62700. if front else 53100.)/maxf(2.45,absf(fx))
	var body_m=corner_mass*.83
	# Projected implicit wheel/brake equation. A locked tire cannot acquire reverse
	# angular momentum just because the brake torque exceeded static friction.
	var locked=-fx*kx/(1.+kx*dt/body_m)
	var lock_torque=omega*WHEEL_MOMENT/dt+torque-locked*R
	var request=clampf(lock_torque,-max_brake,max_brake)
	brake_pulse=0.
	if absf(fx)>1.85 and absf(request)>grip*R*.94:
		request=signf(request)*minf(absf(request),grip*R*.94)
		brake_pulse=1.
	var net=torque-request
	var trial=omega+net*dt/WHEEL_MOMENT
	var demand=(trial*R-fx)*kx/(1.+kx*dt*(R*R/WHEEL_MOMENT+1./body_m))
	var fy_trial=-ky*fy/(1.+ky*dt/body_m)
	var rr=-force*resistance*tanh(fx*4.)
	if braking>.08:
		var hold=clampf(1.-absf(fx)/.32,0.,1.)*minf(1.,braking*5.)
		demand-=state.total_gravity.dot(forward)*corner_mass*hold
		fy_trial-=state.total_gravity.dot(right)*corner_mass*hold
	var resultant=sqrt(demand*demand+fy_trial*fy_trial)
	var limiter=1.
	if resultant>.78*grip:
		var shoulder=.78*grip
		limiter=(shoulder+.22*grip*(1.-exp((shoulder-resultant)/maxf(1.,.22*grip))))/maxf(1.,resultant)
	longitudinal=demand*limiter
	lateral=fy_trial*limiter
	var roll=trial-longitudinal*R*dt/WHEEL_MOMENT
	if max_brake>0. and absf(lock_torque)<=max_brake and absf(fx)<.48:roll=0.
	omega=clampf(roll,-250.,250.)
	spin=wrapf(spin-omega*dt,-PI,PI)
	var f=normal*force+forward*(longitudinal+rr)+right*lateral
	state.apply_force(f,contact-state.transform.origin)
