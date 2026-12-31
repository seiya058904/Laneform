extends Node3D
## Jinxing V4 — Flagship UX, Simplified Driving, Audio/Voice, Visual Guidance & Full Exam Loop.
## Preserves V3's Jolt vehicle physics, real 2.6 km geography, 4K performance hygiene,
## and single-source-of-truth Kemu-3 judge.gd rule engine.

const Judge = preload("res://exam/judge.gd")
const SettingsScript = preload("res://core/settings.gd")
const AudioRigScript = preload("res://core/audio_rig.gd")
const Guidance3DScript = preload("res://core/guidance_3d.gd")
const TrafficScript = preload("res://core/traffic.gd")
const AppUIScript = preload("res://ui/app_ui.gd")
const MobileControlsScript = preload("res://ui/mobile_controls.gd")

enum PlayMode { MENU, DEMO, FREE, PRACTICE, SEGMENT, EXAM }

var district = preload("res://geo/loader.gd").new()
var light = preload("res://geo/lighting.gd").new()
var guide = preload("res://sim/guide.gd").new()
var driver = preload("res://sim/coach.gd").new(guide)
var car = preload("res://sim/sedan.gd").new()
var body = preload("res://car/body.gd").new()
var mirrors = preload("res://car/mirrors.gd").new()
var judge = Judge.new()
var settings = SettingsScript.new()
var audio_rig = AudioRigScript.new()
var guidance_3d = Guidance3DScript.new()
var traffic = TrafficScript.new()
var ui = AppUIScript.new()
var mobile_ui = MobileControlsScript.new()
var camera = Camera3D.new()

var segments: Array = []
var active_seg_idx := 0
var play_mode: int = PlayMode.MENU
var auto := false
var practice := false
var testing := false
var shots := false
var test_dt := 0.0
var clock := 94.0
var mode := 1 # 0 cockpit, 1 chase, 2 aerial
var prev_mode := 1
var rate := 1.0
var checkpoint := 94.0
var paused := false
var menu_orbit_t := 0.0
var assisted_exam := false

var elapsed := 0.0
var speed := 0.0
var yaw := 0.0
var sig := 0
var hazard := false
var gear := 1
var finished := false
var result_shown := false
var beams := false
var arm := 6.68
var orbit := 0.0
var pitch := 0.275
var rise := 0.0
var aerial := 34.0
var follow_yaw := 0.0
var _cam_steer_lead := 0.0
var _cam_accel_lag := 0.0
var _head_nod := 0.0
var _head_sway := 0.0
var _steer_input := 0.0
var head := 0.0
var demo_head_target := 0.0
var demo_start_hold := 0.0
var queued_look_l := false
var queued_look_r := false
var extension := 1.0
var actual := 1
var transition := 0.0
var sweep := PhysicsShapeQueryParameters3D.new()
var phases := [2, 0, 2, 0]
var last_phases := [-1, -1, -1, -1]
var last_seated := -1
var last_pose := Transform3D.IDENTITY
var lamps := []
var control_wait := 0
var _last_frame_usec := 0

# Simplified driving assist states
var _rev_hold_timer := 0.0
var _rev_wait_release := false
var _throttle_smooth := 0.0
var _brake_smooth := 0.0
var _on_hold := false
var _last_feedback_seen_t := -100.0
var _last_mode_was_segment_demo := false
var _demo_end_cond: Dictionary = {}
var _pending_result_hazard := false
var _saved_demo_rate := 1.0
var _world_ready := false

# Compatible shim for legacy lab scripts referencing `hud.visible`
var hud := Node.new()

func _ready():
	_load_segments()
	add_child(hud)
	add_child(settings)
	add_child(audio_rig)
	add_child(light)
	add_child(district)
	if OS.has_feature("web"):
		# Prevent 120Hz x 20-step death spiral on single-threaded browser WASM; yield smoothly while building!
		set_process(false)
		set_physics_process(false)
		Engine.physics_ticks_per_second = 60
		Engine.max_physics_steps_per_frame = 4
		district.visible = false
		await district.build_async(get_tree(), Callable(self, "_web_progress"))
	else:
		district.build()
	add_child(car)
	add_child(body)
	body.construct()
	add_child(mirrors)
	mirrors.attach(body, light.environment)
	add_child(guidance_3d)
	guidance_3d.setup(guide)
	add_child(traffic)
	traffic.setup(guide)
	camera.near = 0.08
	camera.far = 1920.0
	add_child(camera)
	camera.current = true
	sweep.shape = SphereShape3D.new()
	sweep.shape.radius = 0.213
	sweep.collision_mask = 1 | 2 | 4 | 16
	driver.signal_check = Callable(self, "_demo_signal_speed")
	# Headlight SpotLight3Ds are instantiated lazily on first toggle (saves WebGL2 SpotLight shader permutations on cold boot!)

	# Build UI and connect signals
	add_child(ui)
	ui.setup(settings, guide, segments)
	var touch_layer := CanvasLayer.new()
	touch_layer.layer = 12
	add_child(touch_layer)
	touch_layer.add_child(mobile_ui)
	mobile_ui.toggle_camera.connect(_toggle_camera)
	mobile_ui.toggle_pause.connect(_toggle_pause_from_touch)
	mobile_ui.toggle_signal.connect(_toggle_signal)
	mobile_ui.toggle_hazard.connect(_toggle_hazard)
	mobile_ui.toggle_fullscreen.connect(_toggle_fullscreen)
	# Sensible mobile-web performance tier on first launch (never downgrades Windows!)
	if OS.has_feature("web") and mobile_ui.is_mobile_env and not FileAccess.file_exists(settings.SETTINGS_PATH):
		settings.data["display"]["quality"] = 0
		settings.data["display"]["traffic_mode"] = 1
	_connect_ui()
	_apply_all_settings()

	# Apply display settings safely on interactive boot (skip when launched by test harnesses)
	var uargs := OS.get_cmdline_user_args()
	if not uargs.has("--no-display-apply"):
		if DisplayServer.get_name() != "headless":
			settings.apply_display_to_engine(get_window())

	_last_frame_usec = Time.get_ticks_usec()
	_enter_main_menu()
	if OS.has_feature("web"):
		await _prewarm_web_shaders()
	_world_ready = true
	set_process(true)
	set_physics_process(true)
	if uargs.has("--direct-demo"):
		_start_demo(94.0)
	if OS.has_feature("web"):
		call_deferred("_notify_web_ready")
	print("JINXING READY ", Time.get_ticks_msec(), " ms")

