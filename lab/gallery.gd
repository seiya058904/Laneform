extends SceneTree
func _initialize():call_deferred("run")
func run():
	var out=ProjectSettings.globalize_path(OS.get_cmdline_user_args()[0])
	root.content_scale_size=Vector2i(3840,2160)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var sim=load("res://world.tscn").instantiate()
	root.add_child(sim)
	sim.set_process(false)
	sim.set_physics_process(false)
	sim.testing=true
	sim.test_dt=1./30.
	sim.hud.visible=false
	sim.light.quality(1)
	print("READY ",Time.get_ticks_msec())
	for m in [0,1]:
		sim.mode=m
		for t in sim.times:
			sim.jump(t)
			for i in 5:
				sim._process(0.)
				await process_frame
				await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.save_jpg(out.path_join("v2_%d_%03d.jpg"%[m,t]),.96)
			print(m," ",t," ",im.get_size())
	sim.mode=1
	var n=0
	for item in [[103,Vector3(5.82,1.49,3.89),Vector3(.57,.68,0.),29],[152,Vector3(-5.8,1.53,-4.19),Vector3(-.18,.714,0),29],[181,Vector3(2.09,.58,1.926),Vector3(1.33,.357,.71),36],[124,Vector3(0,13,-14),Vector3(9,3,7),47],[235,Vector3(-9,15,-27),Vector3(66,1,3),44],[242,Vector3(-4,1.53,1.88),Vector3(16,1.13,0),55],[325,Vector3(-6,1.8,-1.54),Vector3(19,2,13),41],[362,Vector3(-12,24,-5),Vector3(2,1,0),50],[94,Vector3(-23,37,29),Vector3(44,0,0),52]]:
		sim.jump(item[0])
		sim._process(0.)
		var base=sim.body.transform
		sim.camera.position=base*item[1]
		sim.camera.look_at(base*item[2])
		sim.camera.fov=item[3]
		for i in 4:
			await process_frame
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("extra_%02d.jpg"%n),.97)
		n+=1
	quit()
