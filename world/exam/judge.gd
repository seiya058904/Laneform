extends RefCounted
## Pure simulation-time Kemu-3 rule judge. Independent of render FPS and camera mode.
## Driven solely by physics state (120 Hz) and structured rules.json.
const RULE_PATH := "res://exam/rules.json"

var config: Dictionary = {}
var by_id: Dictionary = {}
var active := false
var exam_mode := false # true = 模拟考试 (minimal hints), false = 练习模式 (full coaching)
var assisted_exam := false # true = 辅助考试 (explicitly labeled, never counts as standard exam)
var segment_id := ""
var segment_name := ""
var segment_rules: Array = [] # Empty = full route
var segment_end: Dictionary = {}
var segment_elapsed_s := 0.0
var segment_passed := false

var key_labels := {
	"signal_left": "Q",
	"signal_right": "E",
	"look_left": "Z",
	"look_right": "C",
	"hazard": "F",
	"brake": "S",
	"throttle": "W",
	"handbrake": "Space",
}

var voice_events: Array = [] # {clip, text, prio, cooldown, interrupt}
var _spoken_zones: Dictionary = {}
var _cur_pos := Vector3.ZERO
var _cur_yaw := 0.0
var _cur_d := 0.0
var _cur_speed := 0.0
var _cur_s := 0.0
var _cur_phase := 2
var _pull_gap_ok_pending_hazard := false

const RULE_TO_SEGMENT := {
	"R03_SPEED_45_5S": "S07_STRAIGHT",
	"R04_START_EXIT": "S01_START",
	"R05_CAMPUS_RIGHT": "S02_CAMPUS_TURN",
	"R06_SCHOOL_30": "S03_SCHOOL_WALK",
	"R07_CAMPUS_WALK": "S03_SCHOOL_WALK",
	"R08_GATE_RIGHT": "S04_GATE_MERGE",
	"R09_MAIN_MERGE": "S04_GATE_MERGE",
	"R10_LANE_CHANGE": "S05_LANE_BUS",
	"R11_BUS_STOP": "S05_LANE_BUS",
	"R12_SIGNAL_CROSS": "S06_CROSSINGS",
	"R13_SECOND_CROSS": "S06_CROSSINGS",
	"R14_STRAIGHT_100M": "S07_STRAIGHT",
	"R15_UTURN": "S08_UTURN",
	"R16_PULLOVER": "S09_PULLOVER",
	"R17_AFTER_PARK": "S09_PULLOVER",
}

var score := 100
var pass_score := 90
var failed := false
var finished := false
var events: Array = [] # {t, id, severity, msg}
var states: Dictionary = {} # id -> "pending"|"active"|"passed"|"failed"
var last_feedback := ""
var last_feedback_t := -100.0
var last_feedback_ok := true

# Internal deterministic tracking
var sim_t := 0.0
var sig_dir := 0
var sig_start_t := -100.0
var sig_age := 0.0
var hazard_on := false
var prev_x := 0.0
var prev_z := 0.0
var prev_d := 0.0
var prev_yaw := 0.0
var prev_speed := 0.0
var prev_lane := 0
var has_prev := false
var prev_outbound := true

# Look / brake rolling timestamps (sim time)
var last_look_l := -100.0
var last_look_r := -100.0
var last_brake_t := -100.0

# Speed 45 km/h >= 5 s streak
var hold45_streak := 0.0
var hold45_best := 0.0
var hold45_passed := false

# Per-zone approach windows: id -> {entered, entry_speed, min_speed, braked, max_decel, look_l, look_r, stop_timer}
var win: Dictionary = {}

# Straight-line driving
var straight_active := false
var straight_start_d := 0.0
var straight_max_err := 0.0
var straight_lane := 0

# U-turn
var uturn_entry_checked := false
var uturn_entry_ok := false
var uturn_waiting_exit := false

# Pull-over
var pull_prompted := false
var pull_prompt_t := -100.0
var pull_early_sig_flagged := false
var pull_lane_changed := false
var pull_stopped := false
var pull_moved_after_prompt := false
var pull_gap := -1.0
var pull_result_msg := ""
var after_park_timer := 0.0

# Wrong-way / anti-cheat guards
var wrong_way_timer := 0.0
var collision_cooldown := -100.0
var speed60_cooldown := -100.0
var school30_cooldown := -100.0

# Active callout for HUD (distinct for exam vs practice)
var callout := ""
var callout_t := -100.0
var active_task := ""
var active_dist_m := -1.0

# Demo observation hook (set true only by verified autopilot events)
var demo_mode := false
# Simple mode (practice & assisted exam ONLY; strictly forced false in standard exam!)
var relaxed_look := false

# Hardened pre-zone rolling speed reference (prevents accelerate-inside-zone exploit)
var _pre_zone_speed := 0.0
# Informational driving smoothness / comfort index (0..100, never alters official exam score)
var smoothness_penalty := 0.0
var harsh_brake_count := 0
var harsh_steer_count := 0
var _prev_ax := 0.0
var _harsh_brk_cd := -10.0
var _harsh_lat_cd := -10.0
var _drive_active_t := 0.0

func set_relaxed_look(on: bool):
	relaxed_look = on and (not exam_mode or assisted_exam)

func _look_ok(wl: bool, wr: bool, need_l: bool, need_r: bool) -> bool:
	if relaxed_look:
		return true
	return (not need_l or wl) and (not need_r or wr)

func _init(rules_path: String = RULE_PATH):
	var raw = FileAccess.get_file_as_string(rules_path)
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		config = parsed
		pass_score = int(config.get("pass_score", 90))
		for it in config.get("items", []):
			by_id[it["id"]] = it
	reset(false, false)

func reset(is_exam: bool, is_demo: bool = false, is_assisted: bool = false):
	active = true
	exam_mode = is_exam
	assisted_exam = is_exam and is_assisted
	if exam_mode and not assisted_exam:
		relaxed_look = false
	demo_mode = is_demo
	segment_id = ""
	segment_name = ""
	segment_rules.clear()
	segment_end.clear()
	segment_elapsed_s = 0.0
	segment_passed = false
	voice_events.clear()
	_spoken_zones.clear()
	_pull_gap_ok_pending_hazard = false
	score = 100
	failed = false
	finished = false
	events.clear()
	states.clear()
	for id in by_id.keys():
		states[id] = "pending"
	sim_t = 0.0
	sig_dir = 0
	sig_start_t = -100.0
	sig_age = 0.0
	hazard_on = false
	has_prev = false
	last_look_l = -100.0
	last_look_r = -100.0
	last_brake_t = -100.0
	hold45_streak = 0.0
	hold45_best = 0.0
	hold45_passed = false
	win.clear()
	straight_active = false
	straight_start_d = 0.0
	straight_max_err = 0.0
	straight_lane = 0
	uturn_entry_checked = false
	uturn_entry_ok = false
	uturn_waiting_exit = false
	pull_prompted = false
	pull_prompt_t = -100.0
	pull_early_sig_flagged = false
	pull_lane_changed = false
	pull_stopped = false
	pull_moved_after_prompt = false
	pull_gap = -1.0
	pull_result_msg = ""
	after_park_timer = 0.0
	wrong_way_timer = 0.0
	collision_cooldown = -100.0
	speed60_cooldown = -100.0
	school30_cooldown = -100.0
	last_feedback = ""
	last_feedback_t = -100.0
	last_feedback_ok = true
	callout = ""
	callout_t = -100.0
	active_task = "准备起步"
	active_dist_m = -1.0
	_pre_zone_speed = 0.0
	smoothness_penalty = 0.0
	harsh_brake_count = 0
	harsh_steer_count = 0
	_prev_ax = 0.0
	_harsh_brk_cd = -10.0
	_harsh_lat_cd = -10.0
	_drive_active_t = 0.0

func configure_segment(seg: Dictionary):
	reset(false, false, false)
	segment_id = str(seg.get("id", ""))
	segment_name = str(seg.get("name", ""))
	segment_rules = seg.get("rules", []).duplicate()
	segment_end = seg.get("end", {}).duplicate()
	segment_elapsed_s = 0.0
	segment_passed = false
	active_task = segment_name

func is_segment_mode() -> bool:
	return segment_id != ""

func _rule_enabled(id: String) -> bool:
	if segment_id == "":
		return true
	if id in ["R01_SPEED_60", "R02_COLLISION"]:
		return true
	return id in segment_rules

func set_key_labels(labels: Dictionary):
	for k in labels.keys():
		key_labels[k] = str(labels[k])

func pop_voice_events() -> Array:
	if voice_events.is_empty():
		return []
	var out := voice_events.duplicate()
	voice_events.clear()
	return out

