extends Control
## Dedicated multi-touch landscape mobile driving controls for Laneform (Web & Mobile).
## Features:
## - True per-finger tracking (simultaneous steer + gas/brake + blinker + look)
## - Slide-between steering (drag thumb smoothly between left & right without lifting)
## - Zero stuck inputs on touch cancel, focus loss, tab hide, pause, or menu return
## - Safe-area inset support (notches, rounded corners) via CSS env() on Web
## - Crisp portrait orientation prompt with fullscreen + landscape-lock button

const UITheme = preload("res://ui/theme.gd")

signal toggle_camera()
signal toggle_pause()
signal toggle_signal(dir: int)
signal toggle_hazard()
signal toggle_fullscreen()

var is_mobile_env := false
var active_mode := false # whether touch controls should render while driving
var portrait_blocked := false

# Live polled touch input states (0..1 or bool)
var steer_val := 0.0
var throttle_on := false
var brake_on := false
var look_l_on := false
var look_r_on := false
var sig_state := 0
var hazard_state := false
var gear_state := 1
var touch_scale := 1.0
var touch_opacity := 0.85

# Active touch tracking: touch_index -> button_id
var _touches: Dictionary = {}
var _safe_left := 16.0
var _safe_right := 16.0
var _safe_top := 10.0
var _safe_bottom := 14.0

# Visual button rects computed in viewport coordinates
var _rects: Dictionary = {}
var _rotate_overlay: ColorRect = null
var _fs_btn: Button = null
var _hud_layer_visible := false

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_mobile_env = _detect_mobile()
	_build_rotate_overlay()
	_query_safe_area()
	get_viewport().size_changed.connect(_on_resize)
	_on_resize()

static func _detect_mobile() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return true
	if OS.has_feature("web"):
		var res = JavaScriptBridge.eval("""
			(function(){
				var ua = navigator.userAgent || '';
				var mobileUA = /Android|iPhone|iPad|iPod|Mobile|HarmonyOS/i.test(ua);
				var coarse = window.matchMedia && window.matchMedia('(pointer: coarse)').matches;
				var touch = (navigator.maxTouchPoints || 0) > 1;
				return (mobileUA || (coarse && touch)) ? 1 : 0;
			})()
		""", true)
		return int(res) == 1
	return DisplayServer.is_touchscreen_available() and not OS.has_feature("pc")

func _query_safe_area():
	if OS.has_feature("web"):
		var txt = JavaScriptBridge.eval("""
			(function(){
				try {
					var el = document.createElement('div');
					el.style.cssText = 'position:fixed;left:env(safe-area-inset-left,0px);right:env(safe-area-inset-right,0px);top:env(safe-area-inset-top,0px);bottom:env(safe-area-inset-bottom,0px);pointer-events:none;visibility:hidden;';
					document.body.appendChild(el);
					var cs = getComputedStyle(el);
					var res = [parseFloat(cs.left)||0, parseFloat(cs.right)||0, parseFloat(cs.top)||0, parseFloat(cs.bottom)||0].join(',');
					el.remove();
					return res;
				} catch(e) { return '0,0,0,0'; }
			})()
		""", true)
		if txt is String:
			var parts: PackedStringArray = str(txt).split(",")
			if parts.size() == 4:
				_safe_left = maxf(16.0, float(parts[0]) + 10.0)
				_safe_right = maxf(16.0, float(parts[1]) + 10.0)
				_safe_top = maxf(10.0, float(parts[2]) + 8.0)
				_safe_bottom = maxf(14.0, float(parts[3]) + 10.0)
	else:
		var safe := DisplayServer.get_display_safe_area()
		var win_sz := DisplayServer.window_get_size()
		if win_sz.x > 0 and safe.size.x > 0:
			_safe_left = maxf(16.0, float(safe.position.x))
			_safe_right = maxf(16.0, float(win_sz.x - (safe.position.x + safe.size.x)))

