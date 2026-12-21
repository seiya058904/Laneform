extends SceneTree
var scene=Node3D.new()
var args
func _initialize():
	call_deferred("run")
func run():
	args=OS.get_cmdline_user_args()
	var out=args[0]
	root.add_child(scene)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var district=load("res://geo/loader.gd").new()
	scene.add_child(district)
	district.build()
	var light=load("res://geo/lighting.gd").new()
	scene.add_child(light)
	var camera=Camera3D.new()
	camera.fov=54
	camera.near=.06
	camera.far=2200.
	scene.add_child(camera)
	var points=[
	[Vector3(96,2.1,206),Vector3(96,0,175)],
	[Vector3(134,1.32,42),Vector3(195,0,42.9)],
	[Vector3(565,1.,24.8),Vector3(720,-5,11)],
	[Vector3(1098,7.,-21),Vector3(1148.,0,-28.8)],
	[Vector3(2168,8,-120.),Vector3(2198.,0,-125.)],
	[Vector3(140,34,290),Vector3(113,0,230)],
	[Vector3(1600,1.24,-70.1),Vector3(1650,.1,-74.6)]]
	if args.size()>1 and FileAccess.file_exists(args[1]):
		points.clear()
		for point in JSON.parse_string(FileAccess.get_file_as_string(args[1])):
			points.append([Vector3(point[0],point[1],point[2]),Vector3(point[3],point[4],point[5])])
	for i in points.size():
		var p=points[i]
		camera.position=p[0]
		camera.look_at(p[1])
		for j in (20 if i==0 else 5):
			await process_frame
			await RenderingServer.frame_post_draw
		print(i," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		var image=root.get_texture().get_image()
		image.save_jpg(out.path_join("world_%02d.jpg"%i),.95)
	quit()