func _emit_voice(zone_key: String, clip: String, text: String, prio: int = 1, cooldown: float = 12.0, interrupt: bool = false):
	if zone_key != "" and _spoken_zones.has(zone_key):
		return
	if zone_key != "":
		_spoken_zones[zone_key] = true
	voice_events.append({
		"clip": clip,
		"text": text,
		"prio": prio,
		"cooldown": cooldown,
		"interrupt": interrupt,
	})

func _k(action: String) -> String:
	return str(key_labels.get(action, action))

func set_signal(new_dir: int):
	# new_dir: -1 left, 0 off, 1 right. Canceling or switching strictly resets timer!
	if new_dir == sig_dir:
		return
	sig_dir = new_dir
	if sig_dir != 0:
		sig_start_t = sim_t
		sig_age = 0.0
	else:
		sig_start_t = -100.0
		sig_age = 0.0

func set_hazard(on: bool):
	hazard_on = on

func mark_look(dir: int):
	# dir: -1 left, 1 right
	if dir < 0:
		last_look_l = sim_t
	elif dir > 0:
		last_look_r = sim_t

func _rule_val(id: String, key: String, fallback):
	if by_id.has(id) and by_id[id].has("thresholds") and by_id[id]["thresholds"].has(key):
		return by_id[id]["thresholds"][key]
	return fallback

func _record(id: String, ok: bool, msg: String, deduct: int = 0, is_fatal: bool = false, expected: String = "", actual: String = ""):
	if not _rule_enabled(id):
		return
	if not ok and states.get(id, "") == "failed" and id in ["R04_START_EXIT","R05_CAMPUS_RIGHT","R07_CAMPUS_WALK","R08_GATE_RIGHT","R09_MAIN_MERGE","R11_BUS_STOP","R12_SIGNAL_CROSS","R13_SECOND_CROSS","R14_STRAIGHT_100M","R15_UTURN","R16_PULLOVER","R17_AFTER_PARK"]:
		return
	var seg_ref := str(RULE_TO_SEGMENT.get(id, ""))
	if ok:
		if states.get(id, "") == "passed":
			return
		states[id] = "passed"
		events.append({
			"t": snappedf(sim_t, 0.01), "id": id, "ok": true, "deduct": 0, "msg": msg,
			"expected": expected, "actual": actual, "segment_id": seg_ref,
			"x": snappedf(_cur_pos.x, 0.1), "z": snappedf(_cur_pos.z, 0.1),
		})
		last_feedback = "✓ " + msg
		last_feedback_ok = true
		last_feedback_t = sim_t
		if not demo_mode and id in ["R14_STRAIGHT_100M"]:
			_emit_voice("", "straight_ok", "直线行驶完成，表现不错。", 1, 8.0, false)
		elif not demo_mode and id == "R03_SPEED_45_5S":
			_emit_voice("", "speed45_ok", "已完成 45 km/h 保持 5 秒训练。", 1, 10.0, false)
	else:
		states[id] = "failed"
		var d_val = deduct if deduct > 0 else int(by_id.get(id, {}).get("deduction", 100))
		score = maxi(0, score - d_val)
		if is_fatal or d_val >= 100 or score < pass_score:
			failed = true
		events.append({
			"t": snappedf(sim_t, 0.01), "id": id, "ok": false, "deduct": d_val, "msg": msg,
			"expected": expected, "actual": actual, "segment_id": seg_ref,
			"x": snappedf(_cur_pos.x, 0.1), "z": snappedf(_cur_pos.z, 0.1),
		})
		last_feedback = "× " + msg + (" (-%d)" % d_val if d_val > 0 else "")
		last_feedback_ok = false
		last_feedback_t = sim_t
		if not demo_mode and not finished:
			if id == "R01_SPEED_60":
				_emit_voice("", "err_speed60", msg, 0, 5.0, true)
			elif id == "R06_SCHOOL_30":
				_emit_voice("", "err_speed30", msg, 0, 5.0, true)
			elif id == "R02_COLLISION":
				_emit_voice("", "err_collision", msg, 0, 4.0, true)
			elif id == "R14_STRAIGHT_100M":
				_emit_voice("", "err_straight", msg, 0, 5.0, true)
			elif msg.find("闯红灯") >= 0:
				_emit_voice("", "err_signal", msg, 0, 5.0, true)
			elif msg.find("转向灯") >= 0 or msg.find("右灯") >= 0 or msg.find("左灯") >= 0:
				_emit_voice("", "err_blink", msg, 0, 4.0, false)
			elif msg.find("减速") >= 0 or msg.find("刹车") >= 0:
				_emit_voice("", "err_brake", msg, 0, 4.0, false)
			elif msg.find("观察") >= 0:
				_emit_voice("", "err_look", msg, 0, 4.0, false)

func _voice(msg: String, clip: String = "", prio: int = 1):
	callout = msg
	callout_t = sim_t
	if clip != "":
		_emit_voice("callout_" + clip, clip, msg, prio, 10.0, false)

func _ensure_win(id: String, speed: float) -> Dictionary:
	if not win.has(id):
		# Lock reference speed at zone entry (allowing slight pre-entry braking carryover up to +2.2 m/s,
		# but strictly preventing inside-zone acceleration from inflating peak_speed!)
		var ref_s := maxf(speed, minf(_pre_zone_speed, speed + 2.2))
		win[id] = {
			"entered": true,
			"entry_speed": speed,
			"ref_speed": ref_s,
			"peak_speed": ref_s,
			"min_speed": speed,
			"last_speed": speed,
			"max_drop_frac": 0.0,
			"braked": false,
			"max_decel": 0.0,
			"look_l": false,
			"look_r": false,
			"stop_timer": 0.0,
			"blink_ok": false,
			"blink_seen_dir": 0,
			"blink_max_age": 0.0,
			"done": false,
		}
	return win[id]

func _update_approach(id: String, speed: float, decel: float, braking: bool, look_l_now: bool, look_r_now: bool, dt: float) -> Dictionary:
	var w = _ensure_win(id, speed)
	if w["done"]:
		return w
	w["last_speed"] = speed
	w["min_speed"] = minf(float(w["min_speed"]), speed)
	# Strictly measure speed drop against locked entry ref_speed (never inflated by in-zone acceleration!)
	var ref_s: float = float(w.get("ref_speed", w["entry_speed"]))
	if ref_s > 0.5:
		w["max_drop_frac"] = maxf(float(w["max_drop_frac"]), clampf((ref_s - speed) / ref_s, 0.0, 1.0))
	w["max_decel"] = maxf(float(w["max_decel"]), decel)
	if braking and (decel >= 0.25 or ref_s - speed >= 0.20 or speed <= 3.0):
		w["braked"] = true
	if look_l_now:
		w["look_l"] = true
	if look_r_now:
		w["look_r"] = true
	if sig_dir != 0:
		if sig_dir == w["blink_seen_dir"]:
			w["blink_max_age"] = maxf(w["blink_max_age"], sig_age)
		else:
			w["blink_seen_dir"] = sig_dir
			w["blink_max_age"] = sig_age
	return w

func _check_brake_pass(id: String, w: Dictionary) -> bool:
	var ref_s: float = float(w.get("ref_speed", w.get("entry_speed", 0.0)))
	var min_s: float = float(w.get("min_speed", ref_s))
	var exit_s: float = float(w.get("last_speed", min_s))
	var did_brake: bool = bool(w.get("braked", false))
	# Even at low creeping speed (<= 10.8 km/h), require a genuine brake pedal tap so brake lights show!
	if ref_s <= 3.0:
		return did_brake and exit_s <= 3.1
	var min_frac: float = float(_rule_val(id, "min_drop_frac", 0.35))
	var max_frac: float = float(w.get("max_drop_frac", 0.0))
	# Prevent exit re-acceleration gaming (braking briefly then flooring back above entry speed across the line!)
	var exit_safe: bool = exit_s <= maxf(ref_s * 0.94, 4.2)
	return did_brake and exit_safe and (max_frac >= min_frac or min_s <= 3.5)

func _check_blink_strict(req_dir: int, min_gt_s: float = 3.0) -> bool:
	return sig_dir == req_dir and sig_age > min_gt_s

func lane_of(d: float) -> int:
	# 1 = innermost (leftmost), 2 = middle, 3 = rightmost; 0 = outside main carriageway
	if absf(d) < 1.55 or absf(d) > 12.6:
		return 0
	return clampi(1 + floori((absf(d) - 1.51) / 3.55), 1, 3)

