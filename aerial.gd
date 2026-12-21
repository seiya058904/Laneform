extends SceneTree
func _initialize():
 call_deferred("run")
func run():
 var s=load("res://world.tscn").instantiate()
 root.add_child(s)
 s.mode=2
 s.auto=true
 s.rate=0
 s.info.hide()
 s.hud.hide()
 for t in [130,175,235,276,292,363,398]:
  s.jump(t)
  s.tilt=.745
  s.dist=155
  if t==235:s.dist=226
  for i in range(14):await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://../report/air%d.jpg"%t),.95)
 quit()