func _ensure_headlamps():
	if not lamps.is_empty():
		return
	for signum in [-1, 1]:
		var lamp := SpotLight3D.new()
		body.add_child(lamp)
		lamp.position = Vector3(2.109, 0.598, 0.566 * signum)
		lamp.rotation_degrees = Vector3(-4, -90, 0)
		lamp.spot_range = 36.0
		lamp.spot_angle = 29.0
		lamp.light_energy = 3.2
		lamp.light_color = Color("ffedcb")
		lamp.visible = beams
		lamps.append(lamp)

func _prewarm_web_shaders():
	# Reveal the real scene layers progressively across 4 frames (ground -> architecture -> foliage -> props).
	# Compiles ONLY the exact on-screen ArrayMesh/MultiMesh shader permutations with ZERO duplicate
	# QuadMesh shaders and ZERO off-screen overhead on cached reloads or SwiftShader!
	await district.reveal_layers_async(get_tree(), Callable(self, "_web_progress"))

func _web_progress(frac: float, msg: String):
	if not OS.has_feature("web"):
		return
	var pct := clampi(roundi(frac * 100.0), 0, 100)
	var safe_msg := msg.replace("'", "")
	JavaScriptBridge.eval("window.__laneformProgress && window.__laneformProgress(%d, '%s')" % [pct, safe_msg], true)

func _notify_web_ready():
	await get_tree().process_frame
	await get_tree().process_frame
	JavaScriptBridge.eval("window.__laneformReady && window.__laneformReady()", true)

func _load_segments():
	var raw := FileAccess.get_file_as_string("res://exam/segments.json")
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary and parsed.get("segments") is Array:
		segments = parsed["segments"]

func _connect_ui():
	ui.start_full_practice.connect(func(): ui.flash_transition(_start_full_practice))
	ui.start_segment.connect(func(sid: String, as_demo: bool): ui.flash_transition(func(): _start_segment_by_id(sid, as_demo)))
	ui.start_free_drive.connect(func(): ui.flash_transition(_start_free_drive))
	ui.start_demo.connect(func(t: float): ui.flash_transition(func(): _start_demo(t)))
	ui.start_exam.connect(func(as_assist: bool): ui.flash_transition(func(): _start_exam(as_assist)))
	ui.resume_drive.connect(_resume_drive)
	ui.retry_current.connect(func(): ui.flash_transition(_retry_current))
	ui.next_segment.connect(func(): ui.flash_transition(_go_next_segment))
	ui.watch_segment_demo.connect(func(): ui.flash_transition(_watch_current_segment_demo))
	ui.open_main_menu.connect(func(): ui.flash_transition(_enter_main_menu))
	ui.quit_game.connect(func(): get_tree().quit())
	ui.demo_toggle_pause.connect(_demo_toggle_pause)
	ui.demo_cycle_rate.connect(_demo_cycle_rate)
	ui.demo_toggle_practice.connect(func(): _start_segment_by_id(segments[active_seg_idx]["id"], false) if _last_mode_was_segment_demo else _start_full_practice())
	ui.apply_audio_now.connect(func(): audio_rig.apply_volumes(settings.data["audio"]))
	ui.apply_driving_now.connect(func(): pass)
	ui.apply_assist_now.connect(func():
		ui.apply_assist_prefs()
		_sync_judge_mode()
		_sync_mobile_visibility()
	)
	ui.apply_quality_now.connect(func(q: int):
		light.quality(q)
		mirrors.quality = q
	)
	ui.apply_atmosphere_now.connect(func(a: int):
		light.set_atmosphere(a)
	)
	ui.apply_traffic_now.connect(func(on: bool): traffic.set_enabled(on))
	ui.apply_traffic_mode_now.connect(func(m: int): traffic.set_mode(m))
	ui.request_display_change.connect(func(new_disp: Dictionary): settings.begin_display_change(new_disp, get_window()))
	ui.confirm_display_revert.connect(func():
		settings.confirm_display_change()
		ui.hide_revert_banner()
	)
	ui.cancel_display_revert.connect(func():
		settings.revert_display_change(get_window())
		ui.hide_revert_banner()
	)
	ui.keybinds_changed.connect(func(): judge.set_key_labels(settings.key_labels_dict()))
	ui.ui_sound.connect(func(cid: String): audio_rig.play_ui(cid))
	audio_rig.subtitle_changed.connect(func(txt: String, act: bool): ui.set_subtitle(txt, act))
	settings.revert_tick.connect(func(secs: float): ui.show_revert_banner(secs))
	settings.display_reverted.connect(func():
		ui.hide_revert_banner()
		ui.show_toast("已自动恢复原显示设置", true, 3.0)
	)

func _sync_judge_mode():
	if play_mode == PlayMode.DEMO or (play_mode == PlayMode.EXAM and not assisted_exam):
		judge.set_relaxed_look(false)
	else:
		judge.set_relaxed_look(bool(settings.data["assist"].get("simple_mode", false)))
	if traffic != null:
		traffic.set_exam_safe(play_mode == PlayMode.EXAM or play_mode == PlayMode.DEMO)

func _apply_all_settings():
	audio_rig.apply_volumes(settings.data["audio"])
	var q: int = int(settings.data["display"]["quality"])
	light.set_atmosphere(int(settings.data["display"].get("atmosphere", 0)))
	light.quality(q)
	mirrors.quality = q
	var tm_mode: int = int(settings.data["display"].get("traffic_mode", 1 if bool(settings.data["display"].get("traffic_enabled", true)) else 0))
	traffic.set_mode(tm_mode)
	mobile_ui.set_touch_prefs(
		float(settings.data["assist"].get("touch_scale", 1.0)),
		float(settings.data["assist"].get("touch_opacity", 0.85))
	)
	judge.set_key_labels(settings.key_labels_dict())
	_sync_judge_mode()
	ui.apply_assist_prefs()

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		mobile_ui.clear_all()
		if not testing and play_mode != PlayMode.MENU and not paused and ui.screen == AppUIScript.Screen.NONE:
			_pause_drive()
			ui.show_screen(AppUIScript.Screen.PAUSE)
			_throttle_smooth = 0.0
			_brake_smooth = 0.0
			_rev_hold_timer = 0.0

