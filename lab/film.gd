extends SceneTree
var sim
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var out=args[0]
	var m=int(args[1])
	var tcp=StreamPeerTCP.new()
	tcp.connect_to_host("127.0.0.1",int(args[2]))
	for i in 100:
		tcp.poll()
		if tcp.get_status()==StreamPeerTCP.STATUS_CONNECTED:break
		await process_frame
	if tcp.get_status()!=StreamPeerTCP.STATUS_CONNECTED:
		quit(1)
		return
	root.content_scale_size=Vector2i(1280,720)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	sim=load("res://world.tscn").instantiate()
	root.add_child(sim)
	sim.mode=m
	sim.hud.visible=false
	sim.synth.stop()
	sim.sound=null
	var f=FileAccess.open(out.path_join("camera%d.csv"%m),FileAccess.WRITE)
	f.store_line("elapsed,clock,at,x,y,z,error,cx,cy,cz,arm,hit,speed")
	print("READY ",Time.get_ticks_msec())
	for i in 2150:
		await process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		if i in [5,103,441,770,1130,1545,1770,1988]:im.save_jpg(out.path_join("live%d_%04d.jpg"%[m,i]),.93)
		if tcp.put_data(im.save_jpg_to_buffer(.90))!=OK:break
		var p=sim.car.position
		var c=sim.camera.position
		f.store_csv_line(PackedStringArray([sim.elapsed,sim.clock,sim.driver.position,p.x,p.y,p.z,sim.driver.error,c.x,c.y,c.z,sim.extension,sim.car.contact_type,sim.speed]))
		if i%150==0:
			print(i," ",sim.elapsed," ",sim.clock," ",p," ms ",Time.get_ticks_msec())
			f.flush()
		if sim.driver.terminal and sim.speed<.068:
			print("FINISH ",i," ",sim.elapsed," ",p)
			break
	f.close()
	tcp.disconnect_from_host()
	quit()