func lane_of_stable(d: float, prev_l: int) -> int:
	# ±0.14 m hysteresis around painted lane dividers (5.06 m / 8.61 m) avoids jitter false-fails
	var raw := lane_of(d)
	if raw == prev_l or prev_l <= 0 or raw <= 0:
		return raw
	var ad := absf(d)
	var div := 5.06 if (mini(raw, prev_l) == 1) else 8.61
	if absf(ad - div) < 0.14:
		return prev_l
	return raw

func smoothness_score() -> int:
	return clampi(roundi(100.0 - smoothness_penalty), 0, 100)

func step(dt: float, s_pos: float, pos: Vector3, yaw: float, speed_signed: float, d: float, gear: int, braking_val: float, look_l_now: bool, look_r_now: bool, signal_phase: int, contact_type: String, contact_impulse: float):
	if not active or dt <= 0.0:
		return
	if finished:
		# Still allow post-park hazard light completion!
		sim_t += dt
		if states.get("R17_AFTER_PARK", "") == "pending" and hazard_on and absf(speed_signed) < 0.08 and _rule_enabled("R17_AFTER_PARK"):
			_record("R17_AFTER_PARK", true, "已完成靠边停车与双闪收尾")
			if is_segment_mode():
				segment_passed = not failed and score >= pass_score
		return

	sim_t += dt
	if is_segment_mode():
		segment_elapsed_s += dt
	var speed := absf(speed_signed)
	var kph := speed * 3.6
	var x := pos.x
	var z := pos.z
	_cur_pos = pos
	_cur_yaw = yaw
	_cur_d = d
	_cur_speed = speed
	_cur_s = s_pos
	_cur_phase = signal_phase
	var cur_lane := lane_of_stable(d, prev_lane) if has_prev else lane_of(d)
	var braking := braking_val > 0.08
	var decel := (prev_speed - speed) / dt if has_prev else 0.0
	var outbound := cos(yaw) >= -0.25 if (x > 135.0 and z < 55.0) else true

	# Update rolling pre-zone reference speed (slowly tracks cruise speed before braking into zones)
	if not has_prev:
		_pre_zone_speed = speed
	elif speed > _pre_zone_speed:
		_pre_zone_speed = lerpf(_pre_zone_speed, speed, 1.0 - exp(-dt * 2.2))
	else:
		_pre_zone_speed = lerpf(_pre_zone_speed, speed, 1.0 - exp(-dt * 0.55))

	# Track informational smoothness / comfort score (harsh braking & lateral jolt)
	if has_prev and speed > 1.2:
		_drive_active_t += dt
		var ax_now := (speed - prev_speed) / dt
		var dyaw := wrapf(yaw - prev_yaw, -PI, PI) / dt
		var lat_acc := absf(speed * dyaw)
		if ax_now < -5.8 and sim_t > _harsh_brk_cd:
			harsh_brake_count += 1
			smoothness_penalty = minf(60.0, smoothness_penalty + 4.5)
			_harsh_brk_cd = sim_t + 1.8
		elif absf(ax_now - _prev_ax) / dt > 22.0 and braking and sim_t > _harsh_brk_cd:
			smoothness_penalty = minf(60.0, smoothness_penalty + 1.2)
		if lat_acc > 4.4 and sim_t > _harsh_lat_cd:
			harsh_steer_count += 1
			smoothness_penalty = minf(60.0, smoothness_penalty + 3.5)
			_harsh_lat_cd = sim_t + 1.8
		_prev_ax = lerpf(_prev_ax, ax_now, 1.0 - exp(-dt * 10.0))

	if sig_dir != 0:
		sig_age = maxf(0.0, sim_t - sig_start_t)
	else:
		sig_age = 0.0
	if braking:
		last_brake_t = sim_t
	if look_l_now:
		last_look_l = sim_t
	if look_r_now:
		last_look_r = sim_t

	if not has_prev:
		prev_x = x; prev_z = z; prev_d = d; prev_yaw = yaw; prev_speed = speed; prev_lane = cur_lane; prev_outbound = outbound; has_prev = true
		return

	# R01: Global 60 km/h limit (strict with tiny jitter margin)
	var lim60 := float(_rule_val("R01_SPEED_60", "max_kph", 60.0)) + float(_rule_val("R01_SPEED_60", "jitter_kph", 0.3))
	if kph > lim60 and sim_t > speed60_cooldown:
		_record("R01_SPEED_60", false, "全程限速超速：%.1f km/h > 60 km/h" % kph, 100, true, "≤ 60.0 km/h", "%.1f km/h" % kph)
		speed60_cooldown = sim_t + 4.0

	# R02: Collision
	var min_imp := float(_rule_val("R02_COLLISION", "min_impulse", 280.0))
	if contact_type != "" and contact_impulse > min_imp and sim_t > collision_cooldown:
		_record("R02_COLLISION", false, "发生碰撞（%s）" % contact_type, 100, true, "零碰撞", contact_type)
		collision_cooldown = sim_t + 2.5

	# R03: Continuous >= 45 km/h for >= 5.0 s (training experience / simulator rule; forward gear only!)
	if _rule_enabled("R03_SPEED_45_5S"):
		var hold_kph := float(_rule_val("R03_SPEED_45_5S", "min_kph", 45.0))
		var hold_dur := float(_rule_val("R03_SPEED_45_5S", "min_duration_s", 5.0))
		if not hold45_passed:
			if gear > 0 and speed_signed * 3.6 >= hold_kph:
				hold45_streak += dt
				hold45_best = maxf(hold45_best, hold45_streak)
				if hold45_streak >= hold_dur:
					hold45_passed = true
					_record("R03_SPEED_45_5S", true, "达到并保持 ≥45 km/h 满 5 秒（模拟训练项）", 0, false, "≥45 km/h 满 5.0 s", "%.1f s" % hold45_best)
			else:
				hold45_streak = 0.0

	# Proactive coaching voice triggers (practice mode gets all; standard exam stays faithful to video voice evidence!)
	if not demo_mode:
		_trigger_voice_callouts(x, z, d, outbound, s_pos)

	# R04: Start exit left turn (campus spot -> aisle, yaw -90 deg -> -180 deg)
	if _rule_enabled("R04_START_EXIT") and states["R04_START_EXIT"] == "pending" and s_pos < 28.0 and z > 243.0 and x > 130.0:
		var w4 = _update_approach("R04_START_EXIT", speed, decel, braking, look_l_now, look_r_now, dt)
		active_task = "出位左转"
		active_dist_m = maxf(0.0, 10.8 - s_pos)
		var yaw_diff4 = wrapf(yaw - (-PI * 0.5), -PI, PI)
		if yaw_diff4 < -deg_to_rad(14.0): # turning left toward -180 deg (east)
			var b_ok = _check_blink_strict(-1, 3.0)
			var l_ok = _look_ok(bool(w4["look_l"]) or (sim_t - last_look_l <= 5.0), true, true, false)
			w4["done"] = true
			if b_ok and l_ok:
				_record("R04_START_EXIT", true, "起步出位：左灯 >3s" + ("（简单模式免观察）" if relaxed_look else " 且完成左后观察"), 0, false, "左灯 >3.0s" + ("" if relaxed_look else " + 左观察"), "已达标")
			elif not b_ok:
				var age4 := sig_age if sig_dir == -1 else 0.0
				_record("R04_START_EXIT", false, "起步出位：左转向灯未满 >3s（当前 %.1fs）" % age4, 100, true, "左灯 >3.0s", "%.1fs" % age4)
			else:
				_record("R04_START_EXIT", false, "起步出位：未按 %s 模拟左后观察" % _k("look_left"), 20, false, "左后观察", "未触发")

	# R05: Campus aisle right turn (east -> south, x~104.5 -> 94.5, z~246 -> 220)
	if _rule_enabled("R05_CAMPUS_RIGHT") and states["R05_CAMPUS_RIGHT"] == "pending" and z > 224.0 and z < 252.0 and x >= 88.0 and x <= 128.0:
		active_task = "校内路口右转"
		active_dist_m = maxf(0.0, x - 99.0)
		var w5 = _update_approach("R05_CAMPUS_RIGHT", speed, decel, braking, look_l_now, look_r_now, dt)
		var turned_r = wrapf(yaw - (-PI), -PI, PI)
		if x < 103.5 and turned_r > deg_to_rad(15.0) and turned_r < deg_to_rad(130.0):
			var b_ok = _check_blink_strict(1, 3.0)
			var br_ok = _check_brake_pass("R05_CAMPUS_RIGHT", w5)
			var lk_ok = _look_ok(bool(w5["look_l"]) or sim_t - last_look_l <= 6.0, bool(w5["look_r"]) or sim_t - last_look_r <= 6.0, true, true)
			w5["done"] = true
			if b_ok and br_ok and lk_ok:
				_record("R05_CAMPUS_RIGHT", true, "校内右转：右灯 >3s、区间减速达标" + ("（免观察）" if relaxed_look else "并左右观察"), 0, false, "右灯 >3s+减速", "已达标")
			elif not b_ok:
				var age5 := sig_age if sig_dir == 1 else 0.0
				_record("R05_CAMPUS_RIGHT", false, "校内右转：右灯未满 >3s（当前 %.1fs）" % age5, 100, true, "右灯 >3.0s", "%.1fs" % age5)
			elif not br_ok:
				var dp5 := int(round(float(w5.get("max_drop_frac", 0.0)) * 100.0))
				_record("R05_CAMPUS_RIGHT", false, "校内右转：入弯区间内仅降速 %d%%（需约 ≥35%%）" % dp5, 100, true, "入弯前减速 ≥35%", "降速 %d%%" % dp5)
			else:
				_record("R05_CAMPUS_RIGHT", false, "校内右转：转弯前未完成左右观察（%s/%s）" % [_k("look_left"), _k("look_right")], 20, false, "左右观察", "未触发")

	# R06: School zone 30 km/h (z in 91..219.2, x in 84..103)
	if _rule_enabled("R06_SCHOOL_30"):
		if x >= 84.0 and x <= 103.0 and z >= 91.0 and z <= 219.2:
			active_task = "学校区域（≤30 km/h）"
			active_dist_m = maxf(0.0, z - 91.5)
			var lim30 := float(_rule_val("R06_SCHOOL_30", "max_kph", 30.0)) + float(_rule_val("R06_SCHOOL_30", "jitter_kph", 0.5))
			if kph > lim30 and sim_t > school30_cooldown:
				_record("R06_SCHOOL_30", false, "学校区域超速：%.1f km/h > 30 km/h" % kph, 100, true, "≤ 30.0 km/h", "%.1f km/h" % kph)
				school30_cooldown = sim_t + 3.0
		elif states["R06_SCHOOL_30"] == "pending" and prev_z >= 91.0 and z < 91.0 and x >= 84.0 and x <= 103.0:
			_record("R06_SCHOOL_30", true, "学校区域全程未超 30 km/h", 0, false, "≤ 30.0 km/h", "全程合规")

	# R07: Campus crosswalk (approach 25 m before z=91.5 -> z in [91.5, 116.5])
	if _rule_enabled("R07_CAMPUS_WALK"):
		if states["R07_CAMPUS_WALK"] == "pending" and x >= 84.0 and x <= 103.0:
			if z <= 116.5 and z >= 91.5:
				active_task = "校内人行横道"
				active_dist_m = maxf(0.0, z - 91.5)
				_update_approach("R07_CAMPUS_WALK", speed, decel, braking, look_l_now, look_r_now, dt)
			if prev_z > 91.5 and z <= 91.5:
				var w7 = win.get("R07_CAMPUS_WALK", {})
				if w7.is_empty():
					_record("R07_CAMPUS_WALK", false, "校内横道：未在 25 m 减速区内操作即过线", 100, true, "前 25 m 内减速观察", "直接通过")
				else:
					w7["done"] = true
					var br_ok = _check_brake_pass("R07_CAMPUS_WALK", w7)
					var lk_ok = _look_ok(bool(w7["look_l"]), bool(w7["look_r"]), true, true)
					if br_ok and lk_ok:
						_record("R07_CAMPUS_WALK", true, "校内横道：25 m 区间减速达标" + ("（免观察）" if relaxed_look else "并左右观察"), 0, false, "区间减速", "已达标")
					elif not br_ok:
						var dp7 := int(round(float(w7.get("max_drop_frac", 0.0)) * 100.0))
						_record("R07_CAMPUS_WALK", false, "校内横道：25 m 区间内仅降速 %d%%（需约 ≥35%%）" % dp7, 100, true, "区间减速 ≥35%", "降速 %d%%" % dp7)
					else:
						_record("R07_CAMPUS_WALK", false, "校内横道：25 m 区间内未完成左右观察（%s/%s）" % [_k("look_left"), _k("look_right")], 20, false, "左右观察", "缺少观察")
		# Forbid stopping ON campus crosswalk
		if x >= 84.0 and x <= 103.0 and z >= 85.5 and z <= 90.5 and speed < 0.05:
			var cw = _ensure_win("R07_WALK_STOP", speed)
			cw["stop_timer"] += dt
			if cw["stop_timer"] > 1.5 and not cw["done"]:
				cw["done"] = true
				_record("R07_CAMPUS_WALK", false, "禁止将车辆停在人行横道上", 100, true, "禁停横道 >1.5s", "横道停车 %.1fs" % cw["stop_timer"])

	# R08: Campus gate right turn (z 80 -> 49, yaw -90 -> 0)
	if _rule_enabled("R08_GATE_RIGHT") and states["R08_GATE_RIGHT"] == "pending" and x >= 84.0 and x <= 116.0 and z >= 46.0 and z <= 82.0:
		active_task = "校门出口右转"
		active_dist_m = maxf(0.0, z - 56.0)
		var w8 = _update_approach("R08_GATE_RIGHT", speed, decel, braking, look_l_now, look_r_now, dt)
		var dy8 = wrapf(yaw - (-PI * 0.5), -PI, PI)
		if z < 60.0 and dy8 > deg_to_rad(15.0):
			w8["done"] = true
			var b_ok = _check_blink_strict(1, 3.0)
			var br_ok = _check_brake_pass("R08_GATE_RIGHT", w8)
			var lk_ok = _look_ok(bool(w8["look_l"]) or sim_t - last_look_l <= 6.0, bool(w8["look_r"]) or sim_t - last_look_r <= 6.0, true, true)
			if b_ok and br_ok and lk_ok:
				_record("R08_GATE_RIGHT", true, "校门右转：右灯 >3s、减速达标" + ("（免观察）" if relaxed_look else "并左右观察"), 0, false, "右灯 >3s+减速", "已达标")
			elif not b_ok:
				var age8 := sig_age if sig_dir == 1 else 0.0
				_record("R08_GATE_RIGHT", false, "校门右转：右灯未满 >3s（当前 %.1fs）" % age8, 100, true, "右灯 >3.0s", "%.1fs" % age8)
			elif not br_ok:
				var dp8 := int(round(float(w8.get("max_drop_frac", 0.0)) * 100.0))
				_record("R08_GATE_RIGHT", false, "校门右转：入弯区间内仅降速 %d%%（需约 ≥35%%）" % dp8, 100, true, "入弯前减速 ≥35%", "降速 %d%%" % dp8)
			else:
				_record("R08_GATE_RIGHT", false, "校门右转：未完成左右观察（%s/%s）" % [_k("look_left"), _k("look_right")], 20, false, "左右观察", "缺少观察")

	# R09: Merge onto main road outbound right lane (d crosses below 12.6, x in 105..175)
	if _rule_enabled("R09_MAIN_MERGE") and states["R09_MAIN_MERGE"] == "pending" and x >= 100.0 and x <= 185.0 and z >= 34.0 and z <= 55.0:
		active_task = "汇入主路右车道"
		active_dist_m = maxf(0.0, d - 12.6)
		var w9 = _update_approach("R09_MAIN_MERGE", speed, decel, braking, look_l_now, look_r_now, dt)
		if prev_d >= 12.6 and d < 12.6:
			w9["done"] = true
			var b_ok = _check_blink_strict(-1, 3.0)
			var lk_ok = _look_ok(bool(w9["look_l"]) or (sim_t - last_look_l <= 6.0), true, true, false)
			if b_ok and lk_ok:
				_record("R09_MAIN_MERGE", true, "汇入主路：左灯 >3s" + ("（免观察）" if relaxed_look else " 且左后观察完成"), 0, false, "左灯 >3s", "已达标")
			elif not b_ok:
				var age9 := sig_age if sig_dir == -1 else 0.0
				_record("R09_MAIN_MERGE", false, "汇入主路：左灯未满 >3s（当前 %.1fs）" % age9, 100, true, "左灯 >3.0s", "%.1fs" % age9)
			else:
				_record("R09_MAIN_MERGE", false, "汇入主路：未按 %s 模拟左后观察" % _k("look_left"), 20, false, "左后观察", "未触发")

	# R10: Lane change divider checks (outbound & return before pull-over)
	if x > 152.0 and x < 2178.0 and absf(d) < 12.1 and cur_lane != 0 and prev_lane != 0 and cur_lane != prev_lane:
		var moving_right = cur_lane > prev_lane
		var req_dir = 1 if moving_right else -1
		if x >= 1775.0 and x < 1875.0 and outbound:
			_record("R14_STRAIGHT_100M", false, "直线行驶路段禁止变更车道", 100, true, "保持原车道", "发生变道")
		elif not outbound and pull_prompted and moving_right and prev_lane == 2 and cur_lane == 3:
			# Pull-over lane change handled specifically by R16
			pull_lane_changed = true
			if not _check_blink_strict(1, 3.0):
				var agep := sig_age if sig_dir == 1 else 0.0
				_record("R16_PULLOVER", false, "靠边停车向右变道前右灯未满 >3s（当前 %.1fs）" % agep, 100, true, "右灯 >3.0s", "%.1fs" % agep)
			if not _look_ok(true, sim_t - last_look_r <= 6.0, false, true):
				_record("R16_PULLOVER", false, "靠边停车变道前未按 %s 模拟右后观察" % _k("look_right"), 20, false, "右后观察", "未触发")
		elif uturn_waiting_exit or (x >= 2168.0 and not outbound and prev_lane == 0):
			pass
		elif _rule_enabled("R10_LANE_CHANGE"):
			if not _check_blink_strict(req_dir, 3.0):
				var dir_name = "右" if req_dir == 1 else "左"
				var age10 := sig_age if sig_dir == req_dir else 0.0
				var msg = "变道前未开启%s转向灯满 >3s（当前 %.1fs）" % [dir_name, age10]
				events.append({
					"t": snappedf(sim_t, 0.01), "id": "R10_LANE_CHANGE", "ok": false, "deduct": 100, "msg": msg,
					"expected": "%s灯 >3.0s" % dir_name, "actual": "%.1fs" % age10,
					"segment_id": "S05_LANE_BUS", "x": snappedf(x, 0.1), "z": snappedf(z, 0.1),
				})
				score = maxi(0, score - 100)
				failed = true
				states["R10_LANE_CHANGE"] = "failed"
				last_feedback = "× " + msg + " (-100)"
				last_feedback_ok = false
				last_feedback_t = sim_t
				if not demo_mode:
					_emit_voice("", "err_blink", msg, 0, 4.0, false)
			else:
				if states["R10_LANE_CHANGE"] != "failed":
					states["R10_LANE_CHANGE"] = "passed"
				last_feedback = "✓ 变道操作规范（转向灯 >3s）"
				last_feedback_ok = true
				last_feedback_t = sim_t
				if not demo_mode:
					set_signal(0)

	# R11: Bus stop (sign at x=429.27, approach [394.27, 429.27], outbound)
	if _rule_enabled("R11_BUS_STOP"):
		_step_outbound_zone("R11_BUS_STOP", 429.27, 35.0, "公交车站", x, d, outbound, speed, decel, braking, look_l_now, look_r_now, dt)

	# R12: Signalized intersection (stop line x=1131.0, approach [1096.0, 1131.0], outbound)
	if _rule_enabled("R12_SIGNAL_CROSS"):
		if outbound and d > 0.0 and d < 12.6 and prev_x <= 1131.0 and x > 1131.0 and signal_phase == 0:
			_record("R12_SIGNAL_CROSS", false, "信号灯路口闯红灯", 100, true, "红灯停在停止线前", "红灯通过")
		_step_outbound_zone("R12_SIGNAL_CROSS", 1131.0, 35.0, "信号灯路口", x, d, outbound, speed, decel, braking, look_l_now, look_r_now, dt)

	# R13: Second crossing (stop line x=1326.0, approach [1291.0, 1326.0], outbound)
	if _rule_enabled("R13_SECOND_CROSS"):
		_step_outbound_zone("R13_SECOND_CROSS", 1326.0, 35.0, "第二处过街路口", x, d, outbound, speed, decel, braking, look_l_now, look_r_now, dt)

	# R14: Straight-line 100 m (x in [1775, 1875], outbound)
	if _rule_enabled("R14_STRAIGHT_100M") and outbound and d > 0.0 and d < 12.6:
		if x >= 1745.0 and x < 1775.0 and states["R14_STRAIGHT_100M"] == "pending":
			active_task = "准备直线行驶"
			active_dist_m = 1775.0 - x
			if prev_x < 1745.0:
				_voice("前方请保持直线行驶", "straight_prep", 1)
		if x >= 1775.0 and x <= 1875.0:
			if not straight_active:
				straight_active = true
				straight_start_d = d
				straight_max_err = 0.0
				straight_lane = cur_lane
				_voice("进入直线行驶路段（100 m）", "straight_start", 1)
			var err = absf(d - straight_start_d)
			straight_max_err = maxf(straight_max_err, err)
			active_task = "直线行驶（偏移 %.0f/30 cm）" % (err * 100.0)
			active_dist_m = maxf(0.0, 1875.0 - x)
			if err > float(_rule_val("R14_STRAIGHT_100M", "max_offset_m", 0.30)):
				_record("R14_STRAIGHT_100M", false, "直线行驶横向偏移超限：%.2f m > 0.30 m" % err, 100, true, "≤ ±0.30 m", "%.2f m" % err)
			elif cur_lane != straight_lane:
				_record("R14_STRAIGHT_100M", false, "直线行驶路段变更车道", 100, true, "保持原车道", "变更车道")
		elif straight_active and x > 1875.0:
			straight_active = false
			if states["R14_STRAIGHT_100M"] == "pending":
				_record("R14_STRAIGHT_100M", true, "直线行驶 100 m 合格（最大偏移 %.0f cm）" % (straight_max_err * 100.0), 0, false, "≤ ±30 cm", "%.0f cm" % (straight_max_err * 100.0))

	# R15: U-turn at Luqiu Rd (entry x>=2180 outbound, exit x<=2180 return)
	if _rule_enabled("R15_UTURN"):
		if outbound and d > 0.0 and x >= 2110.0 and x < 2180.0 and states["R15_UTURN"] == "pending":
			active_task = "芦求路口掉头"
			active_dist_m = 2180.0 - x
			_update_approach("R15_UTURN", speed, decel, braking, look_l_now, look_r_now, dt)
		if not uturn_entry_checked and prev_x < 2180.0 and x >= 2180.0 and d > 0.0:
			uturn_entry_checked = true
			var wu = _ensure_win("R15_UTURN", speed)
			var lane_ok = prev_lane == 1
			var b_ok = _check_blink_strict(-1, 3.0)
			var lk_ok = _look_ok(true, bool(wu["look_r"]) or (sim_t - last_look_r <= 6.0), false, true)
			if not lane_ok:
				_record("R15_UTURN", false, "掉头前未处于最左侧第一车道", 100, true, "第 1 车道（最左）", "第 %d 车道" % prev_lane)
			elif not b_ok:
				var age15 := sig_age if sig_dir == -1 else 0.0
				_record("R15_UTURN", false, "掉头前左转向灯未满 >3s（当前 %.1fs）" % age15, 100, true, "左灯 >3.0s", "%.1fs" % age15)
			elif not lk_ok:
				_record("R15_UTURN", false, "掉头前未按 %s 模拟观察右侧交通" % _k("look_right"), 20, false, "右侧观察", "未触发")
			else:
				uturn_entry_ok = true
			uturn_waiting_exit = true
		if uturn_waiting_exit and prev_x > 2170.0 and x <= 2170.0 and d < 0.0 and not outbound:
			uturn_waiting_exit = false
			if absf(d + 6.83) <= 1.78:
				if uturn_entry_ok and states["R15_UTURN"] != "failed":
					_record("R15_UTURN", true, "掉头规范：最左道、左灯 >3s、右观察并驶入中道", 0, false, "入返程第 2 道", "已达标")
			else:
				_record("R15_UTURN", false, "掉头后未驶入返程中间第二车道", 100, true, "返程第 2 道", "第 %d 道" % lane_of(d))

	# R16: Pull-over prompt & 100 m execution (return leg, x_prompt=2012.0)
	if _rule_enabled("R16_PULLOVER") and not outbound and d < 0.0 and x > 1880.0 and x < 2175.0:
		if x > 2012.0 and not pull_prompted:
			active_task = "等待靠边停车口令"
			active_dist_m = x - 2012.0
			if sig_dir == 1 and not pull_early_sig_flagged:
				pull_early_sig_flagged = true
				_record("R16_PULLOVER", false, "尚未收到靠边停车口令即提前开启右灯", 100, true, "听口令后再打右灯", "口令前已打右灯")
		if prev_x > 2012.0 and x <= 2012.0 and not pull_prompted:
			pull_prompted = true
			pull_prompt_t = sim_t
			_voice("请选择合适的地点靠边停车", "pullover_prompt", 1)
			if not exam_mode or assisted_exam:
				_emit_voice("pullover_tip", "pullover_tip", "开启右灯 >3s，观察右后方，100 m 内靠边停稳。", 2, 15.0, false)
		if pull_prompted and not pull_stopped:
			active_task = "靠边停车（100 m 内）"
			active_dist_m = maxf(0.0, x - 1912.0)
			if speed > 0.35:
				pull_moved_after_prompt = true
			if x < 1912.0:
				pull_stopped = true
				_record("R16_PULLOVER", false, "超过指令后 100 m 仍未完成靠边停车", 100, true, "100 m 内停稳", "超出 100 m")
				_finish_exam()
			elif speed < float(_rule_val("R16_PULLOVER", "stop_speed_mps", 0.08)) and pull_moved_after_prompt and (sim_t - pull_prompt_t > 1.5):
				pull_stopped = true
				var edge_d = float(by_id["R16_PULLOVER"]["zone"]["edge_line_d"]) # -12.095
				var half_w = float(by_id["R16_PULLOVER"]["zone"]["car_half_w"]) # 0.852
				# Positive gap = distance inside the white edge line; negative = crossed over line
				pull_gap = (d - half_w) - edge_d
				if pull_gap < -0.02:
					_record("R16_PULLOVER", false, "靠边停车右轮压/越边线（偏差 %.0f cm）" % (pull_gap * 100.0), 100, true, "距边线 0–30 cm", "压线 %.0f cm" % (pull_gap * 100.0))
				elif pull_gap <= float(_rule_val("R16_PULLOVER", "ideal_gap_m", 0.30)):
					if states["R16_PULLOVER"] != "failed":
						_record("R16_PULLOVER", true, "靠边停车满分：距边白线 %.1f cm（≤30 cm）" % (pull_gap * 100.0), 0, false, "0–30 cm", "%.1f cm" % (pull_gap * 100.0))
				elif pull_gap <= float(_rule_val("R16_PULLOVER", "max_gap_m", 0.50)):
					_record("R16_PULLOVER", false, "靠边停车距边线 %.1f cm（30-50 cm，模拟扣分）" % (pull_gap * 100.0), int(by_id["R16_PULLOVER"].get("minor_gap_deduction", 10)), false, "≤ 30 cm", "%.1f cm" % (pull_gap * 100.0))
				else:
					_record("R16_PULLOVER", false, "靠边停车距边线过大：%.1f cm（>50 cm）" % (pull_gap * 100.0), 100, true, "≤ 30 cm", "%.1f cm" % (pull_gap * 100.0))
				if not demo_mode and not hazard_on and _rule_enabled("R17_AFTER_PARK"):
					_emit_voice("after_park", "after_park", "已停稳，请开启双闪完成收尾。", 1, 10.0, false)
				_finish_exam()

	# Check segment completion conditions (when practicing a single segment)
	if is_segment_mode() and not finished:
		_check_segment_complete(x, z, d, outbound)

	# Anti-cheat / wrong-way guard on main road
	if x > 180.0 and x < 2160.0 and absf(d) < 12.6 and speed > 1.0:
		var expected_dir = 1.0 if d > 0.0 else -1.0
		if cos(yaw) * expected_dir < -0.5 and gear >= 0:
			wrong_way_timer += dt
			if wrong_way_timer > 1.8:
				wrong_way_timer = 0.0
				_record("R01_SPEED_60", false, "逆向行驶（违反路线方向）", 100, true)
		else:
			wrong_way_timer = 0.0
	else:
		wrong_way_timer = 0.0

	prev_x = x; prev_z = z; prev_d = d; prev_yaw = yaw; prev_speed = speed; prev_lane = cur_lane; prev_outbound = outbound

