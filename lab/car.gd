extends SceneTree
var sim=Node3D.new()
func _initialize():
	call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var out=args[0]
	root.add_child(sim)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var district=load("res://geo/loader.gd").new()
	sim.add_child(district)
	district.skip_collision=true
	district.build()
	var light=load("res://geo/lighting.gd").new()
	sim.add_child(light)
	light.quality(2)
	var body=load("res://car/body.gd").new()
	sim.add_child(body)
	body.construct()
	body.position=Vector3(144.,-.007,247.)
	body.indications(1,true,false,false)
	body.instruments(43.,2350.,0.,3)
	var mirrors=load("res://car/mirrors.gd").new()
	sim.add_child(mirrors)
	mirrors.attach(body,light.environment)
	var camera=Camera3D.new()
	camera.near=.031
	camera.far=1900.
	sim.add_child(camera)
	var views=[
	[Vector3(-5.91,1.85,-3.29),Vector3(-.5,.805,0),31.],
	[Vector3(5.84,1.54,3.95),Vector3(.26,.8,0),29.],
	[Vector3(-5.6,1.19,0),Vector3(-2.35,.826,0),23.],
	[Vector3(5.5,1.02,0),Vector3(1.94,.826,0),24.],
	[Vector3(-.12,1.02,13.),Vector3(-.12,.75,0),13.2],
	[Vector3(-6.67,2.59,0.),Vector3(.19,.8,0),53.],
	[Vector3(-.169,1.215,-.352),Vector3(5.,.577,-.352),61.],
	[Vector3(-.432,1.194,-.016),Vector3(.745,.952,-.02),60.],
	[Vector3(1.794,.58,1.72),Vector3(1.3,.368,.75),51.],
	[Vector3(-.86,4.31,-1.43),Vector3(-.16,.72,.0),48.]]
	for i in views.size():
		body.visibility(i==6 or i==7)
		camera.position=body.position+views[i][0]
		camera.look_at(body.position+views[i][1])
		camera.fov=views[i][2]
		for j in (18 if i==0 else 4):
			mirrors.refresh(i==6 or i==7)
			await process_frame
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("car_%02d.jpg"%i),.96)
	quit()
