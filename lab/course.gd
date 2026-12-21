extends SceneTree
var sim
var car
var out
var guide
var driver
var district
func _initialize():
	call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	out=args[0]
	sim=Node3D.new()
	root.add_child(sim)
	district=load("res://geo/loader.gd").new()
	district.skip_visual=true
	sim.add_child(district)
	district.build()
	guide=load("res://sim/guide.gd").new()
	driver=load("res://sim/coach.gd").new(guide)
	car=load("res://sim/sedan.gd").new()
	sim.add_child(car)
	var start=94. if args.size()<2 else float(args[1])
	var s=guide.at_time(start)
	car.reset(guide.pose(s),0.)
	driver.reset(s)
	await physics_frame
	var f=FileAccess.open(out.path_join("route.csv"),FileAccess.WRITE)
	f.store_line("tick,time,video,distance,x,y,z,d,heading,forward,lateral,vertical,target,steer,wheel,accel,lat_accel,power,brake,gear,rpm,err,contacts,impulse,surface,roll,pitch,loads,supported,vslip")
	var blocked=0
	var elapsed=0.
	var at_stop=0.
	var maximum=0.
	var hits=0
	var over_curbs=0
	var worst_grip=0.
	print("READY ",Engine.physics_ticks_per_second)
	for i in 54000:
		var t=driver.sense(car)
		driver.pilot(car,1./120.)
		var p=car.position
		var d=p.z-guide.mid(p.x)
		maximum=maxf(maximum,driver.error)
		var over=car.wheels.any(func(w):return w.surface=="curb")
		over_curbs+=int(over)
		var collision=car.contact_type!=""
		if collision:hits+=1
		if car.signed_speed<.1 and not driver.terminal:blocked+=1
		else:blocked=0
		worst_grip=maxf(worst_grip,absf(car.wheels[0].slip))
		if i%3==0 or collision or over:
			f.store_csv_line(PackedStringArray([i,elapsed,t,driver.position,p.x,p.y,p.z,d,car.heading(),car.signed_speed,car.lateral_speed,car.linear_velocity.y,driver.target,car.steering,car.steering*16.32,car.ax,car.az,car.throttle,car.braking,car.transmission.ratio_index,car.transmission.rpm,driver.error,car.contact_type,car.impulse,car.wheels[0].surface,car.basis.z.y,car.basis.x.y,car.axle_load[0]+car.axle_load[1],car.support,car.wheels[0].slip]))
		if i%3600==0 or (i%300==0 and (t<119 or t>352)):
			print("t%.2f vid%.2f @%.1f x%.2f z%.2f d%.2f v%.2f/%.2f err%.3f theta %.2f  throttle %.2f gear %d hits%d curb%d"%[elapsed,t,driver.position,p.x,p.z,d,car.signed_speed,driver.target,driver.error,car.steering,car.throttle,car.transmission.ratio_index,hits,over_curbs])
		if driver.terminal and absf(car.signed_speed)<.08:at_stop+=1./120.
		if blocked>530 or at_stop>1.25 or driver.error>5.:
			print("End ",elapsed," s at ",driver.position," of ",guide.length," p ",p," d ",d," maxerr ",maximum," maxslip ",worst_grip," hits ",hits," curb ",over_curbs," terminal ",driver.terminal)
			break
		elapsed+=1./120.
		await physics_frame
	f.close()
	quit()