func _step_outbound_zone(id: String, x_line: float, approach_m: float, title: String, x: float, d: float, outbound: bool, speed: float, decel: float, braking: bool, look_l_now: bool, look_r_now: bool, dt: float):
	if states[id] != "pending" or not outbound or d <= 0.0 or d >= 12.6:
		return
	if x >= x_line - approach_m and x <= x_line:
		active_task = title
		active_dist_m = x_line - x
		_update_approach(id, speed, decel, braking, look_l_now, look_r_now, dt)
	if prev_x < x_line and x >= x_line:
		var w = win.get(id, {})
		if w.is_empty():
			_record(id, false, "%s：未在 %.0f m 减速区内操作即过线" % [title, approach_m], 100, true, "前 %.0f m 内减速" % approach_m, "未进入区间操作")
			return
		w["done"] = true
		var br_ok = _check_brake_pass(id, w)
		var lk_ok = _look_ok(bool(w["look_l"]), bool(w["look_r"]), true, true)
		if br_ok and lk_ok:
			_record(id, true, "%s：%.0f m 区间内减速达标" % [title, approach_m] + ("（免观察）" if relaxed_look else "并左右观察"), 0, false, "区间减速", "已达标")
		elif not br_ok:
			var dp := int(round(float(w.get("max_drop_frac", 0.0)) * 100.0))
			_record(id, false, "%s：前 %.0f m 区间内仅降速 %d%%（需约 ≥35%%）" % [title, approach_m, dp], 100, true, "前 %.0f m 减速 ≥35%%" % approach_m, "降速 %d%%" % dp)
		else:
			_record(id, false, "%s：通过前未完成左右观察（%s/%s）" % [title, _k("look_left"), _k("look_right")], 20, false, "左右观察", "缺少观察")

