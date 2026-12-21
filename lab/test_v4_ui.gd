extends SceneTree
## Interactive UI & Multi-Resolution Visual Verification Harness for Jinxing V4.
## Launches real world.tscn on Vulkan Forward+, walks through every screen, captures
## screenshots across 1600x900, 1920x1080, and native 3840x2160, and tests real input controls.

var out_dir := ""
var sim = null

func _initialize():
	call_deferred("run")

func wait_frames(n: int = 8):
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw

func save_shot(name: String):
	await wait_frames(6)
	var img := root.get_texture().get_image()
	img.save_jpg(out_dir.path_join(name), 0.91)
	print("SHOT ", name, " ", img.get_width(), "x", img.get_height())

func key_ev(code: int, pressed: bool):
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run():
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://..").path_join("artifacts/v4_gallery")
	DirAccess.make_dir_recursive_absolute(out_dir)

	sim = load("res://world.tscn").instantiate()
	root.add_child(sim)
	await wait_frames(18)

	# 1) Main Menu @ 1600x900
	await save_shot("v4_menu_1600.jpg")

	# 2) Practice Hub @ 1600x900
	sim.ui.show_screen(sim.ui.Screen.PRACTICE_HUB)
	await save_shot("v4_hub_1600.jpg")

	# 3) Exam Brief @ 1600x900
	sim.ui.show_screen(sim.ui.Screen.EXAM_BRIEF)
	await save_shot("v4_exam_brief_1600.jpg")

	# 4) Settings Display & Keys @ 1600x900
	sim.ui._prev_screen_before_settings = sim.ui.Screen.MAIN_MENU
	sim.ui._active_tab = "display"
	sim.ui.show_screen(sim.ui.Screen.SETTINGS)
	await save_shot("v4_settings_display_1600.jpg")
	sim.ui._active_tab = "keys"
	sim.ui._render_settings_tab("keys")
	await save_shot("v4_settings_keys_1600.jpg")

	# 5) Practice Mode S03 (School Zone + Crosswalk) showing 3D arrows & action card
	sim._start_segment_by_id("S03_SCHOOL_WALK", false)
	sim.jump(146.0)
	sim.driver.reset(sim.guide.at_time(146.0))
	sim.mode = 1; sim.actual = 1
	sim.sig = 0
	await wait_frames(12)
	await save_shot("v4_practice_s03_1600.jpg")

	# 6) Practice Mode S09 (Pull-over) showing emerald strip + pull-over top-down radar!
	sim._start_segment_by_id("S09_PULLOVER", false)
	sim.jump(395.0)
	sim.driver.reset(sim.guide.at_time(395.0))
	sim.judge.pull_prompted = true
	sim.judge.sig_dir = 1
	sim.sig = 1
	sim.judge.sig_age = 3.6
	sim.mode = 1; sim.actual = 1
	await wait_frames(14)
	await save_shot("v4_practice_s09_1600.jpg")

	# 7) Cockpit driving view @ bridge underpass + verify reverse gear cluster fix
	sim._start_free_drive()
	sim.jump(242.0)
	sim.driver.reset(sim.guide.at_time(242.0))
	sim.mode = 0; sim.actual = 0; sim.last_seated = -1
	await wait_frames(22)
	await save_shot("v4_cockpit_bridge_1600.jpg")

	# 8) U-turn chase view (check softened far lawn + island shrub!)
	sim.jump(363.0)
	sim.driver.reset(sim.guide.at_time(363.0))
	sim.mode = 1; sim.actual = 1; sim.last_seated = -1
	await wait_frames(14)
	await save_shot("v4_uturn_1600.jpg")

	# 9) Standard Exam Mode (verify NO 3D guidance arrows!)
	sim._start_exam(false)
	sim.jump(201.0)
	sim.driver.reset(sim.guide.at_time(201.0))
	sim.mode = 1; sim.actual = 1
	await wait_frames(16)
	await save_shot("v4_exam_hud_1600.jpg")

	# 10) Pause Menu over active exam
	sim._pause_drive()
	sim.ui.show_screen(sim.ui.Screen.PAUSE)
	await save_shot("v4_pause_1600.jpg")

	# 11) Exam Results Screen (simulated realistic report with Jump-to-Segment buttons!)
	sim.judge.events = [
		{"t": 12.4, "id": "R04_START_EXIT", "ok": true, "deduct": 0, "msg": "起步出位：左灯 >3s 且完成左后观察", "expected": "左灯 >3.0s", "actual": "已达标", "segment_id": "S01_START"},
		{"t": 48.2, "id": "R07_CAMPUS_WALK", "ok": false, "deduct": 100, "msg": "校内横道：前 20 m 内未有效踩刹车减速", "expected": "前 20 m 有效减速", "actual": "未有效减速", "segment_id": "S03_SCHOOL_WALK"},
		{"t": 156.0, "id": "R14_STRAIGHT_100M", "ok": false, "deduct": 100, "msg": "直线行驶横向偏移超限：0.42 m > 0.30 m", "expected": "≤ ±0.30 m", "actual": "0.42 m", "segment_id": "S07_STRAIGHT"},
	]
	sim.judge.states["R04_START_EXIT"] = "passed"
	sim.judge.states["R07_CAMPUS_WALK"] = "failed"
	sim.judge.states["R14_STRAIGHT_100M"] = "failed"
	sim.judge.score = 0
	sim.judge.failed = true
	sim.judge.finished = true
	sim.judge.pull_gap = 0.24
	sim.ui.show_result(sim.judge.summary(), false, false, false)
	await save_shot("v4_result_exam_1600.jpg")

	# 12) Test contextual auto-reverse safety!
	sim._start_free_drive()
	sim.jump(201.0)
	sim.car.reset(sim.guide.pose(sim.guide.at_time(201.0)), 12.0, false)
	key_ev(KEY_S, true)
	for i in 60: await physics_frame
	print("CHECK_HI_SPEED_BRAKE_GEAR ", sim.car.transmission.gear, " (expect 1)")
	key_ev(KEY_S, false)
	# Now stop and hold S to enter Reverse
	sim.car.reset(sim.guide.pose(sim.guide.at_time(201.0)), 0.0, false)
	sim.gear = 1; sim._rev_hold_timer = 0.0; sim._rev_wait_release = false
	key_ev(KEY_S, true)
	for i in 105: await physics_frame
	print("CHECK_STOPPED_HOLD_REVERSE_GEAR ", sim.car.transmission.gear, " (expect -1)")
	key_ev(KEY_S, false)

	# 13) Native 4K check (Main Menu + Chase traffic!) + 1600x900 grass tuft check @ t=403
	sim._start_free_drive()
	sim.jump(403.0)
	sim.driver.reset(sim.guide.at_time(403.0))
	sim.mode = 1; sim.actual = 1
	await wait_frames(12)
	await save_shot("v4_tuft_403_1600.jpg")
	root.size = Vector2i(3840, 2160)
	sim._enter_main_menu()
	await wait_frames(12)
	await save_shot("v4_menu_4k.jpg")
	sim._start_free_drive()
	sim.jump(201.0)
	sim.driver.reset(sim.guide.at_time(201.0))
	sim.traffic.set_enabled(true)
	sim.mode = 1; sim.actual = 1
	await wait_frames(14)
	await save_shot("v4_chase_traffic_4k.jpg")

	# 14) 1920x1080 check
	root.size = Vector2i(1920, 1080)
	sim._start_segment_by_id("S05_LANE_BUS", false)
	sim.jump(201.0)
	sim.driver.reset(sim.guide.at_time(201.0))
	sim.mode = 1; sim.actual = 1
	await wait_frames(12)
	await save_shot("v4_practice_1080.jpg")

	quit(0)
