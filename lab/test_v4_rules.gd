extends SceneTree
## Comprehensive V4 headless test suite:
## 1) Kemu-3 judge unit & boundary checks (incl. >3.0s strict, 45km/h reset, silent exam no-voice, key labels)
## 2) Settings JSON corruption recovery, validation clamping, rebind conflict/swap, persistence roundtrip
## 3) Full 120 Hz autopilot route run (17/17, 100/100)
## 4) All 9 practice segments spawned cleanly and driven end-to-end by coach autopilot

const JudgeScript = preload("res://exam/judge.gd")
const SettingsScript = preload("res://core/settings.gd")
const GuideScript = preload("res://sim/guide.gd")
const CoachScript = preload("res://sim/coach.gd")
const SedanScript = preload("res://sim/sedan.gd")
const LoaderScript = preload("res://geo/loader.gd")

var passed := 0
var failed := 0

func _initialize():
	call_deferred("run")

func check(name: String, cond: bool, detail: String = ""):
	if cond:
		passed += 1
		print("PASS ", name)
	else:
		failed += 1
		print("FAIL ", name, " | ", detail)

func run():
	_test_settings()
	_test_judge_boundaries()
	await _test_full_route_and_segments()
	print("SUMMARY: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _test_settings():
	var s = SettingsScript.new()
	var sp := "user://__v4_test_settings.json"
	var pp := "user://__v4_test_progress.json"
	s._active_settings_path = sp
	s._active_progress_path = pp
	# 1) Corrupted JSON recovery
	var f := FileAccess.open(sp, FileAccess.WRITE)
	f.store_string("{corrupt json !!!")
	f.close()
	s.load_all(sp, pp)
	check("settings_corrupt_recovery", int(s.data["display"]["width"]) == 1600 and float(s.data["audio"]["master"]) == 0.85)
	# 2) Out-of-range clamping
	f = FileAccess.open(sp, FileAccess.WRITE)
	f.store_string(JSON.stringify({"display":{"width":99999,"quality":99},"audio":{"master":5.0,"voice":-2.0},"driving":{"steer_sensitivity":99.0}}))
	f.close()
	s.load_all(sp, pp)
	check("settings_clamp", int(s.data["display"]["width"]) == 7680 and int(s.data["display"]["quality"]) == 2 and float(s.data["audio"]["master"]) == 1.0 and float(s.data["audio"]["voice"]) == 0.0 and float(s.data["driving"]["steer_sensitivity"]) == 1.6)
	# 3) Key rebind conflict + swap + system key guard
	s.reset_keys()
	check("key_sys_guard", s.find_key_conflict("signal_left", KEY_ESCAPE) == "__SYSTEM__")
	check("key_conflict_detect", s.find_key_conflict("signal_left", KEY_E) == "signal_right")
	check("key_arrow_conflict", s.find_key_conflict("signal_left", KEY_UP) == "throttle")
	var ok_swap: bool = s.rebind_key("signal_left", KEY_E, true)
	check("key_swap", ok_swap and s.get_key("signal_left") == KEY_E and s.get_key("signal_right") == KEY_Q)
	s.save_settings(sp)
	var s2 = SettingsScript.new()
	s2.load_all(sp, pp)
	check("key_persist_roundtrip", s2.get_key("signal_left") == KEY_E and s2.get_key("signal_right") == KEY_Q)
	s.reset_keys()
	check("key_reset_default", s.get_key("signal_left") == KEY_Q and s.get_key("signal_right") == KEY_E)
	s.free()
	s2.free()
	# Clean temp test files
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sp))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pp))