func _trigger_voice_callouts(x: float, z: float, d: float, outbound: bool, s_pos: float):
	var coach_on := not exam_mode or assisted_exam
	# Standard exam voice evidence: start, gate right, merge, lane change hint, straight, uturn, pullover
	if s_pos < 2.0 and sim_t > 0.4:
		if exam_mode and not assisted_exam and not is_segment_mode():
			_emit_voice("exam_start", "exam_start", "欢迎参加科目三模拟考试，请做好起步准备。", 1, 60.0, false)
		elif _rule_enabled("R04_START_EXIT"):
			_emit_voice("start_tip", "start_tip", "起步前请开左灯 >3 秒并左后观察。", 2, 30.0, false)
	if coach_on and _rule_enabled("R05_CAMPUS_RIGHT") and x >= 112.0 and x <= 130.0 and z >= 242.0 and z <= 252.0:
		_emit_voice("campus_right", "campus_right", "前方校内路口右转，打右灯 >3s、减速并左右观察。", 2, 30.0, false)
	if coach_on and _rule_enabled("R06_SCHOOL_30") and x >= 84.0 and x <= 103.0 and z >= 200.0 and z <= 220.5:
		_emit_voice("school_zone", "school_zone", "进入学校区域，限速 30 km/h。", 2, 30.0, false)
	if coach_on and _rule_enabled("R07_CAMPUS_WALK") and x >= 84.0 and x <= 103.0 and z >= 106.0 and z <= 130.0:
		_emit_voice("crosswalk", "crosswalk", "前方人行横道，前 25 m 区间内明显减速并左右观察。", 2, 30.0, false)
	if _rule_enabled("R08_GATE_RIGHT") and x >= 84.0 and x <= 103.0 and z >= 68.0 and z <= 86.0:
		_emit_voice("gate_right", "gate_right", "前方路口请右转。", 1, 30.0, false)
	if _rule_enabled("R09_MAIN_MERGE") and x >= 99.0 and x <= 122.0 and z >= 44.0 and z <= 56.0:
		_emit_voice("merge_main", "merge_main", "请开启左转向灯，观察左后方，汇入主路右侧车道。", 1, 30.0, false)
	if _rule_enabled("R10_LANE_CHANGE") and outbound and d > 0.0 and x >= 158.0 and x <= 190.0:
		_emit_voice("lane_change", "lane_change", "条件允许时，请开启转向灯超过 3 秒变更车道。", 2, 40.0, false)
	if coach_on and _rule_enabled("R11_BUS_STOP") and outbound and d > 0.0 and x >= 370.0 and x <= 405.0:
		_emit_voice("bus_stop", "bus_stop", "前方公交车站，标牌前 35 m 区间内明显减速并左右观察。", 2, 30.0, false)
	if coach_on and _rule_enabled("R12_SIGNAL_CROSS") and outbound and d > 0.0 and x >= 1065.0 and x <= 1105.0:
		_emit_voice("signal_cross", "signal_cross", "前方信号灯路口，红灯停车，通过前减速观察。", 2, 30.0, false)
	if coach_on and _rule_enabled("R13_SECOND_CROSS") and outbound and d > 0.0 and x >= 1265.0 and x <= 1300.0:
		_emit_voice("second_cross", "second_cross", "前方过街路口，提前减速并左右观察。", 2, 30.0, false)
	if _rule_enabled("R15_UTURN") and outbound and d > 0.0 and x >= 2030.0 and x <= 2100.0:
		_emit_voice("uturn_prep", "uturn_prep", "前方路口请掉头，请进入最左侧车道并开启左转向灯。", 1, 40.0, false)
		if coach_on:
			_emit_voice("uturn_tip", "uturn_tip", "掉头前观察右侧交通，驶入返程中间车道。", 2, 40.0, false)

