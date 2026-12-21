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
	pad(Vector3(16,1,50),Vector3(.15,2,23),"stone",1)
	pad(Vector3(10,.0725,-45),Vector3(5,.145,17),"curb",4)
	for s in [-1,1]:
		var ramp=pad(Vector3(0,9.5,s*106),Vector3(180,1,21),"pave",2)
		ramp.rotation.z=.04*s
	await physics_frame
	for r in [["brake",0,13.889,5,0,1,0,0],["launch",0,0,12,1,0,0,0],["turn",0,3,11,.08,0,.546,0],["curb",-45,5,4,0,0,0,0],["up",106,5,2,0,0,0,0],["down",-106,5,2,0,0,0,0],["slow",50,1.8,11,.11,0,0,0],["fast",50,22,3,0,0,0,0],["glance",50,13,3,0,0,0,.36]]:
		var s=sign(r[1]) if abs(r[1])>90 else 0
		car.reset(Transform3D(Basis(Vector3.BACK,.04*s)*Basis(Vector3.UP,-r[7]),Vector3(0,10 if s else 0,r[1])),r[2])
		car.command(r[4],r[5],r[6])
		var xmax=0.
		var hit=0
		var curb=0
		var vmax=0.
		var t50=-1.
		var radius=0.
		var ymax=0.
		for i in r[3]*120:
			await physics_frame
			xmax=max(xmax,car.position.x)
			ymax=max(ymax,car.position.y)
			vmax=max(vmax,car.signed_speed)
			if car.signed_speed>=13.8889 and t50<0:t50=i/120.
			if car.contact_type!="":hit+=1
			if car.wheels.any(func(w):return w.surface=="curb"):curb+=1
			if i==840:radius=abs(car.signed_speed/max(.00001,abs(car.angular_velocity.y)))
		print(r[0]," xmax ",snapped(xmax,.001)," end ",car.position," speed ",snapped(car.signed_speed,.001)," t50 ",t50," hit ",hit," curb ",curb," radius ",radius," ymax ",ymax)
	quit()