func _enter_main_menu():
	play_mode = PlayMode.MENU
	auto = false
	practice = false
	assisted_exam = false
	_last_mode_was_segment_demo = false
	_demo_end_cond.clear()
	set_rate(1.0)
	paused = true
	car.manual = true
	car.freeze = true
	jump(94.0)
	car.freeze = true
	paused = true
	audio_rig.clear_voice(true)
	audio_rig.set_drive_active(false)
	guidance_3d.set_enabled(false)
	mirrors.refresh(false)
	mode = 1
	actual = 1
	body.visibility(false)
	last_seated = 0
	ui.leave_drive_to_menu()

func _set_default_camera():
	var dc: int = int(settings.data["driving"].get("default_camera", 1))
	mode = dc
	actual = dc
	prev_mode = dc
	transition = 0.0
	orbit = 0.0
	rise = 0.0
	head = 0.0
	follow_yaw = car.heading()
	body.visibility(mode == 0)
	last_seated = 1 if mode == 0 else 0

func _start_full_practice():
	_last_mode_was_segment_demo = false
	_demo_end_cond.clear()
	play_mode = PlayMode.PRACTICE
	auto = false
	practice = true
	assisted_exam = false
	car.freeze = false
	car.manual = true
	checkpoint = 94.0
	jump(94.0)
	_set_default_camera()
	judge.reset(false, false, false)
	_sync_judge_mode()
	judge.set_key_labels(settings.key_labels_dict())
	audio_rig.clear_voice(true)
	audio_rig.reset_mechanical()
	audio_rig.set_drive_active(true)
	guidance_3d.set_enabled(true)
	ui.set_drive_active("practice", false, "起步提示：先按 [%s] 开左灯 >3 秒，再按 [%s] 左观察后按 W/↑ 起步" % [settings.key_name("signal_left"), settings.key_name("look_left")])

func _start_segment_by_id(seg_id: String, as_demo: bool = false):
	var idx := 0
	for i in segments.size():
		if str(segments[i]["id"]) == seg_id:
			idx = i
			break
	active_seg_idx = idx
	var seg: Dictionary = segments[idx]
	var st_t: float = float(seg.get("demo_t" if as_demo else "start_t", 94.0))
	checkpoint = st_t
	car.freeze = false
	if as_demo:
		_last_mode_was_segment_demo = true
		_demo_end_cond = seg.get("end", {}).duplicate()
		play_mode = PlayMode.DEMO
		auto = true
		practice = false
		car.manual = false
		jump(st_t)
		_set_default_camera()
		judge.configure_segment(seg)
		judge.demo_mode = true
		judge.set_relaxed_look(false)
		demo_start_hold = 3.3 if st_t <= 94.5 else 0.0
		audio_rig.clear_voice(true)
		audio_rig.reset_mechanical()
		audio_rig.set_drive_active(true)
		guidance_3d.set_enabled(true)
		ui.set_drive_active("demo", idx < segments.size() - 1, "示范：%s（点击“我来练”可随时上手）" % str(seg["name"]))
	else:
		_last_mode_was_segment_demo = false
		_demo_end_cond.clear()
		play_mode = PlayMode.SEGMENT
		auto = false
		practice = true
		assisted_exam = false
		car.manual = true
		jump(st_t)
		_set_default_camera()
		judge.configure_segment(seg)
		_sync_judge_mode()
		judge.set_key_labels(settings.key_labels_dict())
		audio_rig.clear_voice(true)
		audio_rig.reset_mechanical()
		audio_rig.set_drive_active(true)
		guidance_3d.set_enabled(true)
		ui.set_drive_active("segment", idx < segments.size() - 1, "%s：%s" % [str(seg["name"]), str(seg["goal"])])

func _start_free_drive():
	_last_mode_was_segment_demo = false
	_demo_end_cond.clear()
	play_mode = PlayMode.FREE
	auto = false
	practice = false
	assisted_exam = false
	car.freeze = false
	car.manual = true
	checkpoint = 94.0
	jump(94.0)
	_set_default_camera()
	judge.active = false
	audio_rig.clear_voice(true)
	audio_rig.reset_mechanical()
	audio_rig.set_drive_active(true)
	guidance_3d.set_enabled(false)
	ui.set_drive_active("free", false, "自由驾驶：W/S 或 ↑↓ 加减速，停稳长按刹车入倒挡 · 按 Esc 打开菜单")

func _start_demo(start_t: float):
	_last_mode_was_segment_demo = false
	_demo_end_cond.clear()
	play_mode = PlayMode.DEMO
	auto = true
	practice = false
	assisted_exam = false
	car.freeze = false
	car.manual = false
	checkpoint = start_t
	jump(start_t)
	_set_default_camera()
	judge.reset(false, true, false)
	demo_start_hold = 3.3 if start_t <= 94.5 else 0.0
	audio_rig.clear_voice(true)
	audio_rig.reset_mechanical()
	audio_rig.set_drive_active(true)
	guidance_3d.set_enabled(true)
	ui.set_drive_active("demo", false, "全程自动示范（严格执行 17 项真实规则并由判定引擎实评）")

func _start_exam(as_assisted: bool):
	_last_mode_was_segment_demo = false
	_demo_end_cond.clear()
	play_mode = PlayMode.EXAM
	auto = false
	practice = true
	assisted_exam = as_assisted
	car.freeze = false
	car.manual = true
	checkpoint = 94.0
	jump(94.0)
	_set_default_camera()
	judge.reset(true, false, as_assisted)
	_sync_judge_mode()
	judge.set_key_labels(settings.key_labels_dict())
	audio_rig.clear_voice(true)
	audio_rig.reset_mechanical()
	audio_rig.set_drive_active(true)
	guidance_3d.set_enabled(as_assisted)
	var tip := "辅助模拟考试（不计入标准最高分）" if as_assisted else "标准模拟考试已开始：按路标、标线与语音口令驾驶（模拟评分）"
	ui.set_drive_active("exam", false, tip)

func _retry_current():
	match play_mode:
		PlayMode.SEGMENT:
			_start_segment_by_id(str(segments[active_seg_idx]["id"]), false)
		PlayMode.EXAM:
			_start_exam(assisted_exam)
		PlayMode.PRACTICE:
			_start_full_practice()
		PlayMode.FREE:
			_start_free_drive()
		PlayMode.DEMO:
			if _last_mode_was_segment_demo:
				_start_segment_by_id(str(segments[active_seg_idx]["id"]), true)
			else:
				_start_demo(94.0)

func _go_next_segment():
	if active_seg_idx + 1 < segments.size():
		_start_segment_by_id(str(segments[active_seg_idx + 1]["id"]), false)
	else:
		ui.show_screen(AppUIScript.Screen.PRACTICE_HUB)