func _test_judge_boundaries():
	# 1) Strict > 3.0 s blinker check (2.95 fail, 3.00 fail, 3.02 pass)
	for pair in [[2.95, false], [3.00, false], [3.02, true]]:
		var j = JudgeScript.new()
		j.reset(false, false, false)
		j.set_signal(-1)
		var dt := 1.0 / 120.0
		var steps := int(round(pair[0] / dt))
		for i in maxi(0, steps - 1):
			j.step(dt, 0.0, Vector3(150, 0, 255.5), -PI * 0.5, 0.0, 225.0, 1, 0.0, true, false, 2, "", 0.0)
		j.step(dt, 4.0, Vector3(148, 0, 250.0), -PI * 0.5 - deg_to_rad(18.0), 2.5, 220.0, 1, 0.0, true, false, 2, "", 0.0)
		var st := str(j.states.get("R04_START_EXIT", ""))
		check("blink_strict_%.2f" % pair[0], st == ("passed" if pair[1] else "failed"), "got " + st + " age=" + str(j.sig_age))

	# 2) Blinker reset on cancel/switch
	var jc = JudgeScript.new()
	jc.reset(false, false, false)
	jc.set_signal(-1)
	for i in 240: jc.step(1.0/120.0, 0.0, Vector3(150,0,255.5), -PI*0.5, 0.0, 225.0, 1, 0.0, true, false, 2, "", 0.0)
	jc.set_signal(0)
	jc.set_signal(-1)
	jc.step(1.0/120.0, 0.0, Vector3(150,0,255.5), -PI*0.5, 0.0, 225.0, 1, 0.0, true, false, 2, "", 0.0)
	check("blink_cancel_resets", jc.sig_age < 0.05)

	# 3) 45 km/h >= 5.0 s streak reset on dip
	var j45 = JudgeScript.new()
	j45.reset(false, false, false)
	for i in 360: j45.step(1.0/120.0, 500.0, Vector3(300,0,40), 0.0, 46.0/3.6, 6.83, 1, 0.0, false, false, 2, "", 0.0)
	j45.step(1.0/120.0, 505.0, Vector3(305,0,40), 0.0, 43.0/3.6, 6.83, 1, 0.0, false, false, 2, "", 0.0)
	check("hold45_resets_on_dip", j45.hold45_streak == 0.0 and not j45.hold45_passed)
	for i in 602: j45.step(1.0/120.0, 510.0, Vector3(310,0,40), 0.0, 46.0/3.6, 6.83, 1, 0.0, false, false, 2, "", 0.0)
	check("hold45_passes_after_5s", j45.hold45_passed)

	# 4) Global 60 km/h & School 30 km/h
	var js = JudgeScript.new()
	js.reset(true, false, false)
	js.step(0.02, 100.0, Vector3(94.55, 0, 180.0), -PI*0.5, 32.0/3.6, 150.0, 1, 0.0, false, false, 2, "", 0.0)
	js.step(0.02, 101.0, Vector3(94.55, 0, 179.0), -PI*0.5, 32.0/3.6, 149.0, 1, 0.0, false, false, 2, "", 0.0)
	check("school30_fail", js.states["R06_SCHOOL_30"] == "failed" and js.failed)

	# 5) Standard Exam keeps no-voice rules strictly silent!
	var je = JudgeScript.new()
	je.reset(true, false, false)
	je.step(0.02, 85.0, Vector3(94.55, 0, 215.0), -PI*0.5, 5.0, 185.0, 1, 0.0, false, false, 2, "", 0.0)
	je.step(0.02, 86.0, Vector3(94.55, 0, 214.0), -PI*0.5, 5.0, 184.0, 1, 0.0, false, false, 2, "", 0.0)
	var ev_e = je.pop_voice_events()
	var silent_school := true
	for e in ev_e:
		if str(e["clip"]) == "school_zone": silent_school = false
	check("exam_no_voice_silent", silent_school)

	var jp = JudgeScript.new()
	jp.reset(false, false, false)
	jp.step(0.02, 85.0, Vector3(94.55, 0, 215.0), -PI*0.5, 5.0, 185.0, 1, 0.0, false, false, 2, "", 0.0)
	jp.step(0.02, 86.0, Vector3(94.55, 0, 214.0), -PI*0.5, 5.0, 184.0, 1, 0.0, false, false, 2, "", 0.0)
	var ev_p = jp.pop_voice_events()
	var spoke_school := false
	for e in ev_p:
		if str(e["clip"]) == "school_zone": spoke_school = true
	check("practice_voice_speaks", spoke_school)

	# 6) Dynamic key labels reflected in judge feedback
	var jk = JudgeScript.new()
	jk.reset(false, false, false)
	jk.set_key_labels({"look_left": "J"})
	jk.set_signal(-1)
	for i in 400: jk.step(1.0/120.0, 0.0, Vector3(150,0,255.5), -PI*0.5, 0.0, 225.0, 1, 0.0, false, false, 2, "", 0.0)
	jk.step(1.0/120.0, 4.0, Vector3(148,0,250.0), -PI*0.5 - deg_to_rad(18.0), 2.5, 220.0, 1, 0.0, false, false, 2, "", 0.0)
	check("dynamic_key_label_in_feedback", jk.last_feedback.find("J") >= 0, jk.last_feedback)

	# 7) Segment scoping never fails unrelated rules
	var raw_seg := FileAccess.get_file_as_string("res://exam/segments.json")
	var segs: Array = JSON.parse_string(raw_seg)["segments"]
	var jseg = JudgeScript.new()
	jseg.configure_segment(segs[6]) # S07_STRAIGHT
	jseg.step(0.02, 1900.0, Vector3(1774.0, 0, -87.0), -0.09, 13.0, 3.28, 1, 0.0, false, false, 2, "", 0.0)
	jseg.step(0.02, 1905.0, Vector3(1776.0, 0, -87.2), -0.09, 13.0, 3.28, 1, 0.0, false, false, 2, "", 0.0)
	jseg.step(0.02, 2040.0, Vector3(1886.0, 0, -97.0), -0.09, 13.0, 3.28, 1, 0.0, false, false, 2, "", 0.0)
	var sum_s = jseg.summary()
	check("segment_scoping_no_unrelated_fail", sum_s["finished"] and sum_s["failed_items"] == 0, str(sum_s))

	# 8) Cumulative minor deductions drop score < 90 -> failed = true immediately
	var jcum = JudgeScript.new()
	jcum.reset(true, false, false)
	jcum.set_signal(-1)
	for i in 400: jcum.step(1.0/120.0, 0.0, Vector3(150,0,255.5), -PI*0.5, 0.0, 225.0, 1, 0.0, false, false, 2, "", 0.0)
	jcum.step(1.0/120.0, 4.0, Vector3(148,0,250.0), -PI*0.5 - deg_to_rad(18.0), 2.5, 220.0, 1, 0.0, false, false, 2, "", 0.0)
	check("minor_deduct_updates_failed", jcum.score == 80 and jcum.failed, "score=" + str(jcum.score) + " failed=" + str(jcum.failed))

