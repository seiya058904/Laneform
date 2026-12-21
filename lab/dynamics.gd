extends SceneTree
var sim
var car
var out
var log_file
var elapsed=0.
var events=[]
var opt
var slab
func _initialize():
	call_deferred("run")

func pad(p:Vector3,size:Vector3,kind:String,layer:int)->StaticBody3D:
	var b=StaticBody3D.new()
	b.set_meta("surface",kind)
	b.position=p
	b.collision_layer=layer
	b.collision_mask=0
	var shape=BoxShape3D.new()
	shape.size=size
	var c=CollisionShape3D.new()
	c.shape=shape
	b.add_child(c)
	sim.add_child(b)
	return b
func run():
	var args=OS.get_cmdline_user_args()
	out=args[0]
	opt=args[1] if args.size()>1 else "all"
	sim=Node3D.new()
	root.add_child(sim)
	slab=pad(Vector3(0,-.5,0),Vector3(3200.,1.,350.),"pave",2)
	car=load("res://sim/sedan.gd").new()
	sim.add_child(car)
	await physics_frame
	print("HZ ",Engine.physics_ticks_per_second," opt ",opt)
	log_file=FileAccess.open(out.path_join("trace.csv"),FileAccess.WRITE)
	log_file.store_line("s,x,y,z,yaw,v,lateral,ax,ay,az,roll,pitch,rpm,gear,drive,steer,f_load,r_load,w0_y,w1_y,w2_y,w3_y,w0_mps,w0_slip,support,hit,impulse,kind")
	await scenario(Vector3.ZERO,0.,0.,1.,1.,0.,0.)
	await scenario(car.position,0.,.0,16.,0.,1.,0.)
	await scenario(car.position,0.,13.88889,4.,1.,0.,0.)
	log_file.close()
	quit()
func report():
	var p=car.position
	var b=car.basis
	var a=car.wheels
	var t=car.transmission
	var row=[elapsed,p.x,p.y,p.z,car.heading(),car.signed_speed,car.lateral_speed,car.ax,car.ay,car.az,b.z.y,b.x.y,t.rpm,t.ratio_index,t.drive,car.steering,car.axle_load[0],car.axle_load[1],a[0].center_y,a[1].center_y,a[2].center_y,a[3].center_y,a[0].omega*.3015,a[0].slip,car.support,car.contact_type,car.impulse,a[0].surface]
	log_file.store_csv_line(PackedStringArray(row))
	if car.ticks%120==0 or car.ticks==1 or car.ticks==8:
		print("%.2f x%.2f y%.4f vx%.2f a%.2f %.0f rpm G%d F%.2f R%.2f wheels%d/%.3f spin%.2f"%[elapsed,p.x,p.y,car.signed_speed,car.ax,t.rpm,t.ratio_index,car.axle_load[0],car.axle_load[1],car.support,a[0].center_y,a[0].omega*.3015])
func scenario(p,yaw,v,time,braking,throttle,steering):
	car.reset(Transform3D(Basis(Vector3.UP,-yaw),p),v)
	car.command(throttle,braking,steering)
	for i in int(round(time*120.)):
		await physics_frame
		elapsed+=1./120.
		report()