func _watch_current_segment_demo():
	if segments.size() > 0:
		_start_segment_by_id(str(segments[active_seg_idx]["id"]), true)

func _pause_drive():
	if paused:
		return
	paused = true
	_saved_demo_rate = rate
	Engine.time_scale = 1.0
	audio_rig.set_drive_active(false)

func _resume_drive():
	if not paused:
		return
	paused = false
	if play_mode == PlayMode.DEMO:
		Engine.time_scale = _saved_demo_rate
	else:
		Engine.time_scale = 1.0
	if play_mode != PlayMode.MENU:
		audio_rig.set_drive_active(true)

func _demo_toggle_pause():
	if play_mode != PlayMode.DEMO:
		return
	if paused:
		_resume_drive()
	else:
		_pause_drive()

func _demo_cycle_rate():
	if play_mode != PlayMode.DEMO:
		return
	set_rate(2.0 if rate == 1.0 else (4.0 if rate == 2.0 else 1.0))

func mid(x):
	return guide.mid(x)

func jump(t: float):
	clock = clampf(t, 94.0, 403.0)
	var s: float = guide.at_time(clock)
	driver.reset(s)
	car.reset(guide.pose(s))
	if not testing:
		car.reset_physics_interpolation()
	body.transform = car.transform
	body.reset_physics_interpolation()
	last_pose = car.transform
	gear = 1
	sig = 0
	hazard = false
	speed = 0.0
	elapsed = 0.0
	finished = false
	result_shown = false
	_pending_result_hazard = false
	queued_look_l = false
	queued_look_r = false
	demo_head_target = 0.0
	demo_start_hold = 3.3 if (auto and clock <= 94.5 and not testing) else 0.0
	_on_hold = not auto
	_rev_hold_timer = 0.0
	_rev_wait_release = false
	_throttle_smooth = 0.0
	_brake_smooth = 0.0
	_steer_input = 0.0
	_cam_steer_lead = 0.0
	_cam_accel_lag = 0.0
	_head_nod = 0.0
	_head_sway = 0.0
	_last_feedback_seen_t = -100.0
	follow_yaw = car.heading()
	orbit = 0.0
	head = 0.0
	extension = 1.0
	control_wait = 1
	set_rate(1.0)
	paused = false
	if ui != null and ui.toast_panel != null:
		ui.toast_panel.visible = false
		ui._toast_timer = 0.0
	last_phases = [-1, -1, -1, -1]
	lights()

func set_rate(v: float):
	rate = maxf(0.25, v)
	if not testing:
		Engine.time_scale = rate
		if OS.has_feature("web"):
			Engine.physics_ticks_per_second = 60 * maxi(1, int(rate))
			Engine.max_physics_steps_per_frame = 6
		else:
			Engine.physics_ticks_per_second = 120 * maxi(1, int(rate))
			Engine.max_physics_steps_per_frame = 60

func lights():
	var t := fmod(elapsed + 4.0, 50.0)
	if auto or play_mode == PlayMode.MENU:
		t = fmod((clock - 268.0) + 10.0, 50.0) + 50.0 if clock < 258.0 else fposmod(clock - 258.0, 50.0)
	t = fposmod(t, 50.0)
	phases[0] = 2 if t < 35.0 else 1 if t < 38.0 else 0
	phases[1] = 2 if t >= 39.0 and t < 46.0 else 1 if t >= 46.0 and t < 49.0 else 0
	phases[2] = 0 if clock > 348.0 and clock < 372.0 else 2
	phases[3] = 2 if clock > 348.0 and clock < 372.0 else 0
	if phases != last_phases:
		last_phases = phases.duplicate()
		district.palette.update_signals(phases)

func _demo_signal_speed(s_pos: float, v: float) -> float:
	var p: float = guide.sample(s_pos, guide.PX)
	if p < 1131.0 and p > 1070.0 and phases[0] != 2:
		var remain := 1128.5 - p
		if remain <= 0.5: return 0.0
		return minf(v, sqrt(maxf(0.0, 2.2 * remain)))
	return 99.0

func _demo_look_bias(x: float, z: float, d: float, s_pos: float) -> float:
	if s_pos < 6.5: return -0.58 if demo_start_hold < 2.2 and demo_start_hold > 0.6 else 0.0
	if x >= 103.0 and x <= 118.0 and z > 240.0: return -0.55 if x > 110.0 else 0.55
	if x >= 84.0 and x <= 103.0 and z >= 92.0 and z <= 111.0: return -0.55 if z > 101.5 else 0.55
	if x >= 84.0 and x <= 103.0 and z >= 59.0 and z <= 76.0: return -0.55 if z > 67.5 else 0.55
	if x >= 106.0 and x <= 138.0 and d >= 12.6 and z >= 36.0 and z <= 52.0: return -0.62
	if d > 0.0 and d < 12.6:
		for xl in [429.27, 1131.0, 1326.0]:
			if x >= xl - 28.0 and x <= xl - 1.0: return -0.55 if x < xl - 14.5 else 0.55
		if x >= 2140.0 and x <= 2179.0: return 0.58
	if d < 0.0 and x >= 1984.0 and x <= 2011.0: return 0.58
	return 0.0

static func _demo_brake_tap(x: float, z: float, d: float, v: float) -> float:
	if v < 1.2: return 0.0
	if x >= 104.5 and x <= 118.0 and z > 240.0: return 0.22
	if x >= 84.0 and x <= 103.0 and z >= 93.0 and z <= 112.0: return 0.22
	if x >= 84.0 and x <= 103.0 and z >= 60.0 and z <= 76.0: return 0.22
	if d > 0.0 and d < 12.6:
		for xl in [429.27, 1131.0, 1326.0]:
			if x >= xl - 26.0 and x <= xl - 3.0: return 0.24
	return 0.0