func _check_segment_complete(x: float, z: float, d: float, outbound: bool):
	if segment_end.is_empty():
		return
	var typ := str(segment_end.get("type", ""))
	var done := false
	match typ:
		"x_lt":
			done = x < float(segment_end.get("value", 0.0))
		"z_lt":
			done = z < float(segment_end.get("value", 0.0))
		"x_gt":
			done = x > float(segment_end.get("value", 9999.0))
		"x_gt_and_d_lt":
			done = x > float(segment_end.get("x", 162.0)) and d < float(segment_end.get("d", 12.6))
		"uturn_exit":
			done = (not outbound) and d < 0.0 and x < float(segment_end.get("x", 2160.0))
		"pullover_done":
			done = pull_stopped
	if done:
		_finish_segment()

func _finish_segment():
	finished = true
	for req_id in segment_rules:
		if states.get(req_id, "") == "pending":
			if req_id == "R03_SPEED_45_5S":
				continue # Optional training bonus in S07
			if req_id == "R17_AFTER_PARK":
				if hazard_on:
					_record("R17_AFTER_PARK", true, "已完成双闪收尾")
				continue
			if req_id == "R10_LANE_CHANGE":
				continue
			_record(req_id, false, "漏项：%s" % str(by_id[req_id]["name"]), 100, true, "完成考点动作", "未触发")
	for inv_id in ["R01_SPEED_60", "R02_COLLISION", "R06_SCHOOL_30"]:
		if _rule_enabled(inv_id) and states.get(inv_id, "") == "pending":
			states[inv_id] = "passed"
	if score < pass_score:
		failed = true
	segment_passed = (not failed) and score >= pass_score
	if not demo_mode:
		if segment_passed:
			_emit_voice("seg_done", "seg_pass", "本段练习达标！", 0, 2.0, false)
		else:
			_emit_voice("seg_done", "seg_fail", "本段存在失误，可查看原因后重试。", 0, 2.0, false)

