extends RigidBody3D
## Body space +X nose, +Y up, +Z driver's right. Anchor is axle midpoint at road level.
const Wheel=preload("res://sim/wheel.gd")
const Transmission=preload("res://sim/powertrain.gd")
const MASS:=1315.
const CENTER:=Vector3(.225,.543,0.)
const WHEELBASE:=2.604
const MAX_STEER:=.5464
const RATIO:=16.32
const DRAG:=.5*1.205*.304*2.09
var wheels:Array=[]
var transmission=Transmission.new()
var steer_return_mult := 1.0
var throttle:=0.
var braking:=1.
var steer_target:=0.
var steering:=0.
var manual:=false
var signed_speed:=0.
var lateral_speed:=0.
var ax:=0.
var ay:=0.
var az:=0.
var support:=0
var axle_load:=[0.,0.]
var bottomed:=false
var contact_type:=""
var impulse:=0.
var pulse:=0.
var slip_sound:=0.
var bump:=0.
var km:=0.
var last_velocity:=Vector3.ZERO
var ticks:=0

func _ready():
	mass=MASS
	center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass=CENTER
	# Pitch/yaw/roll are estimated from a distributed 1.3 t compact sedan.
	inertia=Vector3(525.,2155.,1960.)
	can_sleep=false
	collision_layer=8
	collision_mask=1|2|4|16
	continuous_cd=true
	max_contacts_reported=10
	var pm=PhysicsMaterial.new()
	pm.friction=.47
	pm.bounce=.006
	physics_material_override=pm
	body_shape()
	var mf=MASS*(.5+CENTER.x/WHEELBASE)
	for front in [true,false]:
		for side in [-1.,1.]:
			wheels.append(Wheel.new(front,side,mf if front else MASS-mf))

func body_shape():
	# lower sill, short front valance, corners, sloped glasshouse. Mirrors fold on contact.
	var hull=ConvexPolygonShape3D.new()
	var pts=PackedVector3Array()
	for section in [[-2.351,.439,.324,.93],[-2.209,.725,.252,.943],[-1.881,.82,.193,.978],[-1.34,.847,.148,.889],
		[1.38,.847,.148,.864],[1.82,.798,.193,.798],[2.017,.693,.197,.751],[2.15,.41,.214,.725]]:
		for side in [-1.,1.]:
			for h in [section[2],section[3]]:pts.append(Vector3(section[0],h,side*section[1]))
	hull.points=pts
	var base=CollisionShape3D.new()
	base.shape=hull
	add_child(base)
	pts=PackedVector3Array()
	for section in [[-1.849,.87,.755],[-.963,1.403,.613],[-.634,1.464,.578],[.312,1.451,.568],[.478,1.378,.614],[1.19,.865,.758]]:
		for side in [-1.,1.]:pts.append(Vector3(section[0],section[1],side*section[2]))
	var top=CollisionShape3D.new()
	var cap=ConvexPolygonShape3D.new()
	cap.points=pts
	top.shape=cap
	add_child(top)

func reset(at:Transform3D,v:float=0.,reverse:bool=false):
	global_transform=at
	linear_velocity=at.basis.x*v
	angular_velocity=Vector3.ZERO
	if is_inside_tree():
		var rid:=get_rid()
		PhysicsServer3D.body_set_state(rid,PhysicsServer3D.BODY_STATE_TRANSFORM,at)
		PhysicsServer3D.body_set_state(rid,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,at.basis.x*v)
		PhysicsServer3D.body_set_state(rid,PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY,Vector3.ZERO)
		PhysicsServer3D.body_set_state(rid,PhysicsServer3D.BODY_STATE_SLEEPING,false)
	signed_speed=v
	lateral_speed=0.
	steer_target=0.
	steering=0.
	throttle=0.
	braking=0. if absf(v)>.1 else 1.
	ticks=0
	pulse=0.
	impulse=0.
	bump=0.
	last_velocity=linear_velocity
	km=0.
	ax=0.
	ay=0.
	az=0.
	transmission.reset(v,reverse)
	transmission.braking=braking
	for w in wheels:
		w.reset(v)
	reset_physics_interpolation()

func command(power:float,brake:float,angle:float):
	throttle=clampf(power,0.,1.)
	braking=clampf(brake,0.,1.)
	steer_target=clampf(angle,-MAX_STEER,MAX_STEER)

func _integrate_forces(state:PhysicsDirectBodyState3D):
	var t=state.transform
	var dt=state.step
	var cm=t*CENTER
	var v=state.linear_velocity
	signed_speed=v.dot(t.basis.x)
	lateral_speed=v.dot(t.basis.z)
	var acc=(v-last_velocity)/dt
	ax=lerpf(ax,acc.dot(t.basis.x),.15)
	ay=lerpf(ay,acc.dot(t.basis.y),.16)
	az=lerpf(az,acc.dot(t.basis.z),.15)
	last_velocity=v
	km+=v.length()*dt*.001
	var ratio=absf(signed_speed)
	var input_rate=lerpf(.62,.255,smoothstep(2.5,18.,ratio)) if manual else .806
	if absf(steer_target)<absf(steering) or steer_target*steering<0.:
		# Speed-sensitive pneumatic caster self-centering torque + user return preference
		var caster_ret = lerpf(.72, 1.38, smoothstep(1.2, 14.0, ratio)) * clampf(steer_return_mult, 0.55, 1.75)
		input_rate = maxf(input_rate, caster_ret if manual else (.83 - .016 * minf(21., ratio)))
	steering=move_toward(steering,steer_target,input_rate*dt)
	var curvature=tan(steering)/WHEELBASE
	support=0
	bottomed=false
	for w in wheels:
		w.sense(state,curvature,cm)
		support+=int(w.supported)
		if w.compression>.105:bottomed=true
	var angular=(wheels[0].omega+wheels[1].omega)*.5
	var drive=transmission.step(dt,angular,signed_speed,throttle,braking)
	var max_bump=0.
	slip_sound=0.
	for axle in 2:
		var l=wheels[axle*2]
		var r=wheels[axle*2+1]
		var bar=0.
		if l.supported and r.supported:
			bar=clampf(l.compression-r.compression,-.09,.09)*(9590. if axle==0 else 5380.)
		var torque=drive*.5 if axle==0 else 0.
		if axle==0 and torque*transmission.gear>0.:
			# An open differential and traction control limit both front wheels.
			var useable=minf(l.mu*l.force,r.mu*r.force)*Wheel.R*.922
			var traction=clampf(1.-maxf(absf(l.slip),absf(r.slip))*.57,.38,1.)
			torque=signf(torque)*minf(absf(torque),useable*traction)
		l.resolve(state,torque,transmission.braking,bar)
		r.resolve(state,torque,transmission.braking,-bar)
		axle_load[axle]=l.force+r.force
		max_bump=maxf(max_bump,maxf(l.impact,r.impact))
		slip_sound=maxf(slip_sound,maxf(absf(l.slip),absf(r.slip))+.6*maxf(absf(l.slip_angle),absf(r.slip_angle)))
	bump=maxf(bump*exp(-dt*12.),max_bump)
	state.apply_central_force(-v*v.length()*DRAG)
	impulse=0.
	contact_type=""
	for i in state.get_contact_count():
		var other=state.get_contact_collider_object(i)
		var mag=state.get_contact_impulse(i).length()
		if mag>=impulse:
			impulse=mag
			contact_type=str(other.get_meta("surface","solid")) if other else "static"
	pulse=maxf(pulse*exp(-dt*7.5),impulse)
	ticks+=1

func heading()->float:
	return atan2(global_basis.x.z,global_basis.x.x)