func _build_rotate_overlay():
	_rotate_overlay = ColorRect.new()
	_rotate_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rotate_overlay.color = Color(0.035, 0.055, 0.072, 0.99)
	_rotate_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_rotate_overlay.visible = false

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vb.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vb.grow_vertical = Control.GROW_DIRECTION_BOTH
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 34)

	var icon_box := Control.new()
	icon_box.custom_minimum_size = Vector2(140, 140)
	icon_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_box.draw.connect(func():
		var c := icon_box.size * 0.5
		icon_box.draw_rect(Rect2(c.x - 28, c.y - 48, 56, 96), Color(0.176, 0.831, 0.627, 0.14), true)
		icon_box.draw_rect(Rect2(c.x - 28, c.y - 48, 56, 96), UITheme.ACCENT, false, 4.0)
		icon_box.draw_line(Vector2(c.x - 8, c.y + 38), Vector2(c.x + 8, c.y + 38), UITheme.ACCENT, 3.0)
		icon_box.draw_arc(c, 62.0, deg_to_rad(-65), deg_to_rad(30), 28, UITheme.ACCENT, 4.0, true)
		var tip := c + Vector2(cos(deg_to_rad(30)), sin(deg_to_rad(30))) * 62.0
		icon_box.draw_colored_polygon(PackedVector2Array([
			tip + Vector2(-4, 14), tip + Vector2(-14, -4), tip + Vector2(8, -2)
		]), UITheme.ACCENT)
	)
	vb.add_child(icon_box)

	var t := UITheme.label("请横屏握持手机", 60, UITheme.INK_PRIMARY, 700)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)

	var sub := UITheme.label("横屏可获得完整道路视野与双拇指驾驶布局", 32, UITheme.INK_SECONDARY, 400)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	_fs_btn = Button.new()
	_fs_btn.text = "进入全屏横屏"
	_fs_btn.custom_minimum_size = Vector2(420, 106)
	UITheme.style_button(_fs_btn, "primary", 36, 36, 20)
	_fs_btn.pressed.connect(func(): _request_landscape_fullscreen())
	vb.add_child(_fs_btn)

	_rotate_overlay.add_child(vb)
	add_child(_rotate_overlay)

