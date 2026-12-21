extends SceneTree
## Deterministic multi-spot visual capture harness for V4 vs V5 A/B comparison.
## Captures identical world locations, camera angles, lighting quality, and resolution.

var out_dir := ""
var quality_lvl := 1
var sim = null

func _initialize():
	call_deferred("run")

func wait_frames(n: int = 10):
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw

func save_shot(fname: String):
	await wait_frames(8)
	var img := root.get_texture().get_image()
	img.save_jpg(out_dir.path_join(fname), 0.92)
	print("SPOT ", fname, " ", img.get_width(), "x", img.get_height())

func snap_at(fname: String, t: float, cam_mode: int, mode_kind: String = "free"):
	if mode_kind == "practice":
		sim._start_full_practice()
	else:
		sim._start_free_drive()
	sim.jump(t)
	sim.driver.reset(sim.guide.at_time(t))
	sim.mode = cam_mode
	sim.actual = cam_mode
	sim.transition = 0.0
	sim.last_seated = -1
	sim.orbit = 0.0
	sim.rise = 0.0
	sim.head = 0.0
	sim.follow_yaw = sim.car.heading()
	sim.car.freeze = true
	if sim.light != null:
		sim.light.quality(quality_lvl)
	if sim.mirrors != null:
		sim.mirrors.quality = quality_lvl
		if cam_mode == 0:
			sim.mirrors.force_all = true
	await wait_frames(18 if cam_mode == 0 else 10)
	await save_shot(fname)

func run():
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://..").path_join("artifacts/spots")
	if args.size() > 1:
		quality_lvl = int(args[1])
	DirAccess.make_dir_recursive_absolute(out_dir)

	root.content_scale_size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT

	sim = load("res://world.tscn").instantiate()
	root.add_child(sim)
	await wait_frames(16)
	sim.light.quality(quality_lvl)
	sim.mirrors.quality = quality_lvl
	sim.traffic.set_enabled(true)

	# 01 Main Menu
	sim._enter_main_menu()
	sim.menu_orbit_t = 0.0
	await wait_frames(10)
	await save_shot("01_menu.jpg")

	# 02-11 Driving route landmarks (same positions/angles for V4 and V5)
	await snap_at("02_campus_start.jpg", 94.0, 1, "practice")
	await snap_at("03_campus_cockpit.jpg", 132.0, 0, "free")
	await snap_at("04_gate_merge.jpg", 164.0, 1, "free")
	await snap_at("05_main_road_chase.jpg", 205.0, 1, "practice")
	await snap_at("06_bridge_approach.jpg", 232.0, 1, "free")
	await snap_at("07_bridge_cockpit.jpg", 242.5, 0, "free")
	await snap_at("08_signal_cross.jpg", 271.0, 1, "free")
	await snap_at("09_straight_100m.jpg", 326.0, 1, "practice")
	await snap_at("10_uturn_horizon.jpg", 361.0, 1, "free")
	await snap_at("11_pullover.jpg", 395.0, 1, "practice")

	# 12 Elevated skyline & horizon check
	sim._start_free_drive()
	sim.jump(94.0)
	sim.car.freeze = true
	sim.set_process(false)
	sim.ui.visible = false
	sim.guidance_3d.set_enabled(false)
	sim.camera.fov = 48.0
	sim.camera.position = Vector3(62.0, 38.0, 315.0)
	sim.camera.look_at(Vector3(320.0, 4.0, 20.0), Vector3.UP)
	await save_shot("12_skyline_overview.jpg")

	# 13 Close-up 3/4 exterior hero shot of player sedan
	sim.jump(94.0)
	sim.body.transform = sim.car.transform
	sim.body.visibility(false)
	sim.camera.fov = 38.0
	var cp: Vector3 = sim.car.position
	sim.camera.position = cp + Vector3(3.6, 1.45, -3.2)
	sim.camera.look_at(cp + Vector3(0.0, 0.72, 0.0), Vector3.UP)
	await save_shot("13_car_closeup.jpg")

	quit(0)
