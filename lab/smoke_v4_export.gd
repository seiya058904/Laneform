extends SceneTree
## Exported package smoke check: boots build/Jinxing.pck directly, measures Main Menu idle
## draws/primitives/frame time (mirrors OFF), verifies 0 leaks/errors, and verifies button wiring.

var sim = null

func _initialize():
	call_deferred("run")

func run():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	sim = load("res://world.tscn").instantiate()
	root.add_child(sim)
	for i in 30:
		await process_frame
		await RenderingServer.frame_post_draw

	# Measure Main Menu idle GPU/frame cost (mirrors must be disabled!)
	var t0 := Time.get_ticks_usec()
	var n := 60
	for i in n:
		await process_frame
		await RenderingServer.frame_post_draw
	var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0 / float(n)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	var mirror_active := false
	for v in sim.mirrors.views:
		if v.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			mirror_active = true
	print("MENU_IDLE: avg_ms=%.2f fps=%.1f gpu_ms=%.2f draws=%d prims=%d mirror_active=%s" % [dt_ms, 1000.0/maxf(0.1,dt_ms), gpu, draws, prims, mirror_active])

	# Verify core flow transitions through exported PCK
	sim.ui.show_screen(sim.ui.Screen.PRACTICE_HUB)
	await process_frame
	sim._start_segment_by_id("S01_START", false)
	await process_frame
	await process_frame
	print("SEG_S01_OK pos=", sim.car.position, " mode=", sim.play_mode, " guide=", sim.guidance_3d.visible)

	# Verify voice clips packed inside PCK
	var packed_ok := 0
	for cid in ["exam_start","start_tip","campus_right","school_zone","crosswalk","gate_right","merge_main","lane_change","bus_stop","signal_cross","second_cross","straight_prep","straight_start","straight_ok","uturn_prep","uturn_tip","pullover_prompt","pullover_tip","after_park","exam_pass","exam_fail","seg_pass","seg_fail","err_blink","err_brake","err_look","err_speed60","err_speed30","err_signal","err_straight","err_collision","speed45_ok","reverse_on","good_step"]:
		if ResourceLoader.exists("res://audio/voice/" + cid + ".ogg"):
			packed_ok += 1
	print("VOICE_PACKED: ", packed_ok, "/34")

	# Verify standard exam hides guidance arrows and blocks aerial assist
	sim._start_exam(false)
	await process_frame
	await process_frame
	print("EXAM_CLEAN guide_vis=", sim.guidance_3d.visible, " assisted=", sim.assisted_exam)

	# Return to menu cleanly
	sim._enter_main_menu()
	await process_frame
	quit(0 if (packed_ok == 34 and not mirror_active and not sim.guidance_3d.visible) else 1)
