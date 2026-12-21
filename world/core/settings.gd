extends Node
## Persistent settings, progress tracker, and rebindable input configuration for Jinxing V4.
## Resilient to missing, partial, or corrupted JSON files; writes atomically.

const SETTINGS_PATH := "user://jinxing_v4_settings.json"
const PROGRESS_PATH := "user://jinxing_v4_progress.json"

const RESOLUTIONS := [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

const FPS_CAPS := [0, 60, 90, 120, 144, 240]

const DEFAULT_KEYS := {
	"throttle": KEY_W,
	"brake": KEY_S,
	"steer_left": KEY_A,
	"steer_right": KEY_D,
	"handbrake": KEY_SPACE,
	"signal_left": KEY_Q,
	"signal_right": KEY_E,
	"look_left": KEY_Z,
	"look_right": KEY_C,
	"hazard": KEY_F,
	"camera_toggle": KEY_V,
	"aerial_assist": KEY_TAB,
	"headlights": KEY_L,
	"gear_toggle": KEY_X,
	"retry": KEY_R,
}

# Fixed secondary aliases for core driving so Arrows and WASD both work seamlessly.
const ARROW_ALIASES := {
	"throttle": KEY_UP,
	"brake": KEY_DOWN,
	"steer_left": KEY_LEFT,
	"steer_right": KEY_RIGHT,
}

const KEY_LABELS := {
	"throttle": "油门 / 前进",
	"brake": "刹车 / 停稳倒车",
	"steer_left": "左转",
	"steer_right": "右转",
	"handbrake": "急刹 / 驻车",
	"signal_left": "左转向灯",
	"signal_right": "右转向灯",
	"look_left": "左观察（辅助镜头）",
	"look_right": "右观察（辅助镜头）",
	"hazard": "危险报警灯（双闪）",
	"camera_toggle": "切换第一/第三人称",
	"aerial_assist": "俯视辅助（练习/自由）",
	"headlights": "近光灯",
	"gear_toggle": "前进/倒挡手动切换",
	"retry": "快速重试本段",
}

const KEY_ORDER := [
	"throttle", "brake", "steer_left", "steer_right", "handbrake",
	"signal_left", "signal_right", "look_left", "look_right", "hazard",
	"camera_toggle", "aerial_assist", "headlights", "gear_toggle", "retry",
]

signal settings_changed(section: String)
signal revert_tick(seconds_left: float)
signal display_reverted()

var data: Dictionary = {}
var progress: Dictionary = {}

# Display revert guard
var _pending_revert := false
var _revert_timer := 0.0
var _backup_display: Dictionary = {}

# Live key state helper
var _persist_enabled := true
var _active_settings_path := SETTINGS_PATH
var _active_progress_path := PROGRESS_PATH

func _init():
	data = _default_data()
	progress = _default_progress()

func _ready():
	load_all()

static func _default_data() -> Dictionary:
	return {
		"version": 4,
		"display": {
			"width": 1600,
			"height": 900,
			"window_mode": 0, # 0 windowed, 1 borderless fullscreen, 2 exclusive fullscreen
			"vsync": true,
			"fps_cap": 0,
			"quality": 1, # 0 流畅, 1 精细, 2 极致
			"atmosphere": 0, # 0 晴朗夏晨, 1 柔和多云, 2 午后暖阳
			"traffic_enabled": true,
			"traffic_mode": 1, # 0 关闭, 1 标准对向（考试公平）, 2 活跃交通（自由/练习含智能同向车流）
		},
		"driving": {
			"default_camera": 1, # 1 third-person chase (beginner friendly), 0 cockpit
			"steer_sensitivity": 1.0,
			"steer_return": 1.0,
			"throttle_response": 1.0,
			"brake_response": 1.0,
			"camera_sensitivity": 1.0,
			"auto_reverse": true,
		},
		"audio": {
			"master": 0.85,
			"engine": 0.72,
			"ambience": 0.55,
			"voice": 0.92,
			"ui": 0.75,
		},
		"assist": {
			"guide_level": 2, # 2 完整教学, 1 精简提示, 0 仅语音与路标
			"subtitles": true,
			"ui_scale": 1.0,
			"reduce_motion": false,
			"assisted_exam_default": false,
			"simple_mode": false,
			"touch_mode": 0, # 0 auto (on mobile), 1 always on, 2 always off
			"touch_scale": 1.0, # 0.8..1.25 mobile touch button scale
			"touch_opacity": 0.85, # 0.45..1.0 mobile touch button opacity
		},
		"keys": DEFAULT_KEYS.duplicate(),
	}

static func _default_progress() -> Dictionary:
	return {
		"version": 5,
		"best_exam_score": -1,
		"best_smoothness": -1,
		"best_pull_cm": -1.0,
		"exam_runs": 0,
		"exam_passes": 0,
		"segments": {}, # seg_id -> {passed: bool, best_s: float, best_score: int, attempts: int}
		"mistakes": {}, # seg_id -> fail count (for weak-spot practice recommendations)
		"last_segment": "S01_START",
	}

func load_all(custom_settings_path: String = "", custom_progress_path: String = ""):
	_active_settings_path = custom_settings_path if custom_settings_path != "" else SETTINGS_PATH
	_active_progress_path = custom_progress_path if custom_progress_path != "" else PROGRESS_PATH
	var sp := _active_settings_path
	var pp := _active_progress_path
	data = _default_data()
	var parsed = _read_json_safe(sp)
	if parsed is Dictionary:
		_merge_validated(parsed)
	progress = _default_progress()
	var pparsed = _read_json_safe(pp)
	if pparsed is Dictionary:
		progress["best_exam_score"] = clampi(int(pparsed.get("best_exam_score", -1)), -1, 100)
		progress["best_smoothness"] = clampi(int(pparsed.get("best_smoothness", -1)), -1, 100)
		progress["best_pull_cm"] = clampf(float(pparsed.get("best_pull_cm", -1.0)), -1.0, 200.0)
		progress["exam_runs"] = maxi(0, int(pparsed.get("exam_runs", 0)))
		progress["exam_passes"] = maxi(0, int(pparsed.get("exam_passes", 0)))
		var segs = pparsed.get("segments", {})
		if segs is Dictionary:
			var clean_segs := {}
			for k in segs.keys():
				var v = segs[k]
				if v is Dictionary:
					clean_segs[str(k)] = {
						"passed": bool(v.get("passed", false)),
						"best_s": maxf(0.0, float(v.get("best_s", 0.0))),
						"best_score": clampi(int(v.get("best_score", 100 if bool(v.get("passed", false)) else 0)), 0, 100),
						"attempts": maxi(0, int(v.get("attempts", 0))),
					}
			progress["segments"] = clean_segs
		var mks = pparsed.get("mistakes", {})
		if mks is Dictionary:
			var clean_m := {}
			for k in mks.keys():
				clean_m[str(k)] = maxi(0, int(mks[k]))
			progress["mistakes"] = clean_m
		var ls = str(pparsed.get("last_segment", "S01_START"))
		if ls != "":
			progress["last_segment"] = ls

func _read_json_safe(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var txt := f.get_as_text()
	f.close()
	if txt.strip_edges() == "":
		return null
	var j := JSON.new()
	if j.parse(txt) != OK:
		return null
	return j.data

func _write_json_atomic(path: String, payload: Dictionary) -> bool:
	if not _persist_enabled:
		return true
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_dst := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs_dst)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		var f2 := FileAccess.open(path, FileAccess.WRITE)
		if f2 == null:
			return false
		f2.store_string(JSON.stringify(payload, "\t"))
		f2.close()
		DirAccess.remove_absolute(abs_tmp)
	return true

func save_settings(custom_path: String = ""):
	_write_json_atomic(custom_path if custom_path != "" else _active_settings_path, data)

func save_progress(custom_path: String = ""):
	_write_json_atomic(custom_path if custom_path != "" else _active_progress_path, progress)

func _merge_validated(raw: Dictionary):
	if raw.get("display") is Dictionary:
		var d: Dictionary = raw["display"]
		data["display"]["width"] = clampi(int(d.get("width", 1600)), 800, 7680)
		data["display"]["height"] = clampi(int(d.get("height", 900)), 600, 4320)
		data["display"]["window_mode"] = clampi(int(d.get("window_mode", 0)), 0, 2)
		data["display"]["vsync"] = bool(d.get("vsync", true))
		var fc := int(d.get("fps_cap", 0))
		data["display"]["fps_cap"] = fc if fc in FPS_CAPS else 0
		data["display"]["quality"] = clampi(int(d.get("quality", 1)), 0, 2)
		data["display"]["atmosphere"] = clampi(int(d.get("atmosphere", 0)), 0, 2)
		var te := bool(d.get("traffic_enabled", true))
		data["display"]["traffic_enabled"] = te
		data["display"]["traffic_mode"] = clampi(int(d.get("traffic_mode", 1 if te else 0)), 0, 2)
	if raw.get("driving") is Dictionary:
		var dr: Dictionary = raw["driving"]
		data["driving"]["default_camera"] = 0 if int(dr.get("default_camera", 1)) == 0 else 1
		data["driving"]["steer_sensitivity"] = clampf(float(dr.get("steer_sensitivity", 1.0)), 0.6, 1.6)
		data["driving"]["steer_return"] = clampf(float(dr.get("steer_return", 1.0)), 0.6, 1.6)
		data["driving"]["throttle_response"] = clampf(float(dr.get("throttle_response", 1.0)), 0.6, 1.5)
		data["driving"]["brake_response"] = clampf(float(dr.get("brake_response", 1.0)), 0.6, 1.5)
		data["driving"]["camera_sensitivity"] = clampf(float(dr.get("camera_sensitivity", 1.0)), 0.5, 2.0)
		data["driving"]["auto_reverse"] = bool(dr.get("auto_reverse", true))
	if raw.get("audio") is Dictionary:
		var a: Dictionary = raw["audio"]
		for k in ["master", "engine", "ambience", "voice", "ui"]:
			data["audio"][k] = clampf(float(a.get(k, data["audio"][k])), 0.0, 1.0)
	if raw.get("assist") is Dictionary:
		var s: Dictionary = raw["assist"]
		data["assist"]["guide_level"] = clampi(int(s.get("guide_level", 2)), 0, 2)
		data["assist"]["subtitles"] = bool(s.get("subtitles", true))
		data["assist"]["ui_scale"] = clampf(float(s.get("ui_scale", 1.0)), 0.85, 1.35)
		data["assist"]["reduce_motion"] = bool(s.get("reduce_motion", false))
		data["assist"]["assisted_exam_default"] = bool(s.get("assisted_exam_default", false))
		data["assist"]["simple_mode"] = bool(s.get("simple_mode", false))
		data["assist"]["touch_mode"] = clampi(int(s.get("touch_mode", 0)), 0, 2)
		data["assist"]["touch_scale"] = clampf(float(s.get("touch_scale", 1.0)), 0.80, 1.25)
		data["assist"]["touch_opacity"] = clampf(float(s.get("touch_opacity", 0.85)), 0.45, 1.0)
	if raw.get("keys") is Dictionary:
		var ks: Dictionary = raw["keys"]
		for action in DEFAULT_KEYS.keys():
			if ks.has(action):
				var code := int(ks[action])
				if code > 0 and code != KEY_ESCAPE and code != KEY_ENTER and code != KEY_KP_ENTER:
					data["keys"][action] = code

func record_segment(seg_id: String, passed: bool, elapsed_s: float, score_val: int = 100, pull_gap_m: float = -1.0, smoothness: int = -1):
	if not progress["segments"].has(seg_id):
		progress["segments"][seg_id] = {"passed": false, "best_s": 0.0, "best_score": 0, "attempts": 0}
	var rec: Dictionary = progress["segments"][seg_id]
	rec["attempts"] = int(rec["attempts"]) + 1
	rec["best_score"] = maxi(int(rec.get("best_score", 0)), clampi(score_val, 0, 100))
	if passed:
		rec["passed"] = true
		if rec["best_s"] <= 0.0 or elapsed_s < float(rec["best_s"]):
			rec["best_s"] = snappedf(elapsed_s, 0.1)
	else:
		progress["mistakes"][seg_id] = int(progress["mistakes"].get(seg_id, 0)) + 1
	if pull_gap_m >= 0.0 and pull_gap_m <= 0.50:
		var cm := snappedf(pull_gap_m * 100.0, 0.1)
		if float(progress["best_pull_cm"]) < 0.0 or cm < float(progress["best_pull_cm"]):
			progress["best_pull_cm"] = cm
	if smoothness >= 0 and smoothness > int(progress["best_smoothness"]):
		progress["best_smoothness"] = smoothness
	progress["last_segment"] = seg_id
	save_progress()

func record_exam(score: int, passed: bool, is_assisted: bool, events_list: Array = [], pull_gap_m: float = -1.0, smoothness: int = -1):
	for ev in events_list:
		if not bool(ev.get("ok", true)):
			var sref := str(ev.get("segment_id", ""))
			if sref != "":
				progress["mistakes"][sref] = int(progress["mistakes"].get(sref, 0)) + 1
	if is_assisted:
		save_progress()
		return # Assisted exams never pollute standard simulation scores!
	progress["exam_runs"] = int(progress["exam_runs"]) + 1
	if passed:
		progress["exam_passes"] = int(progress["exam_passes"]) + 1
	if score > int(progress["best_exam_score"]):
		progress["best_exam_score"] = score
	if pull_gap_m >= 0.0 and pull_gap_m <= 0.50:
		var cm := snappedf(pull_gap_m * 100.0, 0.1)
		if float(progress["best_pull_cm"]) < 0.0 or cm < float(progress["best_pull_cm"]):
			progress["best_pull_cm"] = cm
	if smoothness >= 0 and smoothness > int(progress["best_smoothness"]):
		progress["best_smoothness"] = smoothness
	save_progress()

func get_recommended_segment(segments_list: Array) -> Dictionary:
	# Prioritize highest-mistake weak spot; otherwise first unpassed segment!
	var worst_id := ""
	var worst_n := 0
	for s in segments_list:
		var sid := str(s["id"])
		var m := int(progress["mistakes"].get(sid, 0))
		if m > worst_n:
			worst_n = m
			worst_id = sid
	if worst_id != "" and worst_n > 0:
		return {"id": worst_id, "reason": "薄弱环节 · 历史失误 %d 次" % worst_n}
	for s in segments_list:
		var sid := str(s["id"])
		if not get_segment_passed(sid):
			return {"id": sid, "reason": "推荐按序学习 · 尚未通过"}
	return {"id": "", "reason": "全 9 段均已掌握，可挑战标准模拟考试"}

func get_segment_passed(seg_id: String) -> bool:
	return bool(progress["segments"].get(seg_id, {}).get("passed", false))

func get_key(action: String) -> int:
	return int(data["keys"].get(action, DEFAULT_KEYS.get(action, 0)))

func key_name(action: String) -> String:
	var code := get_key(action)
	if code == 0:
		return "未绑定"
	return _format_keycode(code)

static func _format_keycode(code: int) -> String:
	match code:
		KEY_SPACE: return "Space"
		KEY_TAB: return "Tab"
		KEY_SHIFT: return "Shift"
		KEY_CTRL: return "Ctrl"
		KEY_ALT: return "Alt"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_BRACKETLEFT: return "["
		KEY_BRACKETRIGHT: return "]"
		_:
			var s := OS.get_keycode_string(code)
			return s if s != "" else ("Key%d" % code)

func key_labels_dict() -> Dictionary:
	var out := {}
	for k in DEFAULT_KEYS.keys():
		out[k] = key_name(k)
	return out

func find_key_conflict(action: String, new_code: int) -> String:
	if new_code == KEY_ESCAPE or new_code == KEY_ENTER or new_code == KEY_KP_ENTER:
		return "__SYSTEM__"
	for k in DEFAULT_KEYS.keys():
		if k != action and int(data["keys"][k]) == new_code:
			return k
	# Avoid clashing with fixed arrow aliases
	for k in ARROW_ALIASES.keys():
		if k != action and ARROW_ALIASES[k] == new_code:
			return k
	return ""

func rebind_key(action: String, new_code: int, swap_conflict: bool = false) -> bool:
	if not DEFAULT_KEYS.has(action):
		return false
	var conflict := find_key_conflict(action, new_code)
	if conflict == "__SYSTEM__":
		return false
	if conflict != "":
		if not swap_conflict:
			return false
		if ARROW_ALIASES.values().has(new_code):
			return false
		data["keys"][conflict] = int(data["keys"][action])
	data["keys"][action] = new_code
	save_settings()
	settings_changed.emit("keys")
	return true

func reset_keys():
	data["keys"] = DEFAULT_KEYS.duplicate()
	save_settings()
	settings_changed.emit("keys")

func reset_section(sec: String):
	var def := _default_data()
	if def.has(sec):
		data[sec] = def[sec].duplicate(true)
		save_settings()
		settings_changed.emit(sec)

func is_action_pressed(action: String) -> bool:
	var code := get_key(action)
	if code > 0 and Input.is_key_pressed(code):
		return true
	if ARROW_ALIASES.has(action) and Input.is_key_pressed(ARROW_ALIASES[action]):
		return true
	return false

func matches_event(action: String, keycode: int) -> bool:
	var code := get_key(action)
	if code > 0 and keycode == code:
		return true
	if ARROW_ALIASES.has(action) and keycode == ARROW_ALIASES[action]:
		return true
	return false

func apply_display_to_engine(win: Window):
	if win == null:
		return
	# Web browser owns canvas dimensions, DPR, and VSync via requestAnimationFrame.
	# Calling win.size = (1600, 900) on Web clips the WebGL viewport to the bottom-left corner!
	if OS.has_feature("web"):
		return
	var d: Dictionary = data["display"]
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if bool(d["vsync"]) else DisplayServer.VSYNC_DISABLED
	)
	Engine.max_fps = int(d["fps_cap"])
	if DisplayServer.get_name() == "headless":
		return
	var wm := int(d["window_mode"])
	if wm == 0:
		win.borderless = false
		win.mode = Window.MODE_WINDOWED
		var target := Vector2i(int(d["width"]), int(d["height"]))
		var screen_sz := DisplayServer.screen_get_usable_rect(win.current_screen).size
		if target.x > screen_sz.x or target.y > screen_sz.y:
			target = screen_sz
		win.size = target
		var pos := DisplayServer.screen_get_usable_rect(win.current_screen).position + (screen_sz - target) / 2
		win.position = pos
	elif wm == 1:
		win.mode = Window.MODE_FULLSCREEN
		win.borderless = true
	else:
		win.mode = Window.MODE_EXCLUSIVE_FULLSCREEN

func begin_display_change(new_disp: Dictionary, win: Window):
	_backup_display = data["display"].duplicate(true)
	for k in new_disp.keys():
		data["display"][k] = new_disp[k]
	apply_display_to_engine(win)
	_pending_revert = true
	_revert_timer = 15.0
	settings_changed.emit("display")

func confirm_display_change():
	if not _pending_revert:
		return
	_pending_revert = false
	_backup_display.clear()
	save_settings()

func revert_display_change(win: Window):
	if not _pending_revert:
		return
	_pending_revert = false
	data["display"] = _backup_display.duplicate(true)
	_backup_display.clear()
	apply_display_to_engine(win)
	settings_changed.emit("display")
	display_reverted.emit()

func tick_revert(real_dt: float, win: Window):
	if not _pending_revert:
		return
	_revert_timer -= real_dt
	if _revert_timer <= 0.0:
		revert_display_change(win)
	else:
		revert_tick.emit(_revert_timer)

func is_revert_pending() -> bool:
	return _pending_revert