func _physics_process(dt: float):
	if testing or paused or play_mode == PlayMode.MENU:
		return
	last_pose = car.transform
	if control_wait > 0:
		control_wait -= 1
		return
	elapsed += dt
	speed = absf(car.signed_speed)
	gear = car.transmission.gear
	yaw = car.heading()
	clock = driver.sense(car)
	lights()
	var x: float = car.position.x
	var z: float = car.position.z
	var d: float = z - mid(x)
	var look_l_now: bool = queued_look_l or settings.is_action_pressed("look_left") or mobile_ui.look_l_on or head < -0.42
	var look_r_now: bool = queued_look_r or settings.is_action_pressed("look_right") or mobile_ui.look_r_on or head > 0.42
	queued_look_l = false
	queued_look_r = false

	if auto:
		if demo_start_hold > 0.0:
			demo_start_hold = maxf(0.0, demo_start_hold - dt)
			sig = -1
			car.command(0.0, 0.38, 0.0)
		else:
			driver.pilot(car, dt)
			var tap := _demo_brake_tap(x, z, d, car.signed_speed)
			if tap > car.braking:
				car.command(0.0, tap, car.steer_target)
			sig = blink(clock)
			if driver.terminal and speed < 0.08:
				hazard = true
		demo_head_target = _demo_look_bias(x, z, d, driver.position)
		if demo_head_target < -0.42: look_l_now = true
		if demo_head_target > 0.42: look_r_now = true
		judge.set_signal(0 if hazard else sig)
		judge.set_hazard(hazard)
		judge.step(dt, driver.position, car.position, yaw, car.signed_speed, d, gear, car.braking, look_l_now, look_r_now, phases[0], car.contact_type, car.impulse)
		if _last_mode_was_segment_demo and judge.finished and not result_shown:
			result_shown = true
			_pause_drive()
			ui.show_result(judge.summary(), true, active_seg_idx + 1 < segments.size(), false)
	else:
		_step_human_controls(dt, x, z, d, look_l_now, look_r_now)

	traffic.step(dt, car.position, phases[0], speed)
	if car.position.y < -16.0 or absf(car.position.z) > 1580.0 or car.position.x < -1300.0 or car.position.x > 3290.0:
		jump(checkpoint)

func _step_human_controls(dt: float, x: float, z: float, d: float, look_l_now: bool, look_r_now: bool):
	var dr: Dictionary = settings.data["driving"]
	var thr_resp := float(dr["throttle_response"])
	var brk_resp := float(dr["brake_response"])
	var steer_sens := float(dr["steer_sensitivity"])
	var steer_ret := float(dr["steer_return"])
	var auto_rev := bool(dr["auto_reverse"])

	var want_fwd: bool = settings.is_action_pressed("throttle") or mobile_ui.throttle_on
	var want_brk: bool = settings.is_action_pressed("brake") or mobile_ui.brake_on
	var want_hb: bool = settings.is_action_pressed("handbrake")

	# Safe contextual auto-reverse:
	# High-speed braking NEVER shifts into Reverse. Only holding brake when fully stopped (<0.25 m/s)
	# fills a 0.65 s hold indicator; pressing W/Up while in R smoothly brakes and shifts back to D!
	var thr_cmd := 0.0
	var brk_cmd := 0.0
	if gear > 0:
		if want_brk and speed < 0.25 and not want_fwd and auto_rev:
			if not _rev_wait_release:
				_rev_hold_timer += dt
				if _rev_hold_timer >= 0.65:
					_rev_hold_timer = 0.0
					_rev_wait_release = true
					car.transmission.reset(0.0, true)
					gear = -1
					_on_hold = false
					audio_rig.queue_voice("reverse_on", "已进入倒挡，请慢速倒车。", 1, 2.0, false)
					ui.show_toast("已进入倒挡 R（按前进键回 D 挡）", true, 2.5)
		else:
			_rev_hold_timer = 0.0
			if not want_brk:
				_rev_wait_release = false
		thr_cmd = 1.0 if want_fwd else 0.0
		brk_cmd = 1.0 if want_hb else (1.0 if (want_brk or _on_hold) else 0.0)
	else:
		# In Reverse (R): Brake key accelerates gently backward; Forward key brakes & returns to D once stopped!
		if want_fwd and speed < 0.25 and not want_brk and auto_rev:
			_rev_hold_timer += dt
			if _rev_hold_timer >= 0.35:
				_rev_hold_timer = 0.0
				car.transmission.reset(0.0, false)
				gear = 1
				_on_hold = false
				ui.show_toast("已切回前进挡 D", true, 1.8)
		else:
			_rev_hold_timer = 0.0
		thr_cmd = 0.85 if (want_brk and not _rev_wait_release) else 0.0
		if not want_brk:
			_rev_wait_release = false
		brk_cmd = 1.0 if want_hb else (1.0 if (want_fwd or _on_hold) else 0.0)

	if thr_cmd > 0.0:
		_on_hold = false

	# Progressive quadratic-blended pedal shaping: ultra-controllable low speed (<=30, pull-over) + crisp braking
	_throttle_smooth = lerpf(_throttle_smooth, thr_cmd, 1.0 - exp(-dt * (5.0 * thr_resp if thr_cmd > _throttle_smooth else 11.5)))
	_brake_smooth = lerpf(_brake_smooth, brk_cmd, 1.0 - exp(-dt * (6.8 * brk_resp if brk_cmd > _brake_smooth else 12.5)))
	var thr_shaped := clampf((0.46 * _throttle_smooth + 0.54 * _throttle_smooth * _throttle_smooth) * 0.78, 0.0, 0.84)
	var brk_shaped := 1.0 if want_hb else clampf((0.55 * _brake_smooth + 0.45 * _brake_smooth * _brake_smooth) * 0.70, 0.0, 0.92)

	# Progressive non-linear keyboard/touch steering (single source of truth via sedan.gd caster return!):
	# Gentle initial ramp for +/-30 cm straight-line micro-corrections, smoothly accelerating to full lock for turns.
	var side_kb: float = float(int(settings.is_action_pressed("steer_right")) - int(settings.is_action_pressed("steer_left")))
	var side: float = mobile_ui.steer_val if absf(mobile_ui.steer_val) > 0.01 else side_kb
	if absf(side) > 0.01:
		var ramp_spd := (2.6 + 2.8 * absf(_steer_input)) * steer_sens
		if side * _steer_input < 0.0:
			ramp_spd *= 2.1
		_steer_input = move_toward(_steer_input, clampf(side, -1.0, 1.0), ramp_spd * dt)
	else:
		_steer_input = move_toward(_steer_input, 0.0, (4.8 * steer_ret) * dt)
	var shaped_side: float = signf(_steer_input) * (0.36 * absf(_steer_input) + 0.64 * _steer_input * _steer_input)
	var limit := clampf(0.588 / (1.0 + speed * speed * 0.0195), 0.068, car.MAX_STEER)
	car.steer_return_mult = steer_ret
	var steer_goal := shaped_side * limit * clampf(steer_sens, 0.6, 1.6)
	car.command(thr_shaped, brk_shaped, steer_goal)

	if practice:
		judge.set_signal(0 if hazard else sig)
		judge.set_hazard(hazard)
		judge.step(dt, driver.position, car.position, yaw, car.signed_speed, d, gear, car.braking, look_l_now, look_r_now, phases[0], car.contact_type, car.impulse)
		finished = judge.finished
		if judge.sig_dir == 0 and sig != 0 and not hazard:
			sig = 0
		# Emit prioritized voice cues from judge.gd
		for ve in judge.pop_voice_events():
			audio_rig.queue_voice(str(ve["clip"]), str(ve["text"]), int(ve["prio"]), float(ve["cooldown"]), bool(ve["interrupt"]))
		# Toast feedback
		if judge.last_feedback_t > _last_feedback_seen_t and judge.last_feedback != "":
			_last_feedback_seen_t = judge.last_feedback_t
			ui.show_toast(judge.last_feedback, judge.last_feedback_ok, 3.2)
			audio_rig.play_ui("sfx_ok" if judge.last_feedback_ok else "sfx_err")

		if judge.finished and not result_shown:
			result_shown = true
			var s: Dictionary = judge.summary()
			if play_mode == PlayMode.SEGMENT:
				settings.record_segment(str(s["segment_id"]), bool(s["passed"]), float(s["segment_elapsed_s"]), int(s["score"]), float(s["pull_gap_m"]), int(s["smoothness"]))
			elif play_mode == PlayMode.EXAM:
				settings.record_exam(int(s["score"]), bool(s["passed"]), bool(s["assisted_exam"]), s.get("events", []), float(s["pull_gap_m"]), int(s["smoothness"]))
			_pending_result_hazard = (judge.states.get("R17_AFTER_PARK", "") == "pending" and (play_mode == PlayMode.EXAM or str(s["segment_id"]) == "S09_PULLOVER"))
			if not _pending_result_hazard:
				_pause_drive()
			ui.show_result(s, play_mode == PlayMode.SEGMENT, active_seg_idx + 1 < segments.size(), _pending_result_hazard)
		elif result_shown and _pending_result_hazard and hazard and judge.states.get("R17_AFTER_PARK", "") == "passed":
			_pending_result_hazard = false
			var s2: Dictionary = judge.summary()
			if play_mode == PlayMode.SEGMENT:
				settings.record_segment(str(s2["segment_id"]), bool(s2["passed"]), float(s2["segment_elapsed_s"]), int(s2["score"]), float(s2["pull_gap_m"]), int(s2["smoothness"]))
			ui.show_result(s2, play_mode == PlayMode.SEGMENT, active_seg_idx + 1 < segments.size(), false)
			audio_rig.play_ui("sfx_ok")

