extends SceneTree
# Common A/B playback, no screenshots or disk writes in the timed section.
var sim
var out
var stride=1
var args
var dt=1./30
func _initialize():
 call_deferred("run")
func run():
 args=OS.get_cmdline_user_args()
 out=args[0]
 if args.size()>1:stride=int(args[1])
 dt*=stride
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 root.content_scale_size=Vector2i(3840,2160)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
 RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
 sim=load("res://world.tscn").instantiate()
 root.add_child(sim)
 sim.set_process(false)
 sim.set_physics_process(false)
 if args.size()>2:
  var q=int(args[2])
  sim.light.quality(q)
  sim.mirrors.quality=q
 sim.auto=true
 sim.shots=false
 sim.rate=1.
 sim.testing=true
 sim.test_dt=dt
 sim.jump(94)
 sim._process(0.)
 await process_frame
 await RenderingServer.frame_post_draw
 print("READY ",Time.get_ticks_msec()," ",root.get_texture().get_size()," 3D=",root.scaling_3d_scale)
 var start=Time.get_ticks_usec()
 var stat={}
 for m in [0,1]:
  sim.mode=m
  sim.jump(94)
  var rows=[]
  for i in range(90):
   sim._process(0.)
   await process_frame
   await RenderingServer.frame_post_draw
  var origin=Time.get_ticks_usec()
  var stamp=origin
  for j in range(0,309*30+1,stride):
   sim.clock=94+j/30.
   sim._process(0.)
   await process_frame
   await RenderingServer.frame_post_draw
   var t=Time.get_ticks_usec()
   rows.append([j, t-stamp, RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
   stamp=t
  print("END ",m," ",rows.size()," frames ", (stamp-origin)/1e6,"s ",sim.car.position)
  stat[str(m)]=rows
  var image=root.get_texture().get_image()
  image.save_jpg(out.path_join("end%d.jpg"%m),.92)
 var f=FileAccess.open(out.path_join("frames.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify(stat))
 f.close()
 quit()
