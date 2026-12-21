extends SceneTree
## Laneform V5 Deep Regression Suite:
## - Hardened deceleration exploit guards (in-zone accel, exit re-accel, low-speed zero-brake)
## - Lane divider hysteresis, forward-only 45 km/h, standard-exam simple-mode isolation
## - Smoothness telemetry & weak-spot recommendation engine
## - Living traffic signal compliance, car-following headway & exam-safe collision isolation
## - 60 Hz Web physics & full-route autopilot parity verification

const JudgeScript = preload("res://exam/judge.gd")
const SettingsScript = preload("res://core/settings.gd")
const TrafficScript = preload("res://core/traffic.gd")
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
	_test_decel_exploits_and_guards()
	_test_mastery_and_weak_spots()
	_test_living_traffic()
	await _test_60hz_web_parity()
	print("V5_SUITE_SUMMARY: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _test_decel_exploits_and_guards():
	var dt := 1.0 / 60.0

	# 1) In-zone acceleration exploit: enter at 25 km/h, accelerate to 48 km/h inside zone, brake to 29 km/h -> MUST FAIL!
	var j1 = JudgeScript.new()
	j1.reset(true, false, false)
	# Approach before zone at 25 km/h (6.94 m/s)
	for i in 60:
		j1.step(dt, 450.0, Vector3(380.0 + i * 0.2, 0, 38.0), 0.0, 25.0 / 3.6, 6.83, 1, 0.0, false, false, 2, "", 0.0)
	# Enter bus stop zone [394.27..429.27] at 25 km/h
	j1.step(dt, 510.0, Vector3(395.0, 0, 38.0), 0.0, 25.0 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	# Floor gas inside zone to 48 km/h
	j1.step(dt, 520.0, Vector3(408.0, 0, 38.0), 0.0, 48.0 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	# Brake back to 29 km/h (still faster than 25 km/h entry!)
	j1.step(dt, 530.0, Vector3(425.0, 0, 38.0), 0.0, 29.0 / 3.6, 6.83, 1, 0.45, true, true, 2, "", 0.0)
	# Cross bus stop sign x=429.27
	j1.step(dt, 535.0, Vector3(430.5, 0, 38.0), 0.0, 29.0 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	check("decel_blocks_inzone_accel_exploit", j1.states["R11_BUS_STOP"] == "failed", "got " + str(j1.states["R11_BUS_STOP"]))

	# 2) Exit re-acceleration exploit: enter at 42 km/h, slam brake to 24 km/h, floor back to 46 km/h across line -> MUST FAIL!
	var j2 = JudgeScript.new()
	j2.reset(true, false, false)
	for i in 40:
		j2.step(dt, 450.0, Vector3(380.0 + i * 0.3, 0, 38.0), 0.0, 42.0 / 3.6, 6.83, 1, 0.0, false, false, 2, "", 0.0)
	j2.step(dt, 510.0, Vector3(396.0, 0, 38.0), 0.0, 42.0 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	j2.step(dt, 520.0, Vector3(410.0, 0, 38.0), 0.0, 24.0 / 3.6, 6.83, 1, 0.55, true, true, 2, "", 0.0)
	j2.step(dt, 530.0, Vector3(428.0, 0, 38.0), 0.0, 46.0 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	j2.step(dt, 535.0, Vector3(430.5, 0, 38.0), 0.0, 46.0 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	check("decel_blocks_exit_reaccel_exploit", j2.states["R11_BUS_STOP"] == "failed", "got " + str(j2.states["R11_BUS_STOP"]))

	# 3) Low-speed creep with ZERO brake tap -> MUST FAIL!
	var j3 = JudgeScript.new()
	j3.reset(true, false, false)
	for i in 30:
		j3.step(dt, 450.0, Vector3(385.0 + i * 0.1, 0, 38.0), 0.0, 7.5 / 3.6, 6.83, 1, 0.0, false, false, 2, "", 0.0)
	j3.step(dt, 510.0, Vector3(400.0, 0, 38.0), 0.0, 7.5 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	j3.step(dt, 535.0, Vector3(430.5, 0, 38.0), 0.0, 7.5 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	check("decel_low_speed_requires_brake", j3.states["R11_BUS_STOP"] == "failed", "got " + str(j3.states["R11_BUS_STOP"]))

	# 4) Low-speed creep WITH genuine brake tap + L/R look -> MUST PASS!
	var j4 = JudgeScript.new()
	j4.reset(true, false, false)
	for i in 30:
		j4.step(dt, 450.0, Vector3(385.0 + i * 0.1, 0, 38.0), 0.0, 8.5 / 3.6, 6.83, 1, 0.0, false, false, 2, "", 0.0)
	j4.step(dt, 510.0, Vector3(400.0, 0, 38.0), 0.0, 8.5 / 3.6, 6.83, 1, 0.25, true, true, 2, "", 0.0)
	j4.step(dt, 520.0, Vector3(415.0, 0, 38.0), 0.0, 6.0 / 3.6, 6.83, 1, 0.25, true, true, 2, "", 0.0)
	j4.step(dt, 535.0, Vector3(430.5, 0, 38.0), 0.0, 6.5 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	check("decel_low_speed_with_brake_passes", j4.states["R11_BUS_STOP"] == "passed", "got " + str(j4.states["R11_BUS_STOP"]))

	# 5) Honest normal slowdown (42 -> 25 km/h, cross at 26 km/h) -> MUST PASS!
	var j5 = JudgeScript.new()
	j5.reset(true, false, false)
	for i in 40:
		j5.step(dt, 450.0, Vector3(380.0 + i * 0.3, 0, 38.0), 0.0, 42.0 / 3.6, 6.83, 1, 0.0, false, false, 2, "", 0.0)
	j5.step(dt, 510.0, Vector3(396.0, 0, 38.0), 0.0, 42.0 / 3.6, 6.83, 1, 0.30, true, true, 2, "", 0.0)
	j5.step(dt, 525.0, Vector3(418.0, 0, 38.0), 0.0, 25.0 / 3.6, 6.83, 1, 0.25, true, true, 2, "", 0.0)
	j5.step(dt, 535.0, Vector3(430.5, 0, 38.0), 0.0, 26.0 / 3.6, 6.83, 1, 0.0, true, true, 2, "", 0.0)
	check("decel_honest_slowdown_passes", j5.states["R11_BUS_STOP"] == "passed", "got " + str(j5.states["R11_BUS_STOP"]))

	# 6) Lane divider hysteresis avoids jitter false lane-change failure near d=5.06 m
	var jh = JudgeScript.new()
	jh.reset(true, false, false)
	jh.step(dt, 600.0, Vector3(500.0, 0, 32.0), 0.0, 10.0, 5.20, 1, 0.0, false, false, 2, "", 0.0)
	jh.step(dt, 601.0, Vector3(502.0, 0, 32.0), 0.0, 10.0, 5.01, 1, 0.0, false, false, 2, "", 0.0)
	jh.step(dt, 602.0, Vector3(504.0, 0, 32.0), 0.0, 10.0, 5.10, 1, 0.0, false, false, 2, "", 0.0)
	check("lane_hysteresis_no_jitter", jh.states["R10_LANE_CHANGE"] != "failed", "got " + str(jh.states["R10_LANE_CHANGE"]))

	# 7) 45 km/h hold rejects reverse gear
	var jr = JudgeScript.new()
	jr.reset(false, false, false)
	for i in 360:
		jr.step(dt, 500.0, Vector3(500.0, 0, 32.0), 0.0, -48.0 / 3.6, 6.83, -1, 0.0, false, false, 2, "", 0.0)
	check("hold45_rejects_reverse", not jr.hold45_passed and jr.hold45_streak == 0.0)

	# 8) Simple mode can NEVER weaken Standard Exam
	var jiso = JudgeScript.new()
	jiso.reset(true, false, false)
	jiso.set_relaxed_look(true)
	check("standard_exam_blocks_simple_mode", not jiso.relaxed_look)

	# 9) Smoothness score detects harsh panic braking
	var jsm = JudgeScript.new()
	jsm.reset(false, false, false)
	jsm.step(dt, 400.0, Vector3(300.0, 0, 35.0), 0.0, 14.0, 6.83, 1, 0.0, false, false, 2, "", 0.0)
	jsm.step(dt, 401.0, Vector3(300.2, 0, 35.0), 0.0, 13.7, 6.83, 1, 1.0, false, false, 2, "", 0.0)
	check("smoothness_detects_harsh_brake", jsm.smoothness_score() < 100 and jsm.harsh_brake_count >= 1, "sm=" + str(jsm.smoothness_score()))

func _test_mastery_and_weak_spots():
	var s = SettingsScript.new()
	var sp := "user://__v5_test_settings.json"
	var pp := "user://__v5_test_progress.json"
	s.load_all(sp, pp)
	var segs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://exam/segments.json"))["segments"]
	s.record_segment("S01_START", true, 12.5, 100, -1.0, 96)
	s.record_exam(80, false, true, [{"ok": false, "segment_id": "S07_STRAIGHT"}], 0.18, 92)
	check("assisted_exam_does_not_pollute_standard_best", int(s.progress["best_exam_score"]) == -1 and float(s.progress["best_pull_cm"]) < 0.0)
	check("weak_spot_recommends_failed_segment", str(s.get_recommended_segment(segs)["id"]) == "S07_STRAIGHT")
	s.record_exam(100, true, false, [], 0.18, 95)
	check("personal_best_pull_cm_recorded", absf(float(s.progress["best_pull_cm"]) - 18.0) < 0.2 and int(s.progress["best_exam_score"]) == 100)
	s.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sp))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pp))

func _test_living_traffic():
	var guide = GuideScript.new()
	var tr = TrafficScript.new()
	root.add_child(tr)
	tr.setup(guide)
	tr.set_mode(2)
	tr.set_exam_safe(false)
	# Position outbound car right before signalized stop line x=1131 with RED light (phase=0)
	var c0: Dictionary = tr.cars[11]
	c0["dir"] = 1
	c0["x"] = 1105.0
	c0["d"] = 6.83
	c0["speed"] = 12.0
	for i in 180:
		tr.step(1.0 / 30.0, Vector3(100.0, 0, 255.0), 0, 0.0)
	check("traffic_stops_at_red_signal", float(c0["x"]) <= 1131.0 and float(c0["speed"]) < 0.5 and bool(c0["braking"]), "x=%.1f v=%.2f" % [c0["x"], c0["speed"]])
	# Green light resumes acceleration!
	for i in 90:
		tr.step(1.0 / 30.0, Vector3(100.0, 0, 255.0), 2, 0.0)
	check("traffic_resumes_on_green", float(c0["speed"]) > 4.0 and float(c0["x"]) > 1131.0, "x=%.1f v=%.2f" % [c0["x"], c0["speed"]])
	# Exam-safe lock strictly disables collision shapes on all traffic cars!
	tr.set_exam_safe(true)
	tr.step(1.0 / 30.0, Vector3(c0["x"] - 20.0, 0, guide.mid(c0["x"]) + 6.83), 2, 10.0)
	var any_solid := false
	for c in tr.cars:
		if int(c["body"].collision_layer) != 0:
			any_solid = true
	check("traffic_exam_safe_zero_collisions", not any_solid)
	tr.queue_free()

func _test_60hz_web_parity():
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

	# Exact WebGL 2.0 60 Hz physics simulation!
	Engine.time_scale = 10.0
	Engine.physics_ticks_per_second = 600
	Engine.max_physics_steps_per_frame = 60
	var dt := 1.0 / 60.0
	var j = JudgeScript.new()
	j.reset(false, true, false)
	var s0: float = guide.at_time(94.0)
	coach.reset(s0)
	car.reset(guide.pose(s0))
	var hold := 3.3
	var hazard := false
	var hit_n := 0
	var max_err := 0.0
	for step_i in 24000:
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
			var tap: float = preload("res://drive.gd")._demo_brake_tap(x, z, d, car.signed_speed)
			if tap > car.braking:
				car.command(0.0, tap, car.steer_target)
			if (clk > 104.0 and clk < 116.0) or (clk > 157.0 and clk < 170.5) or (clk >= 388.0 and clk < 403.0):
				sig = 1
			elif clk < 99.0 or (clk >= 170.5 and clk < 182.0) or (clk > 187.0 and clk < 201.0) or (clk > 293.0 and clk < 304.0) or (clk > 349.0 and clk < 366.0):
				sig = -1
			if coach.terminal and absf(car.signed_speed) < 0.08:
				hazard = true
		var bias := 0.0
		if coach.position < 6.5: bias = -0.58 if hold < 2.2 and hold > 0.6 else 0.0
		elif x >= 103.0 and x <= 118.0 and z > 240.0: bias = -0.55 if x > 110.0 else 0.55
		elif x >= 84.0 and x <= 103.0 and z >= 92.0 and z <= 111.0: bias = -0.55 if z > 101.5 else 0.55
		elif x >= 84.0 and x <= 103.0 and z >= 59.0 and z <= 76.0: bias = -0.55 if z > 67.5 else 0.55
		elif x >= 106.0 and x <= 138.0 and d >= 12.6 and z >= 36.0 and z <= 52.0: bias = -0.62
		elif d > 0.0 and d < 12.6:
			for xl in [429.27, 1131.0, 1326.0]:
				if x >= xl - 28.0 and x <= xl - 1.0: bias = -0.55 if x < xl - 14.5 else 0.55
			if x >= 2140.0 and x <= 2179.0: bias = 0.58
		elif d < 0.0 and x >= 1984.0 and x <= 2011.0: bias = 0.58
		j.set_signal(0 if hazard else sig)
		j.set_hazard(hazard)
		await physics_frame
		if car.contact_type != "": hit_n += 1
		max_err = maxf(max_err, coach.error)
		j.step(dt, coach.position, car.position, car.heading(), car.signed_speed, car.position.z - guide.mid(car.position.x), car.transmission.gear, car.braking, bias < -0.42, bias > 0.42, 2, car.contact_type, car.impulse)
		if j.finished and hazard:
			break
	var fs = j.summary()
	print("WEB_60HZ_AUTO: ", JSON.stringify({"score": fs["score"], "passed_items": fs["passed_items"], "failed_items": fs["failed_items"], "pull_gap_m": fs["pull_gap_m"], "max_err": snappedf(max_err, 0.001), "hits": hit_n}))
	check("web_60hz_full_auto_17_of_17_score_100", fs["score"] == 100 and fs["passed_items"] == 17 and fs["failed_items"] == 0, str(fs["events"]))
	world_node.queue_free()