func _finish_exam():
	if is_segment_mode():
		_finish_segment()
		return
	finished = true
	# Check for missed mandatory checkpoints
	for req_id in ["R04_START_EXIT","R05_CAMPUS_RIGHT","R07_CAMPUS_WALK","R08_GATE_RIGHT","R09_MAIN_MERGE","R11_BUS_STOP","R12_SIGNAL_CROSS","R13_SECOND_CROSS","R14_STRAIGHT_100M","R15_UTURN"]:
		if states.get(req_id, "") == "pending":
			_record(req_id, false, "漏项：%s" % str(by_id[req_id]["name"]), 100, true, "完成考点动作", "漏项")
	if not hold45_passed:
		_record("R03_SPEED_45_5S", false, "未完成 ≥45 km/h 连续 5 秒（模拟训练项）", int(by_id["R03_SPEED_45_5S"].get("deduction", 10)), false, "≥45 km/h 满 5.0s", "最长 %.1fs" % hold45_best)
	if hazard_on:
		_record("R17_AFTER_PARK", true, "已完成靠边停车与双闪收尾")
	for inv_id in ["R01_SPEED_60","R02_COLLISION","R06_SCHOOL_30"]:
		if states.get(inv_id, "") == "pending":
			states[inv_id] = "passed"
	if score < pass_score:
		failed = true
	if not demo_mode:
		if (not failed) and score >= pass_score:
			_emit_voice("exam_end", "exam_pass", "考试结束，成绩合格！", 0, 2.0, false)
		else:
			_emit_voice("exam_end", "exam_fail", "考试结束，本次成绩不合格，请查看明细。", 0, 2.0, false)