func blink(t: float) -> int:
	if (t > 104.0 and t < 116.0) or (t > 157.0 and t < 170.5) or (t >= 388.0 and t < 403.0): return 1
	if t < 99.0 or (t >= 170.5 and t < 182.0) or (t > 187.0 and t < 201.0) or (t > 293.0 and t < 304.0) or (t > 349.0 and t < 366.0): return -1
	return 0

func safe_arm(p: Vector3, dir: Vector3, dt: float) -> Vector3:
	sweep.transform = Transform3D(Basis.IDENTITY, p)
	sweep.motion = dir
	var reach := get_world_3d().direct_space_state.cast_motion(sweep)
	var available: float = reach[0] if reach.size() == 2 else 1.0
	extension = minf(available, lerpf(extension, 1.0, 1.0 - exp(-6.0 * dt)))
	return p + dir * extension

func camera_pose(dt: float):
	if play_mode == PlayMode.MENU and not testing:
		# Iconic hero view facing the Oriental Fashion Driving School facade, blue glass & exam fleet
		mirrors.refresh(false)
		menu_orbit_t += dt * 0.085
		camera.fov = 44.0
		var sway := sin(menu_orbit_t)
		camera.position = Vector3(138.0 + sway * 5.5, 4.9 + 0.5 * sin(menu_orbit_t * 0.7), 237.0 + sway * 2.2)
		camera.look_at(Vector3(152.5, 3.2, 272.0), Vector3.UP)
		return

	var t: Transform3D = body.global_transform
	var shift: float = float(int(settings.is_action_pressed("look_right")) - int(settings.is_action_pressed("look_left")))
	if absf(shift) < 0.01:
		shift = float(int(mobile_ui.look_r_on) - int(mobile_ui.look_l_on))
	var offset := orbit + shift * (1.22 if mode == 0 else 1.56)
	if auto and shift == 0.0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and mode == 0:
		offset = demo_head_target * 0.7
	head = lerp_angle(head, offset, 1.0 - exp(-13.0 * dt))
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and mode != 2:
		orbit = lerp_angle(orbit, 0.0, 1.0 - exp(-3.9 * dt))
		rise = lerpf(rise, 0.0, 1.0 - exp(-4.0 * dt))
	var reduce_m: bool = bool(settings.data["assist"].get("reduce_motion", false)) if settings != null else false
	if mode == 0:
		var eye := Vector3(-0.169, 1.215, -0.352)
		var a := clampf(head, -1.81, 1.81)
		eye.z += 0.106 * sin(a)
		eye.x += 0.074 * (1.0 - cos(a))
		if not reduce_m and not testing:
			_head_nod = lerpf(_head_nod, clampf(-car.ax * 0.0042, -0.024, 0.028), 1.0 - exp(-9.0 * dt))
			_head_sway = lerpf(_head_sway, clampf(-car.az * 0.0055, -0.032, 0.032), 1.0 - exp(-8.5 * dt))
			eye.x += _head_nod * 0.45
			eye.z += _head_sway
		else:
			_head_nod = 0.0
			_head_sway = 0.0
		camera.position = t * eye
		camera.fov = 60.0 + (minf(2.4, 0.10 * speed) if not reduce_m else 0.0)
		camera.look_at(camera.position + t.basis * Vector3(cos(a), -0.118 + rise + _head_nod * 0.5, sin(a)), t.basis.y)
		mirrors.refresh(true, eye)
	else:
		mirrors.refresh(false)
		var y := atan2(t.basis.x.z, t.basis.x.x)
		follow_yaw = lerp_angle(follow_yaw, y, 1.0 - exp(-7.2 * dt))
		# Dynamic cornering look-ahead + longitudinal breathing (respects reduce_motion!)
		var target_lead := clampf(car.steering * 0.24 * clampf(speed / 5.5, 0.15, 1.0), -0.18, 0.18) if (not reduce_m and not testing and mode == 1) else 0.0
		_cam_steer_lead = lerpf(_cam_steer_lead, target_lead, 1.0 - exp(-5.2 * dt))
		var target_lag := clampf(car.ax * 0.055, -0.32, 0.36) if (not reduce_m and not testing and mode == 1) else 0.0
		_cam_accel_lag = lerpf(_cam_accel_lag, target_lag, 1.0 - exp(-4.8 * dt))
		var a := follow_yaw + head + _cam_steer_lead * 0.55
		var v := Vector3(cos(a), 0.0, sin(a))
		var target: Vector3 = t.origin + Vector3.UP * 1.24
		if mode == 2:
			camera.fov = 44.0
			camera.position = target + (-v * cos(pitch) + Vector3.UP * sin(pitch)) * aerial
			camera.look_at(target)
		else:
			camera.fov = 48.0 + minf(6.5, 0.26 * speed)
			var back := arm + 0.032 * speed + _cam_accel_lag
			var elev := clampf(0.268 + rise - _cam_accel_lag * 0.025, 0.084, 0.92)
			var travel: Vector3 = -v * back + Vector3.UP * (back * elev - t.basis.x.y * back)
			var p: Vector3 = target + Vector3.UP * 0.46
			var place := safe_arm(p, travel, dt)
			if place.distance_to(p) < 2.63:
				place = safe_arm(p, Vector3.UP * 3.1 - v * 1.52, dt)
			camera.position = place
			var look_side := Vector3(-v.z, 0.0, v.x) * (_cam_steer_lead * 2.1)
			camera.look_at(target + v * 1.65 + look_side - Vector3.UP * 0.18)