func _request_landscape_fullscreen():
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""
			(function(){
				var el = document.documentElement;
				var p = el.requestFullscreen ? el.requestFullscreen() : (el.webkitRequestFullscreen ? el.webkitRequestFullscreen() : null);
				if (screen.orientation && screen.orientation.lock) {
					Promise.resolve(p).then(function(){
						screen.orientation.lock('landscape').catch(function(){});
					}).catch(function(){});
				}
			})()
		""", true)
	else:
		toggle_fullscreen.emit()

func set_enabled_mode(setting_mode: int, driving_visible: bool):
	# setting_mode: 0 auto, 1 always on, 2 always off
	var should_enable := (setting_mode == 1) or (setting_mode == 0 and is_mobile_env)
	active_mode = should_enable
	_hud_layer_visible = driving_visible and should_enable
	if not _hud_layer_visible:
		clear_all()
	_on_resize()
	queue_redraw()

func clear_all():
	_touches.clear()
	steer_val = 0.0
	throttle_on = false
	brake_on = false
	look_l_on = false
	look_r_on = false
	queue_redraw()

func sync_state(p_sig: int, p_hazard: bool, p_gear: int):
	if p_sig != sig_state or p_hazard != hazard_state or p_gear != gear_state:
		sig_state = p_sig
		hazard_state = p_hazard
		gear_state = p_gear
		if _hud_layer_visible:
			queue_redraw()

func set_touch_prefs(p_scale: float, p_opacity: float):
	var ns := clampf(p_scale, 0.80, 1.25)
	var no := clampf(p_opacity, 0.45, 1.0)
	if absf(ns - touch_scale) > 0.01 or absf(no - touch_opacity) > 0.01:
		touch_scale = ns
		touch_opacity = no
		_on_resize()
		queue_redraw()

func _on_resize():
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	portrait_blocked = active_mode and (vp.y > vp.x * 1.02)
	if _rotate_overlay != null:
		_rotate_overlay.visible = portrait_blocked
	if portrait_blocked:
		clear_all()

	# Ergonomic thumb-zone layout scaled for Godot expanded canvas_items + user scale preference
	var s := clampf(vp.y / 460.0, 0.92, 1.95) * touch_scale
	var pad_l := _safe_left + 16.0 * s
	var pad_r := _safe_right + 16.0 * s
	var pad_b := _safe_bottom + 14.0 * s
	var pad_t := _safe_top + 12.0 * s

	var steer_w := 96.0 * s
	var steer_h := 96.0 * s
	var gap := 14.0 * s
	# Left thumb cluster: Steer Left / Right + Turn signals above
	_rects["steer_l"] = Rect2(pad_l, vp.y - pad_b - steer_h, steer_w, steer_h)
	_rects["steer_r"] = Rect2(pad_l + steer_w + gap, vp.y - pad_b - steer_h, steer_w, steer_h)
	var sig_h := 52.0 * s
	var sig_y := vp.y - pad_b - steer_h - 12.0 * s - sig_h
	_rects["sig_l"] = Rect2(pad_l, sig_y, steer_w, sig_h)
	_rects["sig_r"] = Rect2(pad_l + steer_w + gap, sig_y, steer_w, sig_h)

	# Right thumb cluster: Brake / Throttle pedals + Look L/R + Hazard above
	var gas_w := 94.0 * s
	var gas_h := 124.0 * s
	var brk_w := 88.0 * s
	var brk_h := 92.0 * s
	_rects["throttle"] = Rect2(vp.x - pad_r - gas_w, vp.y - pad_b - gas_h, gas_w, gas_h)
	_rects["brake"] = Rect2(vp.x - pad_r - gas_w - gap - brk_w, vp.y - pad_b - brk_h, brk_w, brk_h)
	var lk_y := vp.y - pad_b - gas_h - 12.0 * s - sig_h
	var lk_w := 70.0 * s
	_rects["look_r"] = Rect2(vp.x - pad_r - lk_w, lk_y, lk_w, sig_h)
	_rects["look_l"] = Rect2(vp.x - pad_r - lk_w * 2.0 - 10.0 * s, lk_y, lk_w, sig_h)
	_rects["hazard"] = Rect2(vp.x - pad_r - lk_w * 2.0 - 10.0 * s - 60.0 * s - 10.0 * s, lk_y, 60.0 * s, sig_h)

	# Top-right compact utility pills (camera / pause / fullscreen)
	var util_h := 46.0 * s
	var util_w := 64.0 * s
	_rects["pause"] = Rect2(vp.x - pad_r - util_w, pad_t, util_w, util_h)
	_rects["camera"] = Rect2(vp.x - pad_r - util_w * 2.0 - 10.0 * s, pad_t, util_w, util_h)
	if OS.has_feature("web"):
		_rects["fs"] = Rect2(vp.x - pad_r - util_w * 3.0 - 20.0 * s, pad_t, util_w, util_h)
	else:
		_rects.erase("fs")
	queue_redraw()

func _hit(pos: Vector2) -> String:
	for k in _rects.keys():
		var r: Rect2 = _rects[k]
		if r.grow(8.0).has_point(pos):
			return k
	return ""

func _vibrate(ms: int = 12):
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("web"):
		Input.vibrate_handheld(ms)

func _input(e: InputEvent):
	if not _hud_layer_visible or portrait_blocked:
		return
	if e is InputEventScreenTouch:
		var st: InputEventScreenTouch = e
		if st.canceled:
			_touches.erase(st.index)
			_recompute()
			return
		if st.pressed:
			var id := _hit(st.position)
			if id != "":
				_touches[st.index] = id
				_on_tap_down(id)
				_recompute()
				get_viewport().set_input_as_handled()
		else:
			if _touches.has(st.index):
				_touches.erase(st.index)
				_recompute()
				get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		var sd: InputEventScreenDrag = e
		if _touches.has(sd.index):
			var prev_id: String = str(_touches[sd.index])
			# Allow smooth sliding between steer_l & steer_r or throttle & brake without lifting!
			if prev_id in ["steer_l", "steer_r"]:
				var nid := _hit(sd.position)
				if nid in ["steer_l", "steer_r"]:
					_touches[sd.index] = nid
				elif not (_rects["steer_l"].merge(_rects["steer_r"]).grow(28.0).has_point(sd.position)):
					_touches.erase(sd.index)
				_recompute()
			elif prev_id in ["throttle", "brake"]:
				var nid := _hit(sd.position)
				if nid in ["throttle", "brake"]:
					_touches[sd.index] = nid
				elif not (_rects["throttle"].merge(_rects["brake"]).grow(30.0).has_point(sd.position)):
					_touches.erase(sd.index)
				_recompute()
			elif prev_id in ["look_l", "look_r"]:
				var nid := _hit(sd.position)
				if nid != prev_id and not _rects[prev_id].grow(22.0).has_point(sd.position):
					_touches.erase(sd.index)
					_recompute()

func _on_tap_down(id: String):
	match id:
		"sig_l":
			_vibrate(14)
			toggle_signal.emit(-1)
		"sig_r":
			_vibrate(14)
			toggle_signal.emit(1)
		"hazard":
			_vibrate(18)
			toggle_hazard.emit()
		"camera":
			_vibrate(12)
			toggle_camera.emit()
		"pause":
			_vibrate(16)
			clear_all()
			toggle_pause.emit()
		"fs":
			_request_landscape_fullscreen()
		"steer_l", "steer_r", "throttle", "brake", "look_l", "look_r":
			_vibrate(8)

func _recompute():
	var sl := false; var sr := false
	var th := false; var br := false
	var ll := false; var lr := false
	for id in _touches.values():
		match str(id):
			"steer_l": sl = true
			"steer_r": sr = true
			"throttle": th = true
			"brake": br = true
			"look_l": ll = true
			"look_r": lr = true
	steer_val = float(int(sr) - int(sl))
	throttle_on = th
	brake_on = br
	look_l_on = ll
	look_r_on = lr
	queue_redraw()

func _is_held(id: String) -> bool:
	return _touches.values().has(id)

func _draw_pill(r: Rect2, label: String, active: bool, tint: Color, fsize: int = 16):
	var op := touch_opacity
	var bg := Color(tint.r, tint.g, tint.b, (0.58 if active else 0.0) * op) if active else Color(0.048, 0.078, 0.105, 0.68 * op)
	var bd := Color(tint.r, tint.g, tint.b, (0.96 if active else 0.56) * op)
	var sb := UITheme.box(bg, int(minf(r.size.x, r.size.y) * 0.24), bd, 3 if active else 2, 0, 0)
	draw_style_box(sb, r)
	var ink := Color(UITheme.INK_PRIMARY.r, UITheme.INK_PRIMARY.g, UITheme.INK_PRIMARY.b, minf(1.0, op + 0.14))
	var f := UITheme.font(700)
	var fs := int(fsize * clampf(r.size.y / 84.0, 0.90, 1.75))
	draw_string(f, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + fs * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, ink)

func _draw():
	if not _hud_layer_visible or portrait_blocked:
		return
	var sl_act := _is_held("steer_l")
	var sr_act := _is_held("steer_r")
	_draw_pill(_rects["steer_l"], "◀", sl_act, UITheme.ACCENT, 30)
	_draw_pill(_rects["steer_r"], "▶", sr_act, UITheme.ACCENT, 30)
	_draw_pill(_rects["sig_l"], "左灯", sig_state == -1, UITheme.AMBER, 24)
	_draw_pill(_rects["sig_r"], "右灯", sig_state == 1, UITheme.AMBER, 24)
	_draw_pill(_rects["throttle"], "油门" if gear_state > 0 else "回D", _is_held("throttle"), UITheme.ACCENT, 24)
	_draw_pill(_rects["brake"], "刹车" if gear_state > 0 else "倒车R", _is_held("brake"), UITheme.DANGER if gear_state > 0 else UITheme.AMBER, 24)
	_draw_pill(_rects["look_l"], "左看", _is_held("look_l"), UITheme.ACCENT, 22)
	_draw_pill(_rects["look_r"], "右看", _is_held("look_r"), UITheme.ACCENT, 22)
	_draw_pill(_rects["hazard"], "双闪", hazard_state, UITheme.DANGER, 22)
	_draw_pill(_rects["camera"], "视角", false, UITheme.INK_SECONDARY, 22)
	_draw_pill(_rects["pause"], "暂停", false, UITheme.INK_SECONDARY, 22)
	if _rects.has("fs"):
		_draw_pill(_rects["fs"], "全屏", false, UITheme.INK_SECONDARY, 22)