func next_guidance(s_pos: float, pos: Vector3, yaw: float, d: float, speed_signed: float, gear: int) -> Dictionary:
	var x := pos.x
	var z := pos.z
	var outbound := cos(yaw) >= -0.25 if (x > 135.0 and z < 55.0) else true
	var kph := absf(speed_signed) * 3.6
	var need_l := _k("signal_left")
	var need_r := _k("signal_right")
	var look_l := _k("look_left")
	var look_r := _k("look_right")
	var brk := _k("brake")
	var haz := _k("hazard")

	var look_tag := "" if relaxed_look else (" · [%s/%s] 观察" % [look_l, look_r])
	var rl := relaxed_look
	# Helper builds zone telemetry dict for HUD progress bar
	var _z := func(id: String, in_zone: bool, span_m: float, need_l: bool, need_r: bool) -> Dictionary:
		var wz: Dictionary = win.get(id, {})
		var dp := int(round(float(wz.get("max_drop_frac", 0.0)) * 100.0)) if not wz.is_empty() else 0
		var bok := (not wz.is_empty()) and _check_brake_pass(id, wz)
		var ll := bool(wz.get("look_l", false)) or (sim_t - last_look_l <= 5.0 if id in ["R04_START_EXIT", "R05_CAMPUS_RIGHT", "R08_GATE_RIGHT", "R09_MAIN_MERGE"] else false)
		var lr := bool(wz.get("look_r", false)) or (sim_t - last_look_r <= 5.0 if id in ["R05_CAMPUS_RIGHT", "R08_GATE_RIGHT", "R15_UTURN"] else false)
		return {
			"zone_active": in_zone, "zone_len_m": span_m, "zone_drop_pct": dp,
			"zone_req_pct": int(round(float(_rule_val(id, "min_drop_frac", 0.35)) * 100.0)),
			"zone_brake_ok": bok, "zone_look_l": ll, "zone_look_r": lr,
			"zone_need_l": need_l and not rl, "zone_need_r": need_r and not rl, "relaxed_look": rl,
		}

	if _rule_enabled("R04_START_EXIT") and states.get("R04_START_EXIT") == "pending" and s_pos < 28.0 and z > 240.0:
		return {"id":"R04_START_EXIT","title":"出位左转起步","dist_m":maxf(0.0,10.8-s_pos),"action":"先开左灯 >3s" + ("，平稳起步" if rl else "，左后观察后起步"),"key_hint":"[%s] 左灯%s" % [need_l, "" if rl else (" · [%s] 左观察" % look_l)],"blink_req":-1,"speed_lim":30,"show_look":not rl,"show_pull":false,"is_no_voice":false,"relaxed_look":rl}
	if _rule_enabled("R05_CAMPUS_RIGHT") and states.get("R05_CAMPUS_RIGHT") == "pending" and z > 224.0 and x > 92.0 and x <= 145.0:
		var r5 := {"id":"R05_CAMPUS_RIGHT","title":"校内路口右转","dist_m":maxf(0.0,x-99.0),"action":"右灯 >3s，区间内明显减速 ≥35%" + ("" if rl else "并左右观察"),"key_hint":"[%s] 右灯 · [%s] 刹车%s" % [need_r, brk, look_tag],"blink_req":1,"speed_lim":30,"show_look":not rl,"show_pull":false,"is_no_voice":true}
		r5.merge(_z.call("R05_CAMPUS_RIGHT", x <= 128.0, 22.0, true, true))
		return r5
	if _rule_enabled("R06_SCHOOL_30") and x >= 84.0 and x <= 103.0 and z >= 117.0 and z <= 228.0:
		return {"id":"R06_SCHOOL_30","title":"学校区域限速 30","dist_m":maxf(0.0,z-91.5),"action":"保持车速 ≤30 km/h（当前 %.0f）" % kph,"key_hint":"控制油门 · 无语音口令","blink_req":0,"speed_lim":30,"show_look":false,"show_pull":false,"is_no_voice":true}
	if _rule_enabled("R07_CAMPUS_WALK") and states.get("R07_CAMPUS_WALK") == "pending" and x >= 84.0 and x <= 103.0 and z >= 88.0 and z <= 160.0:
		var r7 := {"id":"R07_CAMPUS_WALK","title":"校内人行横道（前 25 m 区间）","dist_m":maxf(0.0,z-91.5),"action":"在橙色区间内明显减速 ≥35%" + ("" if rl else "并左右观察"),"key_hint":"[%s] 明显刹车%s" % [brk, look_tag],"blink_req":0,"speed_lim":30,"show_look":not rl,"show_pull":false,"is_no_voice":true}
		r7.merge(_z.call("R07_CAMPUS_WALK", z <= 116.5 and z >= 91.5, 25.0, true, true))
		return r7
	if _rule_enabled("R08_GATE_RIGHT") and states.get("R08_GATE_RIGHT") == "pending" and x >= 84.0 and x <= 116.0 and z >= 46.0 and z <= 92.0:
		var r8 := {"id":"R08_GATE_RIGHT","title":"校门出口右转","dist_m":maxf(0.0,z-56.0),"action":"右灯 >3s，减速 ≥35%" + ("" if rl else "并左右观察") + "后右转","key_hint":"[%s] 右灯 · [%s] 刹车%s" % [need_r, brk, look_tag],"blink_req":1,"speed_lim":30,"show_look":not rl,"show_pull":false,"is_no_voice":false}
		r8.merge(_z.call("R08_GATE_RIGHT", z <= 82.0, 22.0, true, true))
		return r8
	if _rule_enabled("R09_MAIN_MERGE") and states.get("R09_MAIN_MERGE") == "pending" and x >= 95.0 and x <= 185.0 and z >= 34.0 and z <= 58.0:
		return {"id":"R09_MAIN_MERGE","title":"汇入主路右车道","dist_m":maxf(0.0,d-12.6),"action":"左灯 >3s" + ("" if rl else "，左后观察后") + "驶入最右道","key_hint":"[%s] 左灯%s" % [need_l, "" if rl else (" · [%s] 左观察" % look_l)],"blink_req":-1,"speed_lim":60,"show_look":not rl,"show_pull":false,"is_no_voice":false,"relaxed_look":rl}
	if _rule_enabled("R11_BUS_STOP") and states.get("R11_BUS_STOP") == "pending" and outbound and d > 0.0 and x < 432.0:
		var r11 := {"id":"R11_BUS_STOP","title":"公交车站（前 35 m 区间）","dist_m":maxf(0.0,429.27-x),"action":"在橙色区间内明显减速 ≥35%" + ("" if rl else "并左右观察"),"key_hint":"[%s] 明显刹车%s" % [brk, look_tag],"blink_req":0,"speed_lim":60,"show_look":not rl,"show_pull":false,"is_no_voice":true}
		r11.merge(_z.call("R11_BUS_STOP", x >= 394.27 and x <= 429.27, 35.0, true, true))
		return r11
	if _rule_enabled("R12_SIGNAL_CROSS") and states.get("R12_SIGNAL_CROSS") == "pending" and outbound and d > 0.0 and x < 1134.0:
		var sig_note := "当前红灯 · 停止线前停车" if _cur_phase == 0 else ("当前黄灯 · 注意减速" if _cur_phase == 1 else "绿灯 · 区间内明显减速 ≥35%" + ("" if rl else "并观察"))
		var r12 := {"id":"R12_SIGNAL_CROSS","title":"信号灯路口（前 35 m 区间）","dist_m":maxf(0.0,1131.0-x),"action":sig_note,"key_hint":"[%s] 明显刹车%s" % [brk, look_tag],"blink_req":0,"speed_lim":60,"show_look":not rl,"show_pull":false,"is_no_voice":true}
		r12.merge(_z.call("R12_SIGNAL_CROSS", x >= 1096.0 and x <= 1131.0, 35.0, true, true))
		return r12
	if _rule_enabled("R13_SECOND_CROSS") and states.get("R13_SECOND_CROSS") == "pending" and outbound and d > 0.0 and x < 1329.0:
		var r13 := {"id":"R13_SECOND_CROSS","title":"过街路口（前 35 m 区间）","dist_m":maxf(0.0,1326.0-x),"action":"在橙色区间内明显减速 ≥35%" + ("" if rl else "并左右观察"),"key_hint":"[%s] 明显刹车%s" % [brk, look_tag],"blink_req":0,"speed_lim":60,"show_look":not rl,"show_pull":false,"is_no_voice":true}
		r13.merge(_z.call("R13_SECOND_CROSS", x >= 1291.0 and x <= 1326.0, 35.0, true, true))
		return r13
	if _rule_enabled("R14_STRAIGHT_100M") and states.get("R14_STRAIGHT_100M") == "pending" and outbound and d > 0.0 and x < 1878.0:
		if x < 1775.0:
			return {"id":"R14_STRAIGHT_100M","title":"准备直线行驶","dist_m":1775.0-x,"action":"对正车道稳住方向，禁止变道","key_hint":"微调 [%s/%s] 保持居中" % [_k("steer_left"), _k("steer_right")],"blink_req":0,"speed_lim":60,"show_look":false,"show_pull":false,"is_no_voice":false}
		var err := absf(d - straight_start_d)
		return {"id":"R14_STRAIGHT_100M","title":"直线行驶 100 m","dist_m":maxf(0.0,1875.0-x),"action":"偏移 %.0f / 30 cm（保持稳定）" % (err*100.0),"key_hint":"禁变道 · 勿大幅转方向","blink_req":0,"speed_lim":60,"show_look":false,"show_pull":false,"straight_err":err,"is_no_voice":false}
	if _rule_enabled("R15_UTURN") and states.get("R15_UTURN") == "pending":
		var lane_txt := "先进入最左第 1 道" if lane_of(d) != 1 and d > 0.0 else ("左灯 >3s，掉头入返程中道" if rl else "左灯 >3s + 右观察，掉头入返程中道")
		return {"id":"R15_UTURN","title":"芦求路口掉头","dist_m":maxf(0.0,2180.0-x) if d>0.0 else 0.0,"action":lane_txt,"key_hint":"[%s] 左灯%s" % [need_l, "" if rl else (" · [%s] 右观察" % look_r)],"blink_req":-1,"speed_lim":60,"show_look":not rl,"show_pull":false,"is_no_voice":false,"relaxed_look":rl}
	if _rule_enabled("R16_PULLOVER") and not pull_stopped:
		if not pull_prompted:
			return {"id":"R16_PULLOVER","title":"等待靠边停车口令","dist_m":maxf(0.0,x-2012.0),"action":"保持返程中道慢行，口令前勿打右灯","key_hint":"监听口令后按 [%s] 右灯" % need_r,"blink_req":0,"speed_lim":60,"show_look":false,"show_pull":true,"is_no_voice":false}
		var edge_gap := (d - 0.852) - (-12.095)
		return {"id":"R16_PULLOVER","title":"靠边停车（100 m 内）","dist_m":maxf(0.0,x-1912.0),"action":"右灯 >3s" + ("" if rl else " · 右观察") + " · 距边线 %.0f cm" % (edge_gap*100.0),"key_hint":"[%s] 右灯%s · 目标 ≤30 cm" % [need_r, "" if rl else (" · [%s] 右观察" % look_r)],"blink_req":1,"speed_lim":60,"show_look":not rl,"show_pull":true,"pull_gap_m":edge_gap,"is_no_voice":false,"relaxed_look":rl}
	if _rule_enabled("R17_AFTER_PARK") and pull_stopped and states.get("R17_AFTER_PARK") == "pending":
		return {"id":"R17_AFTER_PARK","title":"开启双闪收尾","dist_m":0.0,"action":"已停稳，按 [%s] 开启危险报警灯" % haz,"key_hint":"[%s] 双闪" % haz,"blink_req":0,"speed_lim":60,"show_look":false,"show_pull":true,"is_no_voice":false}
	return {"id":"","title":"按路线安全行驶","dist_m":-1.0,"action":"保持限速 ≤60 km/h，留意标志与标线","key_hint":"","blink_req":0,"speed_lim":60,"show_look":false,"show_pull":false,"is_no_voice":false}

func summary() -> Dictionary:
	var passed_n := 0
	var failed_n := 0
	var pending_n := 0
	var keys_to_count := segment_rules if is_segment_mode() else states.keys()
	for k in keys_to_count:
		var st := str(states.get(k, "pending"))
		if st == "passed": passed_n += 1
		elif st == "failed": failed_n += 1
		else: pending_n += 1
	return {
		"score": score,
		"pass_score": pass_score,
		"passed": not failed and score >= pass_score and finished,
		"failed": failed,
		"finished": finished,
		"exam_mode": exam_mode,
		"assisted_exam": assisted_exam,
		"simplified_look": relaxed_look,
		"segment_id": segment_id,
		"segment_name": segment_name,
		"segment_elapsed_s": snappedf(segment_elapsed_s, 0.1),
		"passed_items": passed_n,
		"failed_items": failed_n,
		"pending_items": pending_n,
		"hold45_best_s": snappedf(hold45_best, 0.01),
		"hold45_ok": hold45_passed,
		"pull_gap_m": snappedf(pull_gap, 0.001) if pull_gap >= -1.0 else -1.0,
		"smoothness": smoothness_score(),
		"harsh_brakes": harsh_brake_count,
		"harsh_steers": harsh_steer_count,
		"events": events,
	}