func _process(dt: float):
	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_frame_usec) / 1000000.0, 0.001, 0.1)
	_last_frame_usec = now_usec

	if testing:
		# Exact V3 benchmark compatibility path (hide menu overlay, lock quality=1, drive mode 0/1 camera)
		if play_mode == PlayMode.MENU:
			play_mode = PlayMode.DEMO
			if ui != null:
				ui.visible = false
			guidance_3d.set_enabled(false)
			car.freeze = true
		dt = test_dt
		var s: float = guide.at_time(clock)
		var transform_at: Transform3D = guide.pose(s)
		car.freeze = true
		car.transform = transform_at
		car.signed_speed = guide.sample(s, guide.SPEED)
		car.steering = atan(guide.sample(s, guide.CURVE) * 2.604)
		car.transmission.reset(car.signed_speed, false)
		speed = car.signed_speed
		elapsed = clock - 94.0
		sig = blink(clock)
		lights()
		body.transform = transform_at
		traffic.step(0.0, car.position)
	else:
		settings.tick_revert(real_dt, get_window())
		audio_rig.step_voice(real_dt)
		if play_mode == PlayMode.MENU:
			lights()
		elif not paused:
			body.transform = last_pose.interpolate_with(car.transform, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))
		else:
			body.transform = car.transform

	if transition > 0.0:
		var rm: bool = bool(settings.data["assist"].get("reduce_motion", false))
		if rm:
			transition = 0.0
			mode = actual
			ui.veil.color.a = 0.0
		else:
			transition = maxf(0.0, transition - real_dt)
			ui.veil.color.a = 0.72 * (1.0 - absf(transition / 0.12 - 1.0))
			if transition < 0.12: mode = actual
	var seated := (mode == 0 and (play_mode != PlayMode.MENU or testing))
	if int(seated) != last_seated:
		last_seated = int(seated)
		body.visibility(seated)
	body.motion(car)
	var flash_on := fmod(elapsed, 0.76) < 0.395
	var blink_code := 2 if (hazard and flash_on) else (sig if flash_on else 0)
	body.indications(blink_code, car.braking > 0.065, car.transmission.gear < 0, beams)

	if not testing:
		var in_tunnel := smoothstep(677.0, 741.0, car.position.x) * (1.0 - smoothstep(812.0, 850.0, car.position.x))
		light.step_exposure(real_dt, in_tunnel, seated)
		var on_curb: bool = car.wheels.any(func(w): return w.surface == "curb")
		var on_soil: bool = car.wheels.any(func(w): return w.surface == "soil" or w.surface == "gravel")
		audio_rig.step_drive(real_dt, car, mode, flash_on, (hazard or sig != 0) and not paused and play_mode != PlayMode.MENU, in_tunnel, on_curb, on_soil, traffic.pass_intensity, traffic.pass_pan)

	camera_pose(real_dt if not testing else (dt / maxf(rate, 0.01)))

	if testing:
		return

	var x: float = car.position.x
	var d: float = car.position.z - mid(x)
	var glvl: int = int(settings.data["assist"].get("guide_level", 2))
	if play_mode in [PlayMode.PRACTICE, PlayMode.SEGMENT, PlayMode.DEMO]:
		guidance_3d.step(real_dt, driver.position, car.position, d, glvl if play_mode != PlayMode.DEMO else 2, judge)
	elif play_mode == PlayMode.EXAM and assisted_exam:
		guidance_3d.step(real_dt, driver.position, car.position, d, glvl, judge)
	else:
		guidance_3d.set_enabled(false)

	if play_mode != PlayMode.MENU:
		_sync_mobile_visibility()
		mobile_ui.sync_state(sig, hazard, gear)
		var g_info := {}
		if practice or play_mode == PlayMode.DEMO:
			g_info = judge.next_guidance(driver.position, car.position, yaw, d, car.signed_speed, gear)
		var kind_s := "demo" if play_mode == PlayMode.DEMO else ("free" if play_mode == PlayMode.FREE else ("segment" if play_mode == PlayMode.SEGMENT else ("exam" if play_mode == PlayMode.EXAM else "practice")))
		var rev_pct := clampf(_rev_hold_timer / 0.65, 0.0, 1.0) if (gear > 0 and _rev_hold_timer > 0.05) else 0.0
		var signed_cm: float = (d - judge.straight_start_d) * 100.0 if judge.straight_active else 0.0
		ui.update_hud(real_dt, {
			"kind": kind_s,
			"seg_id": str(segments[active_seg_idx]["id"]) if segments.size() > 0 else "",
			"seg_name": str(segments[active_seg_idx]["name"]) if segments.size() > 0 else "",
			"speed_kph": absf(car.signed_speed) * 3.6,
			"sig": sig,
			"sig_age": judge.sig_age,
			"hazard": hazard,
			"flash_on": flash_on,
			"gear": gear,
			"ratio": car.transmission.ratio_index,
			"dist_km": driver.position * 0.001,
			"landmark": landmark(),
			"score": judge.score,
			"failed": judge.failed,
			"guide_level": glvl,
			"assisted_exam": assisted_exam,
			"guidance": g_info,
			"hold45_ok": judge.hold45_passed,
			"hold45_streak": judge.hold45_streak,
			"straight_signed_cm": signed_cm,
			"look_l_act": judge.sim_t - judge.last_look_l <= 3.0,
			"look_r_act": judge.sim_t - judge.last_look_r <= 3.0,
			"rev_hold_pct": rev_pct,
			"paused": paused,
			"rate": rate,
			"touch_active": mobile_ui.active_mode,
			"cam_mode": mode,
		})
	else:
		mobile_ui.set_enabled_mode(int(settings.data["assist"].get("touch_mode", 0)), false)