static func _demo_blink(t: float) -> int:
	if (t > 104.0 and t < 116.0) or (t > 157.0 and t < 170.5) or (t >= 388.0 and t < 403.0): return 1
	if t < 99.0 or (t >= 170.5 and t < 182.0) or (t > 187.0 and t < 201.0) or (t > 293.0 and t < 304.0) or (t > 349.0 and t < 366.0): return -1
	return 0

static func _demo_tap(x: float, z: float, d: float, v: float) -> float:
	if v < 1.6: return 0.0
	if x >= 105.0 and x <= 118.0 and z > 240.0: return 0.16
	if x >= 84.0 and x <= 103.0 and z >= 95.0 and z <= 110.0: return 0.16
	if x >= 84.0 and x <= 103.0 and z >= 62.0 and z <= 75.0: return 0.16
	if d > 0.0 and d < 12.6:
		for xl in [429.27, 1131.0, 1326.0]:
			if x >= xl - 25.0 and x <= xl - 8.0: return 0.18
	return 0.0

static func _demo_look(x: float, z: float, d: float, s_pos: float, hold: float) -> float:
	if s_pos < 6.5: return -0.58 if hold < 2.2 and hold > 0.6 else 0.0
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

func _test_full_route_and_segments():
	var world_node := Node3D.new()
	root.add_child(world_node)
	var loader = LoaderScript.new()
	loader.skip_visual = true
	world_node.add_child(loader)
	loader.build()
	var guide = GuideScript.new()
	var coach = CoachScript.new(guide)
	var car = SedanScript.new()
	world_node.add_child(car)
	await physics_frame

	# Full route 120 Hz autopilot (exact 1/120s step, accelerated wall-clock via time_scale)
	Engine.time_scale = 10.0
	Engine.physics_ticks_per_second = 1200
	Engine.max_physics_steps_per_frame = 120
	var j = JudgeScript.new()
	j.reset(false, true, false)
	var s0: float = guide.at_time(94.0)
	coach.reset(s0)
	car.reset(guide.pose(s0))
	var hold := 3.3
	var hazard := false
	var dt := 1.0 / 120.0
	var max_err := 0.0
	var hit_n := 0
	for step_i in 45000:
		var clk: float = coach.sense(car)
		var x: float = car.position.x
		var z: float = car.position.z
		var d: float = z - guide.mid(x)
		var sig := 0
		if hold > 0.0:
			hold = maxf(0.0, hold - dt)
			sig = -1
			car.command(0.0, 0.38, 0.0)
		else:
			coach.pilot(car, dt)
			var tap := _demo_tap(x, z, d, car.signed_speed)
			if tap > car.braking:
				car.command(0.0, tap, car.steer_target)
			sig = _demo_blink(clk)
			if coach.terminal and absf(car.signed_speed) < 0.08:
				hazard = true
		var bias := _demo_look(x, z, d, coach.position, hold)
		j.set_signal(0 if hazard else sig)
		j.set_hazard(hazard)
		await physics_frame
		if car.contact_type != "": hit_n += 1
		max_err = maxf(max_err, coach.error)
		j.step(dt, coach.position, car.position, car.heading(), car.signed_speed, car.position.z - guide.mid(car.position.x), car.transmission.gear, car.braking, bias < -0.42, bias > 0.42, 2, car.contact_type, car.impulse)
		if j.finished and hazard:
			break
	var fs = j.summary()
	print("FULL_AUTO: ", JSON.stringify({"score": fs["score"], "passed_items": fs["passed_items"], "failed_items": fs["failed_items"], "pull_gap_m": fs["pull_gap_m"], "max_err": snappedf(max_err, 0.001), "hits": hit_n}))
	check("full_auto_17_of_17_score_100", fs["score"] == 100 and fs["passed_items"] == 17 and fs["failed_items"] == 0, str(fs["events"]))

	# Verify ALL 9 segments initialize cleanly & complete under autopilot!
	var segs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://exam/segments.json"))["segments"]
	for seg in segs:
		var sid := str(seg["id"])
		var js = JudgeScript.new()
		js.configure_segment(seg)
		js.demo_mode = true
		var st_t := float(seg["demo_t"])
		var ss: float = guide.at_time(st_t)
		coach.reset(ss)
		car.reset(guide.pose(ss))
		hold = 3.3 if st_t <= 94.5 else 0.0
		hazard = false
		await physics_frame
		for i in 12000:
			var clk: float = coach.sense(car)
			var x: float = car.position.x
			var z: float = car.position.z
			var d: float = z - guide.mid(x)
			var sig := 0
			if hold > 0.0:
				hold = maxf(0.0, hold - dt)
				sig = -1
				car.command(0.0, 0.38, 0.0)
			else:
				coach.pilot(car, dt)
				var tap := _demo_tap(x, z, d, car.signed_speed)
				if tap > car.braking:
					car.command(0.0, tap, car.steer_target)
				sig = _demo_blink(clk)
				if coach.terminal and absf(car.signed_speed) < 0.08:
					hazard = true
			var bias := _demo_look(x, z, d, coach.position, hold)
			js.set_signal(0 if hazard else sig)
			js.set_hazard(hazard)
			await physics_frame
			js.step(dt, coach.position, car.position, car.heading(), car.signed_speed, car.position.z - guide.mid(car.position.x), car.transmission.gear, car.braking, bias < -0.42, bias > 0.42, 2, car.contact_type, car.impulse)
			if js.finished:
				break
		var ssum = js.summary()
		check("segment_" + sid + "_completes", ssum["finished"], "failed_items=%d score=%d" % [ssum["failed_items"], ssum["score"]])
		# Note: some mid-route segments spawn <3s before a turn in demo? Check and print!
		print("  SEG %s -> passed=%s score=%d passed_n=%d failed_n=%d t=%.1fs" % [sid, ssum["passed"], ssum["score"], ssum["passed_items"], ssum["failed_items"], ssum["segment_elapsed_s"]])
		if not ssum["passed"]:
			for ev in ssum["events"]:
				if not ev["ok"]:
					print("    EVENT ", ev)
	world_node.queue_free()