func landmark() -> String:
	var loc := "考试车位"
	for p in guide.data.nodes:
		if p[0] > clock + 0.64: break
		loc = p[4]
	return loc

func _unhandled_input(e: InputEvent):
	if testing or not _world_ready:
		return
	if e is InputEventKey:
		if ui.handle_global_key(e):
			return
	if play_mode == PlayMode.MENU or ui.is_modal_open():
		return

	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var cs := float(settings.data["driving"].get("camera_sensitivity", 1.0))
		orbit = wrapf(orbit + e.relative.x * 0.005 * cs, -PI, PI)
		if mode == 2: pitch = clampf(pitch + e.relative.y * 0.005 * cs, 0.15, 1.53)
		else: rise = clampf(rise + e.relative.y * 0.003 * cs, -0.21, 0.584)
	if e is InputEventMouseButton and e.pressed:
		var zoom := int(e.button_index == 5) - int(e.button_index == 4)
		if zoom != 0:
			if mode == 2: aerial = clampf(aerial * pow(1.13, zoom), 7.0, 338.0)
			else: arm = clampf(arm + zoom * 0.55, 4.7, 12.0)

	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if e.keycode == KEY_F11:
		_toggle_fullscreen()
		return

	if settings.matches_event("look_left", e.keycode):
		queued_look_l = true
	elif settings.matches_event("look_right", e.keycode):
		queued_look_r = true
	elif settings.matches_event("signal_left", e.keycode):
		_toggle_signal(-1)
	elif settings.matches_event("signal_right", e.keycode):
		_toggle_signal(1)
	elif settings.matches_event("hazard", e.keycode):
		_toggle_hazard()
	elif settings.matches_event("camera_toggle", e.keycode):
		_toggle_camera()
	elif settings.matches_event("aerial_assist", e.keycode):
		# Top-down assist allowed in Practice/Segment/Free/Demo/Assisted Exam ONLY!
		if play_mode == PlayMode.EXAM and not assisted_exam:
			ui.show_toast("标准模拟考试中俯视辅助已禁用", false, 2.2)
		else:
			if mode == 2:
				actual = prev_mode
			else:
				prev_mode = mode
				actual = 2
				pitch = 1.15
				aerial = 22.0
			transition = 0.24
			orbit = 0.0
			rise = 0.0
			follow_yaw = car.heading()
	elif settings.matches_event("headlights", e.keycode):
		beams = not beams
		_ensure_headlamps()
		for lamp in lamps: lamp.visible = beams
	elif settings.matches_event("gear_toggle", e.keycode):
		if not auto and speed < 0.25:
			var to_rev: bool = car.transmission.gear > 0
			car.transmission.reset(0.0, to_rev)
			gear = -1 if to_rev else 1
			_on_hold = true
			ui.show_toast("已切入倒挡 R" if to_rev else "已切回前进挡 D", true, 1.8)
	elif settings.matches_event("retry", e.keycode):
		if play_mode == PlayMode.EXAM:
			ui._ask_confirm("重新开始模拟考试？", "当前考试进度将会清空。", func(): ui.flash_transition(_retry_current))
		else:
			ui.flash_transition(_retry_current)
	elif play_mode == PlayMode.DEMO and e.keycode == KEY_SPACE:
		_demo_toggle_pause()
	elif play_mode == PlayMode.DEMO and e.keycode == KEY_T:
		_demo_cycle_rate()

func _sync_mobile_visibility():
	var tm: int = int(settings.data["assist"].get("touch_mode", 0))
	mobile_ui.set_touch_prefs(
		float(settings.data["assist"].get("touch_scale", 1.0)),
		float(settings.data["assist"].get("touch_opacity", 0.85))
	)
	var drive_vis: bool = (play_mode != PlayMode.MENU and play_mode != PlayMode.DEMO and ui.screen == AppUIScript.Screen.NONE and not paused)
	mobile_ui.set_enabled_mode(tm, drive_vis)
	if mobile_ui.active_mode:
		judge.set_key_labels({
			"signal_left": "左灯",
			"signal_right": "右灯",
			"look_left": "左看",
			"look_right": "右看",
			"brake": "刹车",
			"throttle": "油门",
			"steer_left": "左转",
			"steer_right": "右转",
			"hazard": "双闪",
		})
	else:
		judge.set_key_labels(settings.key_labels_dict())

func _toggle_signal(dir: int):
	hazard = false
	sig = dir if sig != dir else 0
	judge.set_hazard(false)
	judge.set_signal(sig)
	audio_rig.play_ui("ui_hover")

func _toggle_hazard():
	hazard = not hazard
	if hazard:
		sig = 0
		judge.set_signal(0)
	judge.set_hazard(hazard)
	audio_rig.play_ui("ui_confirm" if hazard else "ui_back")

func _toggle_camera():
	prev_mode = mode
	actual = 0 if mode == 1 else 1
	transition = 0.24
	orbit = 0.0
	rise = 0.0
	follow_yaw = car.heading()

func _toggle_pause_from_touch():
	if play_mode != PlayMode.MENU and ui.screen == AppUIScript.Screen.NONE:
		_pause_drive()
		ui.show_screen(AppUIScript.Screen.PAUSE)

func _toggle_fullscreen():
	if OS.has_feature("web"):
		JavaScriptBridge.eval("document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen().catch(function(){})", true)
		return
	var win := get_window()
	win.mode = Window.MODE_FULLSCREEN if win.mode == Window.MODE_WINDOWED else Window.MODE_WINDOWED

# Helper method kept for legacy lab scripts compatibility
func warn(message: String):
	judge.last_feedback = "× " + message
	judge.last_feedback_ok = false
	judge.last_feedback_t = judge.sim_t
	ui.show_toast(judge.last_feedback, false, 3.0)
