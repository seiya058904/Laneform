extends CanvasLayer
## Flagship UI Orchestrator for Jinxing V4.
## Clean single-responsibility screen state machine:
##   MAIN_MENU -> PRACTICE_HUB / EXAM_BRIEF / SETTINGS -> DRIVING <-> PAUSE -> RESULT
## All buttons are live, keyboard/mouse navigable, animated (respecting reduce_motion),
## and responsive across 1280x720, 1600x900, 1920x1080, and native 3840x2160.

const UITheme = preload("res://ui/theme.gd")
const RouteMap = preload("res://ui/route_map.gd")
const SpeedGauge = preload("res://ui/speed_gauge.gd")
const PullRadar = preload("res://ui/pull_radar.gd")

enum Screen { NONE, MAIN_MENU, PRACTICE_HUB, EXAM_BRIEF, PAUSE, SETTINGS, RESULT }

signal start_full_practice()
signal start_segment(seg_id: String, as_demo: bool)
signal start_free_drive()
signal start_demo(start_t: float)
signal start_exam(assisted: bool)
signal resume_drive()
signal retry_current()
signal next_segment()
signal watch_segment_demo()
signal open_main_menu()
signal quit_game()
signal demo_toggle_pause()
signal demo_cycle_rate()
signal demo_toggle_practice()
signal toggle_headlights()
signal toggle_camera()
signal apply_audio_now()
signal apply_driving_now()
signal apply_assist_now()
signal apply_quality_now(q: int)
signal apply_atmosphere_now(a: int)
signal apply_traffic_now(on: bool)
signal apply_traffic_mode_now(mode: int)
signal request_display_change(new_disp: Dictionary)
signal confirm_display_revert()
signal cancel_display_revert()
signal keybinds_changed()
signal ui_sound(clip_id: String)

var settings = null
var guide = null
var segments: Array = []
var screen: int = Screen.MAIN_MENU
var _prev_screen_before_settings: int = Screen.MAIN_MENU
var _is_in_drive := false
var _selected_seg_id := "S01_START"
var _pending_confirm_cb: Callable = Callable()
var _confirm_active := false
var _capturing_action := ""
var _conflict_action := ""
var _conflict_code := 0
var _active_tab := "display"
var _assist_exam_toggle := false
var _last_summary: Dictionary = {}
var _active_drive_kind := "" # "demo","free","practice","segment","exam"
var _active_has_next_seg := false
var _brief_tip_timer := 0.0
var _toast_timer := 0.0
var _toast_ok := true
var _reduce_motion := false
var _last_hud_update := 0.0

# Root controls
var root_ctrl := Control.new()
var screens: Dictionary = {}
var veil := ColorRect.new()

# Menu nodes
var menu_best_lbl: Label = null
var menu_first_btn: Button = null

# Practice hub nodes
var seg_grid: VBoxContainer = null
var hub_rec_bar: PanelContainer = null
var hub_rec_lbl: Label = null
var hub_rec_btn: Button = null
var _rec_seg_id := ""
var hub_map = null
var hub_title: Label = null
var hub_goal: Label = null
var hub_tip: Label = null
var hub_meta: Label = null
var hub_start_btn: Button = null
var hub_demo_btn: Button = null

# Exam brief nodes
var exam_assist_cb: CheckButton = null
var exam_note_lbl: Label = null

# Settings nodes
var settings_tab_btns: Dictionary = {}
var settings_body: VBoxContainer = null
var revert_banner: PanelContainer = null
var revert_lbl: Label = null
var pending_disp: Dictionary = {}

# Driving HUD nodes
var hud := Control.new()
var top_left_pill: PanelContainer = null
var hud_mode_lbl: Label = null
var hud_sub_lbl: Label = null
var hud_score_lbl: Label = null
var action_card: PanelContainer = null
var action_title: Label = null
var action_dist: Label = null
var action_desc: Label = null
var action_keys: Label = null
var action_prog_track: ColorRect = null
var action_prog_fill: ColorRect = null
var action_prog_lbl: Label = null
var zone_row: HBoxContainer = null
var zone_lbl: Label = null
var zone_track: ColorRect = null
var zone_fill: ColorRect = null
var zone_look_lbl: Label = null
var hold45_row: HBoxContainer = null
var hub_simple_cb: CheckButton = null
var hold45_lbl: Label = null
var hold45_fill: ColorRect = null
var straight_row: VBoxContainer = null
var straight_lbl: Label = null
var straight_marker: ColorRect = null
var pull_radar = null
var toast_panel: PanelContainer = null
var toast_lbl: Label = null
var start_tip_panel: PanelContainer = null
var start_tip_lbl: Label = null
var subtitle_panel: PanelContainer = null
var subtitle_lbl: Label = null
var progress_lbl: Label = null
var mini_keys_lbl: Label = null
var demo_bar: PanelContainer = null
var demo_pause_btn: Button = null
var demo_rate_btn: Button = null
var speed_gauge = null

# Pause nodes
var pause_mode_lbl: Label = null
var pause_seg_row: HBoxContainer = null
var pause_retry_btn: Button = null
var pause_demo_btn: Button = null

# Result nodes
var result_title: Label = null
var result_badge: Label = null
var result_score_lbl: Label = null
var result_meta_lbl: Label = null
var result_disclaimer_lbl: Label = null
var result_list: VBoxContainer = null
var result_retry_btn: Button = null
var result_next_btn: Button = null
var result_demo_btn: Button = null
var result_hub_btn: Button = null
var result_hint_lbl: Label = null

# Confirm modal
var confirm_overlay: ColorRect = null
var confirm_title: Label = null
var confirm_body: Label = null
var confirm_ok_btn: Button = null
var confirm_cancel_btn: Button = null

# Key capture modal
var capture_overlay: ColorRect = null
var capture_lbl: Label = null
var conflict_box: VBoxContainer = null
var conflict_lbl: Label = null
var conflict_swap_btn: Button = null

func setup(p_settings, p_guide, p_segments: Array):
	settings = p_settings
	guide = p_guide
	segments = p_segments
	layer = 10
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.theme = UITheme.build_app_theme()
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0, 0, 0, 0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	_build_hud()
	_build_main_menu()
	_build_practice_hub()
	_build_exam_brief()
	_build_pause_menu()
	_build_settings_screen()
	_build_result_screen()
	_build_revert_banner()
	_build_confirm_modal()
	_build_capture_modal()

	apply_assist_prefs()
	show_screen(Screen.MAIN_MENU)

func apply_assist_prefs():
	if settings == null:
		return
	_reduce_motion = bool(settings.data["assist"].get("reduce_motion", false))
	var sc := clampf(float(settings.data["assist"].get("ui_scale", 1.0)), 0.85, 1.35)
	get_viewport().content_scale_factor = sc
	if subtitle_panel != null and not bool(settings.data["assist"].get("subtitles", true)):
		subtitle_panel.visible = false

func _wire_btn(b: Button, cb: Callable, click_sfx: String = "ui_confirm"):
	b.pressed.connect(func():
		ui_sound.emit(click_sfx)
		cb.call()
	)
	b.mouse_entered.connect(func():
		if not b.disabled:
			ui_sound.emit("ui_hover")
	)
	b.focus_entered.connect(func():
		if not b.disabled:
			ui_sound.emit("ui_hover")
	)

func _animate_in(node: Control):
	if _reduce_motion or node == null:
		node.modulate.a = 1.0
		return
	node.modulate.a = 0.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 1.0, 0.16)

func flash_transition(mid_cb: Callable):
	if _reduce_motion:
		mid_cb.call()
		return
	var tw := create_tween()
	tw.tween_property(veil, "color:a", 0.55, 0.10)
	tw.tween_callback(mid_cb)
	tw.tween_property(veil, "color:a", 0.0, 0.14)

func show_screen(target: int, grab_focus: bool = true):
	screen = target
	for k in screens.keys():
		var ctrl: Control = screens[k]
		var show_it := (int(k) == target)
		ctrl.visible = show_it
		if show_it:
			_animate_in(ctrl)
	hud.visible = (target == Screen.NONE) or (target == Screen.PAUSE and _is_in_drive) or (target == Screen.RESULT and _is_in_drive)
	if target == Screen.PAUSE or target == Screen.RESULT:
		start_tip_panel.visible = false
		toast_panel.visible = false
		subtitle_panel.visible = false
		pull_radar.visible = false
		action_card.visible = false
	if target == Screen.MAIN_MENU:
		_refresh_main_menu()
		hud.visible = false
		if grab_focus and menu_first_btn:
			menu_first_btn.call_deferred("grab_focus")
	elif target == Screen.PRACTICE_HUB:
		_refresh_practice_hub()
		hud.visible = false
		if grab_focus and hub_start_btn:
			hub_start_btn.call_deferred("grab_focus")
	elif target == Screen.EXAM_BRIEF:
		hud.visible = false
		if exam_assist_cb:
			exam_assist_cb.set_pressed_no_signal(bool(settings.data["assist"].get("assisted_exam_default", false)))
			_assist_exam_toggle = exam_assist_cb.button_pressed
			_update_exam_note()
	elif target == Screen.SETTINGS:
		hud.visible = false
		_render_settings_tab(_active_tab)
	elif target == Screen.PAUSE:
		_refresh_pause_menu()
	elif target == Screen.NONE:
		pass

func set_drive_active(kind: String, has_next_seg: bool = false, tip_text: String = ""):
	_is_in_drive = true
	_active_drive_kind = kind
	_active_has_next_seg = has_next_seg
	if tip_text != "":
		start_tip_lbl.text = tip_text
		start_tip_panel.visible = true
		_brief_tip_timer = 6.5
	else:
		start_tip_panel.visible = false
		_brief_tip_timer = 0.0
	demo_bar.visible = (kind == "demo")
	show_screen(Screen.NONE)

func leave_drive_to_menu():
	_is_in_drive = false
	_active_drive_kind = ""
	demo_bar.visible = false
	start_tip_panel.visible = false
	toast_panel.visible = false
	subtitle_panel.visible = false
	show_screen(Screen.MAIN_MENU)

func show_toast(msg: String, is_ok: bool = true, duration: float = 3.2):
	toast_lbl.text = msg
	toast_lbl.add_theme_color_override("font_color", UITheme.ACCENT if is_ok else UITheme.DANGER)
	toast_panel.add_theme_stylebox_override("panel", UITheme.box(
		Color(0.04, 0.075, 0.095, 0.90), 9,
		UITheme.ACCENT if is_ok else UITheme.DANGER, 1, 18, 9
	))
	toast_panel.visible = true
	_toast_timer = duration
	_toast_ok = is_ok

func set_subtitle(text: String, active: bool):
	if settings == null or not bool(settings.data["assist"].get("subtitles", true)):
		subtitle_panel.visible = false
		return
	if active and text != "":
		subtitle_lbl.text = text
		subtitle_panel.visible = true
	else:
		subtitle_panel.visible = false

func is_capturing_key() -> bool:
	return _capturing_action != ""

func is_modal_open() -> bool:
	return _confirm_active or _capturing_action != "" or screen != Screen.NONE

func handle_global_key(e: InputEventKey) -> bool:
	# Intercept key capture modal first
	if _capturing_action != "":
		if e.pressed and not e.echo:
			if e.keycode == KEY_ESCAPE:
				_close_capture()
			else:
				_try_bind_key(_capturing_action, e.keycode)
		return true
	if _confirm_active:
		if e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			_close_confirm()
		return true
	if e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		match screen:
			Screen.NONE:
				if _is_in_drive:
					ui_sound.emit("ui_back")
					show_screen(Screen.PAUSE)
					return true
			Screen.PAUSE:
				ui_sound.emit("ui_confirm")
				show_screen(Screen.NONE)
				resume_drive.emit()
				return true
			Screen.SETTINGS:
				ui_sound.emit("ui_back")
				if _prev_screen_before_settings == Screen.PAUSE:
					show_screen(Screen.PAUSE)
				else:
					show_screen(Screen.MAIN_MENU)
				return true
			Screen.PRACTICE_HUB, Screen.EXAM_BRIEF:
				ui_sound.emit("ui_back")
				show_screen(Screen.MAIN_MENU)
				return true
			Screen.RESULT:
				if _active_drive_kind == "segment":
					show_screen(Screen.PRACTICE_HUB)
				else:
					open_main_menu.emit()
				return true
	return false

# === MAIN MENU ===
func _build_main_menu():
	var wrap := Control.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.add_child(wrap)
	screens[Screen.MAIN_MENU] = wrap

	# Silky horizontal gradient scrim (smooth alpha fade from left edge across 68% width)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.34, 0.56, 1.0])
	grad.colors = PackedColorArray([
		Color(0.024, 0.042, 0.056, 0.88),
		Color(0.024, 0.042, 0.056, 0.72),
		Color(0.024, 0.042, 0.056, 0.24),
		Color(0.024, 0.042, 0.056, 0.0),
	])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 512
	gtex.height = 8
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	bg.offset_right = 1080
	bg.texture = gtex
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bg)

	var edge_line := ColorRect.new()
	edge_line.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	edge_line.offset_left = 0
	edge_line.offset_right = 4
	edge_line.color = UITheme.ACCENT
	edge_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(edge_line)

	var rail := VBoxContainer.new()
	rail.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	rail.grow_vertical = Control.GROW_DIRECTION_BOTH
	rail.offset_left = 68
	rail.offset_right = 492
	rail.add_theme_constant_override("separation", 18)
	wrap.add_child(rail)

	var badge := UITheme.label("LANEFORM V5  ·  REAL-ROUTE DRIVING SIMULATOR", 12, UITheme.ACCENT, 700)
	rail.add_child(badge)

	var title := UITheme.label("Laneform", 56, UITheme.INK_PRIMARY, 700)
	rail.add_child(title)

	var sub := UITheme.label("金星西路 · 北京大兴东方时尚驾校总校 · 2.6 km 实景复刻\n简单上手 · 分段精练 · 真实判定规则", 15, UITheme.INK_SECONDARY, 400)
	sub.add_theme_constant_override("line_spacing", 5)
	rail.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	rail.add_child(spacer)

	# Strictly two core gameplay entries + Settings + Quit!
	var btn_practice := Button.new()
	btn_practice.text = "  驾驶练习"
	btn_practice.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_practice.custom_minimum_size = Vector2(360, 58)
	UITheme.style_button(btn_practice, "hero_menu", 20, 24, 14)
	_wire_btn(btn_practice, func(): show_screen(Screen.PRACTICE_HUB))
	rail.add_child(btn_practice)
	menu_first_btn = btn_practice

	var btn_exam := Button.new()
	btn_exam.text = "  模拟考试"
	btn_exam.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn_exam.custom_minimum_size = Vector2(360, 58)
	UITheme.style_button(btn_exam, "hero_menu", 20, 24, 14)
	_wire_btn(btn_exam, func(): show_screen(Screen.EXAM_BRIEF))
	rail.add_child(btn_exam)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 12)
	rail.add_child(sub_row)

	var btn_set := Button.new()
	btn_set.text = "设置"
	btn_set.custom_minimum_size = Vector2(174, 46)
	UITheme.style_button(btn_set, "secondary", 16, 18, 10)
	_wire_btn(btn_set, func():
		_prev_screen_before_settings = Screen.MAIN_MENU
		show_screen(Screen.SETTINGS)
	)
	sub_row.add_child(btn_set)

	var btn_quit := Button.new()
	btn_quit.text = "退出"
	btn_quit.custom_minimum_size = Vector2(174, 46)
	UITheme.style_button(btn_quit, "ghost", 16, 18, 10)
	_wire_btn(btn_quit, func(): quit_game.emit(), "ui_back")
	sub_row.add_child(btn_quit)

	# Keep keyboard ArrowDown from skipping Settings straight to Quit
	btn_practice.focus_neighbor_bottom = btn_practice.get_path_to(btn_exam)
	btn_exam.focus_neighbor_top = btn_exam.get_path_to(btn_practice)
	btn_exam.focus_neighbor_bottom = btn_exam.get_path_to(btn_set)
	btn_set.focus_neighbor_top = btn_set.get_path_to(btn_exam)
	btn_quit.focus_neighbor_top = btn_quit.get_path_to(btn_exam)
	btn_set.focus_neighbor_right = btn_set.get_path_to(btn_quit)
	btn_quit.focus_neighbor_left = btn_quit.get_path_to(btn_set)

	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(0, 10)
	rail.add_child(sp2)

	menu_best_lbl = UITheme.label("", 13, UITheme.INK_SECONDARY, 500)
	rail.add_child(menu_best_lbl)

	var foot := UITheme.label("↑↓ / 鼠标选择 · Enter 确认 · 游戏内按 Esc 暂停", 12, UITheme.INK_MUTED, 400)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	foot.offset_left = 68
	foot.offset_bottom = -28
	wrap.add_child(foot)

func _refresh_main_menu():
	if settings == null or menu_best_lbl == null:
		return
	var best: int = int(settings.progress.get("best_exam_score", -1))
	var best_pull: float = float(settings.progress.get("best_pull_cm", -1.0))
	var best_sm: int = int(settings.progress.get("best_smoothness", -1))
	var passed_segs := 0
	for s in segments:
		if settings.get_segment_passed(str(s["id"])):
			passed_segs += 1
	var best_txt := ("模拟考试最高分：%d 分" % best) if best >= 0 else "尚未完成标准模拟考试"
	var extra_parts := ["分段已通过：%d / %d" % [passed_segs, segments.size()]]
	if best_pull >= 0.0:
		extra_parts.append("最佳靠边：%.1f cm" % best_pull)
	if best_sm >= 0:
		extra_parts.append("最高平顺度：%d" % best_sm)
	menu_best_lbl.text = "%s   ·   %s" % [best_txt, "   ·   ".join(extra_parts)]

# === PRACTICE HUB ===
func _build_practice_hub():
	var wrap := ColorRect.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.color = UITheme.BG_SCRIM
	root_ctrl.add_child(wrap)
	screens[Screen.PRACTICE_HUB] = wrap

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 48)
	for side in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 34)
	wrap.add_child(margin)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_PANEL, 14, UITheme.BORDER_SOFT, 1, 28, 24))
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	# Header bar
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	vbox.add_child(header)

	var back_btn := Button.new()
	back_btn.text = "← 返回"
	UITheme.style_button(back_btn, "ghost", 15, 14, 8)
	_wire_btn(back_btn, func(): show_screen(Screen.MAIN_MENU), "ui_back")
	header.add_child(back_btn)

	var htitle := UITheme.label("驾驶练习中心", 26, UITheme.INK_PRIMARY, 700)
	header.add_child(htitle)

	var expand := Control.new()
	expand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(expand)

	# Quick simple-mode toggle right in Practice Hub for discoverability
	hub_simple_cb = CheckButton.new()
	hub_simple_cb.text = "简单模式(免观察)"
	hub_simple_cb.button_pressed = bool(settings.data["assist"].get("simple_mode", false)) if settings != null else false
	hub_simple_cb.tooltip_text = "开启后练习与辅助考试免除左右观察(Z/C)，保留转向灯与区间减速；不影响标准考试"
	hub_simple_cb.toggled.connect(func(on: bool):
		if settings != null:
			settings.data["assist"]["simple_mode"] = on
			apply_assist_now.emit()
			settings.save_settings()
	)
	header.add_child(hub_simple_cb)

	# Subordinate quick modes (Full Route / Free Drive / Auto Demo)
	var b_full := Button.new()
	b_full.text = "全程练习"
	UITheme.style_button(b_full, "primary", 15, 18, 9)
	_wire_btn(b_full, func(): start_full_practice.emit())
	header.add_child(b_full)

	var b_demo := Button.new()
	b_demo.text = "自动示范"
	UITheme.style_button(b_demo, "secondary", 15, 16, 9)
	_wire_btn(b_demo, func(): start_demo.emit(94.0))
	header.add_child(b_demo)

	var b_free := Button.new()
	b_free.text = "自由驾驶"
	UITheme.style_button(b_free, "secondary", 15, 16, 9)
	_wire_btn(b_free, func(): start_free_drive.emit())
	header.add_child(b_free)

	# Weak-spot / next recommended training strip
	hub_rec_bar = PanelContainer.new()
	hub_rec_bar.add_theme_stylebox_override("panel", UITheme.box(Color(0.075, 0.145, 0.135, 0.72), 10, Color(0.176, 0.831, 0.627, 0.45), 1, 16, 9))
	var rhb := HBoxContainer.new()
	rhb.add_theme_constant_override("separation", 12)
	hub_rec_lbl = UITheme.label("", 13, UITheme.INK_PRIMARY, 600)
	hub_rec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhb.add_child(hub_rec_lbl)
	hub_rec_btn = Button.new()
	hub_rec_btn.text = "立即强化"
	UITheme.style_button(hub_rec_btn, "primary", 13, 14, 6)
	_wire_btn(hub_rec_btn, func():
		if _rec_seg_id != "":
			start_segment.emit(_rec_seg_id, false)
	)
	rhb.add_child(hub_rec_btn)
	hub_rec_bar.add_child(rhb)
	vbox.add_child(hub_rec_bar)

	# Main split: Segment list (left) | Live route map & segment detail (right)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 22)
	vbox.add_child(split)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.05
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)

	seg_grid = VBoxContainer.new()
	seg_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seg_grid.add_theme_constant_override("separation", 8)
	scroll.add_child(seg_grid)

	# Detail column
	var detail := PanelContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_stretch_ratio = 1.0
	detail.add_theme_stylebox_override("panel", UITheme.box(Color(0.045, 0.068, 0.090, 0.85), 12, UITheme.BORDER_SOFT, 1, 20, 18))
	split.add_child(detail)

	var dbox := VBoxContainer.new()
	dbox.add_theme_constant_override("separation", 12)
	detail.add_child(dbox)

	hub_map = RouteMap.new()
	hub_map.custom_minimum_size = Vector2(0, 230)
	hub_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hub_map.load_from_guide(guide, segments)
	dbox.add_child(hub_map)

	hub_meta = UITheme.label("", 12, UITheme.ACCENT, 700)
	dbox.add_child(hub_meta)

	hub_title = UITheme.label("", 22, UITheme.INK_PRIMARY, 700)
	dbox.add_child(hub_title)

	hub_goal = UITheme.label("", 15, UITheme.INK_PRIMARY, 400)
	hub_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dbox.add_child(hub_goal)

	hub_tip = UITheme.label("", 13, UITheme.INK_SECONDARY, 400)
	hub_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dbox.add_child(hub_tip)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 12)
	dbox.add_child(act_row)

	hub_start_btn = Button.new()
	hub_start_btn.text = "开始练习此段"
	hub_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hub_start_btn.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(hub_start_btn, "primary", 16, 20, 12)
	_wire_btn(hub_start_btn, func(): start_segment.emit(_selected_seg_id, false))
	act_row.add_child(hub_start_btn)

	hub_demo_btn = Button.new()
	hub_demo_btn.text = "查看本段示范"
	hub_demo_btn.custom_minimum_size = Vector2(150, 48)
	UITheme.style_button(hub_demo_btn, "secondary", 15, 18, 12)
	_wire_btn(hub_demo_btn, func(): start_segment.emit(_selected_seg_id, true))
	act_row.add_child(hub_demo_btn)

func _refresh_practice_hub():
	for c in seg_grid.get_children():
		c.queue_free()
	if settings != null and hub_rec_bar != null:
		var rec: Dictionary = settings.get_recommended_segment(segments)
		_rec_seg_id = str(rec.get("id", ""))
		if _rec_seg_id != "":
			var rname := _rec_seg_id
			for seg in segments:
				if str(seg["id"]) == _rec_seg_id:
					rname = str(seg["name"])
					break
			hub_rec_lbl.text = "推荐训练：%s（%s）" % [rname, str(rec.get("reason", ""))]
			hub_rec_btn.visible = true
		else:
			hub_rec_lbl.text = str(rec.get("reason", ""))
			hub_rec_btn.visible = false
	var completed_ranges: Array = []
	var selected_seg: Dictionary = segments[0] if segments.size() > 0 else {}
	for i in segments.size():
		var seg: Dictionary = segments[i]
		var sid := str(seg["id"])
		var passed: bool = settings.get_segment_passed(sid) if settings else false
		if passed:
			completed_ranges.append([float(seg["map_t0"]), float(seg["map_t1"])])
		if sid == _selected_seg_id:
			selected_seg = seg
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 56)
		var status_mark := "  ✓ 已通过" if passed else ""
		btn.text = "%02d   %s   ·   %s%s" % [i + 1, str(seg["name"]), str(seg["subtitle"]), status_mark]
		UITheme.style_button(btn, "tab_active" if sid == _selected_seg_id else "secondary", 15, 16, 10)
		_wire_btn(btn, func():
			_selected_seg_id = sid
			_refresh_practice_hub()
		, "ui_hover")
		seg_grid.add_child(btn)
	if hub_map:
		hub_map.set_completed_ranges(completed_ranges)
		if not selected_seg.is_empty():
			hub_map.set_highlight(float(selected_seg["map_t0"]), float(selected_seg["map_t1"]))
	if not selected_seg.is_empty():
		var passed2: bool = settings.get_segment_passed(str(selected_seg["id"])) if settings else false
		hub_meta.text = "%s  ·  约 %d m  ·  %s" % [
			str(selected_seg.get("evidence", "视频实证")),
			int(selected_seg.get("distance_m", 0)),
			"已达标 ✓" if passed2 else "待练习"
		]
		hub_title.text = str(selected_seg["name"])
		hub_goal.text = "目标：" + str(selected_seg["goal"])
		hub_tip.text = "要点：" + str(selected_seg["tip"])

# === EXAM BRIEF ===
func _build_exam_brief():
	var wrap := ColorRect.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.color = UITheme.BG_SCRIM
	root_ctrl.add_child(wrap)
	screens[Screen.EXAM_BRIEF] = wrap

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(640, 0)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_PANEL, 14, UITheme.BORDER_SOFT, 1, 32, 26))
	wrap.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	vbox.add_child(UITheme.label("模拟考试说明", 28, UITheme.INK_PRIMARY, 700))
	vbox.add_child(UITheme.label("完整 2.6 km 金星西路科目三路线 · 17 项判定规则", 14, UITheme.ACCENT, 600))

	var body := UITheme.label(
		"• 转向灯开启时间须严格大于 3.0 秒后再执行转弯或变道。\n" +
		"• 全程限速 60 km/h，学校区域限速 30 km/h；禁止闯红灯及碰撞。\n" +
		"• 人行横道、公交车站、路口等无语音口令项目须主动减速并观察。\n" +
		"• 直线行驶 100 m 内横向偏移 ≤±30 cm；掉头须提前进入最左第 1 车道。\n" +
		"• 听到靠边停车口令后再开右灯，100 m 内停稳并开启双闪。",
		15, UITheme.INK_PRIMARY, 400
	)
	body.add_theme_constant_override("line_spacing", 6)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(body)

	var disclaimer := PanelContainer.new()
	disclaimer.add_theme_stylebox_override("panel", UITheme.box(UITheme.AMBER_SOFT, 8, UITheme.AMBER, 1, 14, 10))
	var dlbl := UITheme.label("评分说明：本游戏采用 100 分制模拟评分体系（≥90 分合格）。具体扣分、45 km/h 保持 5 秒及靠边停车 30 cm 容差来自用户训练经验/模拟器设定，并非经核验的官方精确标准。", 13, UITheme.INK_PRIMARY, 400)
	dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disclaimer.add_child(dlbl)
	vbox.add_child(disclaimer)

	exam_assist_cb = CheckButton.new()
	exam_assist_cb.text = " 开启辅助引导（标为“辅助模拟考试”，不计入标准最高分）"
	exam_assist_cb.add_theme_font_override("font", UITheme.font(500))
	exam_assist_cb.add_theme_font_size_override("font_size", 14)
	exam_assist_cb.toggled.connect(func(on: bool):
		_assist_exam_toggle = on
		_update_exam_note()
	)
	vbox.add_child(exam_assist_cb)

	exam_note_lbl = UITheme.label("", 13, UITheme.INK_SECONDARY, 400)
	vbox.add_child(exam_note_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)

	var cancel_btn := Button.new()
	cancel_btn.text = "返回"
	cancel_btn.custom_minimum_size = Vector2(130, 48)
	UITheme.style_button(cancel_btn, "secondary", 16, 18, 10)
	_wire_btn(cancel_btn, func(): show_screen(Screen.MAIN_MENU), "ui_back")
	row.add_child(cancel_btn)

	var start_btn := Button.new()
	start_btn.text = "开始模拟考试"
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(start_btn, "primary", 17, 22, 10)
	_wire_btn(start_btn, func(): start_exam.emit(_assist_exam_toggle))
	row.add_child(start_btn)

func _update_exam_note():
	if exam_note_lbl == null:
		return
	if _assist_exam_toggle:
		exam_note_lbl.text = "当前模式：辅助模拟考试（显示地面引导箭头与提前提示，成绩单独标注）"
		exam_note_lbl.add_theme_color_override("font_color", UITheme.AMBER)
	else:
		exam_note_lbl.text = "当前模式：标准模拟考试（关闭答案式引导，仅保留真实口令与路标）"
		exam_note_lbl.add_theme_color_override("font_color", UITheme.ACCENT)

# === PAUSE MENU ===
func _build_pause_menu():
	var wrap := ColorRect.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.color = UITheme.BG_SCRIM
	root_ctrl.add_child(wrap)
	screens[Screen.PAUSE] = wrap

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(400, 0)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_PANEL, 14, UITheme.BORDER_SOFT, 1, 28, 24))
	wrap.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	vbox.add_child(UITheme.label("已暂停", 26, UITheme.INK_PRIMARY, 700))
	pause_mode_lbl = UITheme.label("", 13, UITheme.ACCENT, 600)
	vbox.add_child(pause_mode_lbl)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(sp)

	var b_resume := Button.new()
	b_resume.text = "继续驾驶"
	b_resume.custom_minimum_size = Vector2(0, 46)
	UITheme.style_button(b_resume, "primary", 16, 18, 10)
	_wire_btn(b_resume, func():
		show_screen(Screen.NONE)
		resume_drive.emit()
	)
	vbox.add_child(b_resume)

	pause_retry_btn = Button.new()
	pause_retry_btn.text = "重新开始本段"
	pause_retry_btn.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(pause_retry_btn, "secondary", 15, 18, 10)
	_wire_btn(pause_retry_btn, func():
		if _active_drive_kind == "exam":
			_ask_confirm("放弃当前考试并重开？", "当前模拟考试进度和已判定项将会清空。", func(): retry_current.emit())
		else:
			retry_current.emit()
	)
	vbox.add_child(pause_retry_btn)

	pause_seg_row = HBoxContainer.new()
	pause_seg_row.add_theme_constant_override("separation", 8)
	vbox.add_child(pause_seg_row)

	var b_segs := Button.new()
	b_segs.text = "选择段落"
	b_segs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(b_segs, "secondary", 14, 14, 9)
	_wire_btn(b_segs, func(): show_screen(Screen.PRACTICE_HUB))
	pause_seg_row.add_child(b_segs)

	pause_demo_btn = Button.new()
	pause_demo_btn.text = "看本段示范"
	pause_demo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(pause_demo_btn, "secondary", 14, 14, 9)
	_wire_btn(pause_demo_btn, func(): watch_segment_demo.emit())
	pause_seg_row.add_child(pause_demo_btn)

	var b_set := Button.new()
	b_set.text = "设置"
	b_set.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(b_set, "secondary", 15, 18, 10)
	_wire_btn(b_set, func():
		_prev_screen_before_settings = Screen.PAUSE
		show_screen(Screen.SETTINGS)
	)
	vbox.add_child(b_set)

	var b_menu := Button.new()
	b_menu.text = "返回主菜单"
	b_menu.custom_minimum_size = Vector2(0, 42)
	UITheme.style_button(b_menu, "ghost", 15, 18, 9)
	_wire_btn(b_menu, func():
		if _active_drive_kind == "exam" or _active_drive_kind == "practice":
			_ask_confirm("返回主菜单？", "当前未完成的驾驶进度不会被保留为成绩。", func(): open_main_menu.emit())
		else:
			open_main_menu.emit()
	, "ui_back")
	vbox.add_child(b_menu)

	var b_quit := Button.new()
	b_quit.text = "退出游戏"
	b_quit.custom_minimum_size = Vector2(0, 40)
	UITheme.style_button(b_quit, "ghost", 14, 18, 8)
	_wire_btn(b_quit, func():
		if _active_drive_kind == "exam":
			_ask_confirm("退出游戏？", "当前模拟考试尚未结束，退出后将丢失本次进度。", func(): quit_game.emit())
		else:
			quit_game.emit()
	, "ui_back")
	vbox.add_child(b_quit)

func _refresh_pause_menu():
	var map_names := {"demo": "自动示范", "free": "自由驾驶", "practice": "全程练习", "segment": "分段练习", "exam": "模拟考试"}
	pause_mode_lbl.text = "当前模式：" + str(map_names.get(_active_drive_kind, "驾驶中"))
	pause_seg_row.visible = (_active_drive_kind == "segment" or _active_drive_kind == "practice")
	pause_demo_btn.visible = (_active_drive_kind == "segment" or _active_drive_kind == "practice")
	pause_retry_btn.text = "重新开始考试" if _active_drive_kind == "exam" else "重新开始本段"

# === SETTINGS SCREEN ===
func _build_settings_screen():
	var wrap := ColorRect.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.color = UITheme.BG_SCRIM
	root_ctrl.add_child(wrap)
	screens[Screen.SETTINGS] = wrap

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 80)
	for side in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 40)
	wrap.add_child(margin)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_PANEL, 14, UITheme.BORDER_SOFT, 1, 28, 22))
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)

	var back_btn := Button.new()
	back_btn.text = "← 返回"
	UITheme.style_button(back_btn, "ghost", 15, 14, 8)
	_wire_btn(back_btn, func():
		if _prev_screen_before_settings == Screen.PAUSE:
			show_screen(Screen.PAUSE)
		else:
			show_screen(Screen.MAIN_MENU)
	, "ui_back")
	hdr.add_child(back_btn)
	hdr.add_child(UITheme.label("设置", 26, UITheme.INK_PRIMARY, 700))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vbox.add_child(tabs)

	for pair in [["display","显示"],["driving","驾驶"],["audio","音频"],["keys","操作"],["assist","辅助"]]:
		var tb := Button.new()
		tb.text = pair[1]
		tb.custom_minimum_size = Vector2(96, 38)
		var tid: String = pair[0]
		UITheme.style_button(tb, "tab_active" if tid == _active_tab else "tab", 15, 14, 8)
		_wire_btn(tb, func():
			_active_tab = tid
			_render_settings_tab(tid)
		, "ui_hover")
		tabs.add_child(tb)
		settings_tab_btns[tid] = tb

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	settings_body = VBoxContainer.new()
	settings_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_body.add_theme_constant_override("separation", 12)
	scroll.add_child(settings_body)

func _render_settings_tab(tab_id: String):
	for tid in settings_tab_btns.keys():
		UITheme.style_button(settings_tab_btns[tid], "tab_active" if tid == tab_id else "tab", 15, 14, 8)
	for c in settings_body.get_children():
		c.queue_free()
	if settings == null:
		return
	match tab_id:
		"display": _build_tab_display()
		"driving": _build_tab_driving()
		"audio": _build_tab_audio()
		"keys": _build_tab_keys()
		"assist": _build_tab_assist()

func _add_setting_row(label_txt: String, hint_txt: String, control: Control):
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	left.add_child(UITheme.label(label_txt, 15, UITheme.INK_PRIMARY, 600))
	if hint_txt != "":
		left.add_child(UITheme.label(hint_txt, 12, UITheme.INK_MUTED, 400))
	row.add_child(left)
	row.add_child(control)
	settings_body.add_child(row)

func _add_slider(val: float, mn: float, mx: float, step: float, fmt: String, on_change: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var sl := HSlider.new()
	sl.min_value = mn; sl.max_value = mx; sl.step = step; sl.value = val
	sl.custom_minimum_size = Vector2(210, 24)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lbl := UITheme.label(fmt % val, 14, UITheme.ACCENT, 600)
	lbl.custom_minimum_size = Vector2(58, 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sl.value_changed.connect(func(v: float):
		lbl.text = fmt % v
		on_change.call(v)
	)
	hb.add_child(sl)
	hb.add_child(lbl)
	return hb

func _build_tab_display():
	var d: Dictionary = settings.data["display"]
	pending_disp = d.duplicate(true)

	if OS.has_feature("web"):
		var b_fs := Button.new()
		b_fs.text = "切换全屏模式"
		UITheme.style_button(b_fs, "secondary", 14, 16, 8)
		_wire_btn(b_fs, func():
			JavaScriptBridge.eval("document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen().catch(function(){})", true)
		)
		_add_setting_row("全屏显示", "网页版自动适配浏览器窗口与高 DPI 分辨率", b_fs)
	else:
		var opt_res := OptionButton.new()
		opt_res.custom_minimum_size = Vector2(210, 36)
		var cur_idx := 1
		for i in settings.RESOLUTIONS.size():
			var rv: Vector2i = settings.RESOLUTIONS[i]
			opt_res.add_item("%d × %d" % [rv.x, rv.y], i)
			if rv.x == int(d["width"]) and rv.y == int(d["height"]):
				cur_idx = i
		opt_res.selected = cur_idx
		opt_res.item_selected.connect(func(idx: int):
			var rv: Vector2i = settings.RESOLUTIONS[idx]
			pending_disp["width"] = rv.x
			pending_disp["height"] = rv.y
		)
		_add_setting_row("分辨率", "窗口模式下生效；点击下方“应用显示设置”确认", opt_res)

		var opt_wm := OptionButton.new()
		opt_wm.custom_minimum_size = Vector2(210, 36)
		for i in ["窗口模式", "无边框全屏", "独占全屏"]:
			opt_wm.add_item(i)
		opt_wm.selected = int(d["window_mode"])
		opt_wm.item_selected.connect(func(idx: int): pending_disp["window_mode"] = idx)
		_add_setting_row("显示模式", "切换后 15 秒未确认将自动回退", opt_wm)

		var cb_vs := CheckButton.new()
		cb_vs.button_pressed = bool(d["vsync"])
		cb_vs.toggled.connect(func(on: bool):
			settings.data["display"]["vsync"] = on
			pending_disp["vsync"] = on
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED)
			settings.save_settings()
		)
		_add_setting_row("垂直同步（VSync）", "消除画面撕裂（即时生效）", cb_vs)

		var opt_fps := OptionButton.new()
		opt_fps.custom_minimum_size = Vector2(210, 36)
		var fps_sel := 0
		for i in settings.FPS_CAPS.size():
			var fc: int = settings.FPS_CAPS[i]
			opt_fps.add_item("无限制" if fc == 0 else ("%d FPS" % fc), i)
			if fc == int(d["fps_cap"]): fps_sel = i
		opt_fps.selected = fps_sel
		opt_fps.item_selected.connect(func(idx: int):
			var fc: int = settings.FPS_CAPS[idx]
			settings.data["display"]["fps_cap"] = fc
			pending_disp["fps_cap"] = fc
			Engine.max_fps = fc
			settings.save_settings()
		)
		_add_setting_row("帧率上限", "限制最高渲染帧率以降低功耗与噪声（即时生效）", opt_fps)

	var opt_q := OptionButton.new()
	opt_q.custom_minimum_size = Vector2(210, 36)
	var q_labels: Array = ["流畅（省电 / 轻阴影）", "精细（推荐 / 标准阴影）", "高画质（远距阴影）"] if OS.has_feature("web") else ["流畅（省电 / FXAA）", "精细（等画质基准 / MSAA 2×）", "极致（影视光影 / MSAA 4× / SSIL+SSR）"]
	for n in q_labels:
		opt_q.add_item(n)
	opt_q.selected = int(d["quality"])
	opt_q.item_selected.connect(func(idx: int):
		settings.data["display"]["quality"] = idx
		pending_disp["quality"] = idx
		apply_quality_now.emit(idx)
		settings.save_settings()
	)
	_add_setting_row("画质预设", "保留分层网格与后视镜轮询优化，精细档支持同条件性能对照（即时生效）", opt_q)

	var opt_atm := OptionButton.new()
	opt_atm.custom_minimum_size = Vector2(210, 36)
	for n in ["晴朗夏晨（默认实景）", "柔和多云（原版风格）", "午后暖阳（金色余晖）"]:
		opt_atm.add_item(n)
	opt_atm.selected = int(d.get("atmosphere", 0))
	opt_atm.item_selected.connect(func(idx: int):
		settings.data["display"]["atmosphere"] = idx
		pending_disp["atmosphere"] = idx
		apply_atmosphere_now.emit(idx)
		settings.save_settings()
	)
	_add_setting_row("天气与光照氛围", "基于 CC0 真实天空光照，不影响科目三标准考试规则（即时生效）", opt_atm)

	var opt_tr := OptionButton.new()
	opt_tr.custom_minimum_size = Vector2(210, 36)
	for n in ["关闭车流", "标准对向（考试公平）", "活跃交通（自由/练习含智能同向车）"]:
		opt_tr.add_item(n)
	var cur_tm := int(d.get("traffic_mode", 1 if bool(d.get("traffic_enabled", true)) else 0))
	opt_tr.selected = cur_tm
	opt_tr.item_selected.connect(func(idx: int):
		settings.data["display"]["traffic_mode"] = idx
		settings.data["display"]["traffic_enabled"] = idx > 0
		apply_traffic_mode_now.emit(idx)
		settings.save_settings()
	)
	_add_setting_row("道路车流模拟", "含红绿灯礼让与车距保持；标准模拟考试始终强制隔离同向干扰", opt_tr)

	if not OS.has_feature("web"):
		var apply_row := HBoxContainer.new()
		apply_row.add_theme_constant_override("separation", 12)
		var b_apply := Button.new()
		b_apply.text = "应用分辨率 / 窗口模式"
		UITheme.style_button(b_apply, "primary", 15, 20, 10)
		_wire_btn(b_apply, func(): request_display_change.emit(pending_disp.duplicate(true)))
		apply_row.add_child(b_apply)
		settings_body.add_child(apply_row)

func _build_tab_driving():
	var dr: Dictionary = settings.data["driving"]
	var opt_cam := OptionButton.new()
	opt_cam.custom_minimum_size = Vector2(210, 36)
	opt_cam.add_item("驾驶席（第一人称）")
	opt_cam.add_item("跟车（第三人称 · 新手推荐）")
	opt_cam.selected = int(dr["default_camera"])
	opt_cam.item_selected.connect(func(idx: int):
		settings.data["driving"]["default_camera"] = idx
		apply_driving_now.emit()
		settings.save_settings()
	)
	_add_setting_row("默认视角", "练习与考试起步时的视角，行驶中可随时按 [%s] 切换" % settings.key_name("camera_toggle"), opt_cam)

	_add_setting_row("键盘转向灵敏度", "控制转向输入速率与幅度响应", _add_slider(float(dr["steer_sensitivity"]), 0.6, 1.6, 0.05, "%.2f×", func(v):
		settings.data["driving"]["steer_sensitivity"] = v; apply_driving_now.emit(); settings.save_settings()))
	_add_setting_row("转向自动回正", "松开方向键后方向盘回正快慢", _add_slider(float(dr["steer_return"]), 0.6, 1.6, 0.05, "%.2f×", func(v):
		settings.data["driving"]["steer_return"] = v; apply_driving_now.emit(); settings.save_settings()))
	_add_setting_row("油门响应曲线", "柔和起步或更直接的加速响应", _add_slider(float(dr["throttle_response"]), 0.6, 1.5, 0.05, "%.2f×", func(v):
		settings.data["driving"]["throttle_response"] = v; apply_driving_now.emit(); settings.save_settings()))
	_add_setting_row("制动响应曲线", "轻踩减速控制精度", _add_slider(float(dr["brake_response"]), 0.6, 1.5, 0.05, "%.2f×", func(v):
		settings.data["driving"]["brake_response"] = v; apply_driving_now.emit(); settings.save_settings()))
	_add_setting_row("镜头环视灵敏度", "鼠标右键拖动环视速度", _add_slider(float(dr["camera_sensitivity"]), 0.5, 2.0, 0.1, "%.1f×", func(v):
		settings.data["driving"]["camera_sensitivity"] = v; apply_driving_now.emit(); settings.save_settings()))

	var cb_rev := CheckButton.new()
	cb_rev.button_pressed = bool(dr["auto_reverse"])
	cb_rev.toggled.connect(func(on: bool):
		settings.data["driving"]["auto_reverse"] = on
		apply_driving_now.emit()
		settings.save_settings()
	)
	_add_setting_row("停稳后自动倒车", "车辆完全停稳后继续长按刹车键进入倒挡（高速制动绝不会误挂 R）", cb_rev)

	var rst := Button.new()
	rst.text = "恢复驾驶默认设置"
	UITheme.style_button(rst, "secondary", 14, 16, 8)
	_wire_btn(rst, func():
		settings.reset_section("driving")
		apply_driving_now.emit()
		_render_settings_tab("driving")
	)
	settings_body.add_child(rst)

func _build_tab_audio():
	var a: Dictionary = settings.data["audio"]
	for entry in [
		["master", "总音量", "控制全部声音输出"],
		["engine", "发动机与胎噪", "引擎轰鸣、轮胎滚动、路缘与碰撞音效"],
		["ambience", "环境与风噪", "车外风声、道路氛围及桥下声学变化"],
		["voice", "教学语音与口令", "离线中文语音播报与考前提示"],
		["ui", "界面反馈音", "按钮悬停、点击、通过与失误提示音"],
	]:
		var key: String = entry[0]
		_add_setting_row(entry[1], entry[2], _add_slider(float(a[key]) * 100.0, 0.0, 100.0, 5.0, "%d%%", func(v):
			settings.data["audio"][key] = v / 100.0
			apply_audio_now.emit()
			settings.save_settings()
		))

func _build_tab_keys():
	var tip := UITheme.label("方向键（↑↓←→）始终与油门/刹车/转向联动；点击按钮后按下新键即可重绑定。", 13, UITheme.INK_SECONDARY, 400)
	settings_body.add_child(tip)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 10)
	for action in settings.KEY_ORDER:
		var act_id: String = action
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", UITheme.box(Color(1, 1, 1, 0.04), 8, UITheme.BORDER_SOFT, 1, 14, 7))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var lbl := UITheme.label(str(settings.KEY_LABELS.get(act_id, act_id)), 14, UITheme.INK_PRIMARY, 500)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var btn := Button.new()
		btn.text = settings.key_name(act_id)
		btn.custom_minimum_size = Vector2(106, 32)
		UITheme.style_button(btn, "secondary", 13, 12, 5)
		_wire_btn(btn, func(): _open_capture(act_id))
		row.add_child(lbl)
		row.add_child(btn)
		cell.add_child(row)
		grid.add_child(cell)
	settings_body.add_child(grid)
	var rst_row := HBoxContainer.new()
	var rst := Button.new()
	rst.text = "恢复默认键位"
	UITheme.style_button(rst, "danger", 14, 16, 8)
	_wire_btn(rst, func():
		settings.reset_keys()
		keybinds_changed.emit()
		_render_settings_tab("keys")
	)
	rst_row.add_child(rst)
	settings_body.add_child(rst_row)

func _build_tab_assist():
	var s: Dictionary = settings.data["assist"]
	var opt_g := OptionButton.new()
	opt_g.custom_minimum_size = Vector2(210, 36)
	for n in ["仅语音与路标", "精简提示（推荐进阶）", "完整教学（地面箭头 + 提示卡）"]:
		opt_g.add_item(n)
	opt_g.selected = int(s["guide_level"])
	opt_g.item_selected.connect(func(idx: int):
		settings.data["assist"]["guide_level"] = idx
		apply_assist_now.emit()
		settings.save_settings()
	)
	_add_setting_row("练习引导强度", "仅影响练习模式与辅助考试，不影响标准模拟考试", opt_g)

	var cb_simple := CheckButton.new()
	cb_simple.button_pressed = bool(s.get("simple_mode", false))
	cb_simple.toggled.connect(func(on: bool):
		settings.data["assist"]["simple_mode"] = on
		if hub_simple_cb != null:
			hub_simple_cb.set_pressed_no_signal(on)
		apply_assist_now.emit()
		settings.save_settings()
	)
	_add_setting_row("简单模式（免左右观察）", "适合键鼠/手机上手：练习与辅助考试免除 Z/C 左右观察，保留转向灯与区间减速；标准考试不受影响", cb_simple)

	var cb_sub := CheckButton.new()
	cb_sub.button_pressed = bool(s["subtitles"])
	cb_sub.toggled.connect(func(on: bool):
		settings.data["assist"]["subtitles"] = on
		apply_assist_prefs()
		settings.save_settings()
	)
	_add_setting_row("语音字幕", "同步显示中文教学与考试口令字幕", cb_sub)

	_add_setting_row("界面缩放", "适配高 DPI 或远距离大屏观看（85%–135%）", _add_slider(float(s["ui_scale"]) * 100.0, 85.0, 135.0, 5.0, "%d%%", func(v):
		settings.data["assist"]["ui_scale"] = v / 100.0
		apply_assist_prefs()
		settings.save_settings()
	))

	var cb_rm := CheckButton.new()
	cb_rm.button_pressed = bool(s["reduce_motion"])
	cb_rm.toggled.connect(func(on: bool):
		settings.data["assist"]["reduce_motion"] = on
		apply_assist_prefs()
		settings.save_settings()
	)
	_add_setting_row("降低动效", "关闭界面淡入淡出及镜头过渡闪烁，减少视觉疲劳", cb_rm)

	var opt_tm := OptionButton.new()
	opt_tm.custom_minimum_size = Vector2(210, 36)
	for n in ["自动（仅触控/移动端显示）", "始终开启触控按钮", "始终关闭触控按钮"]:
		opt_tm.add_item(n)
	opt_tm.selected = int(s.get("touch_mode", 0))
	opt_tm.item_selected.connect(func(idx: int):
		settings.data["assist"]["touch_mode"] = idx
		apply_assist_now.emit()
		settings.save_settings()
	)
	_add_setting_row("移动端触控控件", "桌面端默认关闭；手机或平板横屏自动启用双拇指操作", opt_tm)

	_add_setting_row("触控按钮尺寸", "按手型微调手机横屏方向与踏板按键大小（80%–125%）", _add_slider(float(s.get("touch_scale", 1.0)) * 100.0, 80.0, 125.0, 5.0, "%d%%", func(v):
		settings.data["assist"]["touch_scale"] = v / 100.0
		apply_assist_now.emit()
		settings.save_settings()
	))

	_add_setting_row("触控按钮透明度", "降低透明度可获得更通透的道路视野（45%–100%）", _add_slider(float(s.get("touch_opacity", 0.85)) * 100.0, 45.0, 100.0, 5.0, "%d%%", func(v):
		settings.data["assist"]["touch_opacity"] = v / 100.0
		apply_assist_now.emit()
		settings.save_settings()
	))

# === DISPLAY REVERT BANNER ===
func _build_revert_banner():
	revert_banner = PanelContainer.new()
	revert_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	revert_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	revert_banner.offset_top = 24
	revert_banner.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_PANEL, 10, UITheme.AMBER, 2, 22, 12))
	revert_banner.visible = false
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	revert_lbl = UITheme.label("是否保留当前显示设置？（15 秒后自动回退）", 15, UITheme.INK_PRIMARY, 600)
	hb.add_child(revert_lbl)
	var b_ok := Button.new()
	b_ok.text = "保留"
	UITheme.style_button(b_ok, "primary", 14, 16, 6)
	_wire_btn(b_ok, func():
		revert_banner.visible = false
		confirm_display_revert.emit()
	)
	hb.add_child(b_ok)
	var b_no := Button.new()
	b_no.text = "立即恢复"
	UITheme.style_button(b_no, "secondary", 14, 16, 6)
	_wire_btn(b_no, func():
		revert_banner.visible = false
		cancel_display_revert.emit()
	)
	hb.add_child(b_no)
	revert_banner.add_child(hb)
	add_child(revert_banner)

func show_revert_banner(secs: float):
	revert_banner.visible = true
	revert_lbl.text = "是否保留当前显示设置？（%d 秒后自动恢复）" % ceili(secs)

func hide_revert_banner():
	revert_banner.visible = false

# === DRIVING HUD ===
func _build_hud():
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(hud)

	# Top-left compact route/score pill
	top_left_pill = PanelContainer.new()
	top_left_pill.position = Vector2(22, 18)
	top_left_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left_pill.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_GLASS, 10, UITheme.BORDER_SOFT, 1, 16, 10))
	var tlv := VBoxContainer.new()
	tlv.add_theme_constant_override("separation", 2)
	tlv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tlr := HBoxContainer.new()
	tlr.add_theme_constant_override("separation", 12)
	tlr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_mode_lbl = UITheme.label("路线练习", 14, UITheme.ACCENT, 700)
	hud_score_lbl = UITheme.label("", 14, UITheme.INK_PRIMARY, 700)
	tlr.add_child(hud_mode_lbl)
	tlr.add_child(hud_score_lbl)
	tlv.add_child(tlr)
	hud_sub_lbl = UITheme.label("金星西路 · 准备起步", 13, UITheme.INK_SECONDARY, 400)
	tlv.add_child(hud_sub_lbl)
	top_left_pill.add_child(tlv)
	hud.add_child(top_left_pill)

	# Top-center contextual action card (high-contrast, crisp border responds to active task)
	action_card = PanelContainer.new()
	action_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	action_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	action_card.offset_top = 18
	action_card.custom_minimum_size = Vector2(396, 0)
	action_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_card.add_theme_stylebox_override("panel", UITheme.box(Color(0.05, 0.09, 0.12, 0.92), 12, Color(0.18, 0.92, 0.66, 0.68), 2, 18, 12))
	var acv := VBoxContainer.new()
	acv.add_theme_constant_override("separation", 6)
	acv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ach := HBoxContainer.new()
	ach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_title = UITheme.label("", 17, UITheme.INK_PRIMARY, 700)
	action_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_dist = UITheme.label("", 16, UITheme.ACCENT, 700)
	ach.add_child(action_title)
	ach.add_child(action_dist)
	acv.add_child(ach)
	action_desc = UITheme.label("", 14, UITheme.INK_PRIMARY, 500)
	acv.add_child(action_desc)
	action_keys = UITheme.label("", 13, UITheme.AMBER, 700)
	acv.add_child(action_keys)

	# Blinker >3s progress bar
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_prog_lbl = UITheme.label("转向灯 0.0s / >3.0s", 13, UITheme.INK_PRIMARY, 700)
	action_prog_lbl.custom_minimum_size = Vector2(132, 0)
	action_prog_track = ColorRect.new()
	action_prog_track.custom_minimum_size = Vector2(160, 8)
	action_prog_track.color = Color(1, 1, 1, 0.20)
	action_prog_track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action_prog_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_prog_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_prog_fill = ColorRect.new()
	action_prog_fill.color = UITheme.AMBER
	action_prog_fill.size = Vector2(0, 8)
	action_prog_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_prog_track.add_child(action_prog_fill)
	prow.add_child(action_prog_lbl)
	prow.add_child(action_prog_track)
	acv.add_child(prow)

	# Slowdown & observation range progress bar (shows exact relative drop % + look status)
	zone_row = HBoxContainer.new()
	zone_row.add_theme_constant_override("separation", 8)
	zone_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone_lbl = UITheme.label("区间减速 0%/35%", 12, UITheme.INK_PRIMARY, 700)
	zone_lbl.custom_minimum_size = Vector2(126, 0)
	zone_track = ColorRect.new()
	zone_track.custom_minimum_size = Vector2(110, 8)
	zone_track.color = Color(1, 1, 1, 0.20)
	zone_track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	zone_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zone_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone_fill = ColorRect.new()
	zone_fill.color = UITheme.AMBER
	zone_fill.size = Vector2(0, 8)
	zone_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone_track.add_child(zone_fill)
	zone_look_lbl = UITheme.label("左看○ 右看○", 12, UITheme.INK_SECONDARY, 700)
	zone_look_lbl.custom_minimum_size = Vector2(92, 0)
	zone_look_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zone_row.add_child(zone_lbl)
	zone_row.add_child(zone_track)
	zone_row.add_child(zone_look_lbl)
	zone_row.visible = false
	acv.add_child(zone_row)

	# 45 km/h >= 5s hold bar (only shown when relevant in practice/full)
	hold45_row = HBoxContainer.new()
	hold45_row.add_theme_constant_override("separation", 8)
	hold45_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold45_lbl = UITheme.label("45km/h：0.0 / 5.0s", 12, UITheme.INK_SECONDARY, 500)
	hold45_lbl.custom_minimum_size = Vector2(126, 0)
	var htrack := ColorRect.new()
	htrack.custom_minimum_size = Vector2(160, 5)
	htrack.color = Color(1, 1, 1, 0.14)
	htrack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	htrack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	htrack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold45_fill = ColorRect.new()
	hold45_fill.color = UITheme.ACCENT
	hold45_fill.size = Vector2(0, 5)
	hold45_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	htrack.add_child(hold45_fill)
	hold45_row.add_child(hold45_lbl)
	hold45_row.add_child(htrack)
	acv.add_child(hold45_row)

	# Straight-line ±30 cm live deviation bar
	straight_row = VBoxContainer.new()
	straight_row.add_theme_constant_override("separation", 3)
	straight_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	straight_lbl = UITheme.label("直线偏移：0 / ±30 cm", 12, UITheme.ACCENT, 600)
	var strack := ColorRect.new()
	strack.custom_minimum_size = Vector2(220, 8)
	strack.color = Color(1, 1, 1, 0.16)
	strack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mid_tick := ColorRect.new()
	mid_tick.color = Color(1, 1, 1, 0.45)
	mid_tick.size = Vector2(2, 8)
	mid_tick.position = Vector2(109, 0)
	mid_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strack.add_child(mid_tick)
	straight_marker = ColorRect.new()
	straight_marker.color = UITheme.ACCENT
	straight_marker.size = Vector2(8, 8)
	straight_marker.position = Vector2(106, 0)
	straight_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strack.add_child(straight_marker)
	straight_row.add_child(straight_lbl)
	straight_row.add_child(strack)
	straight_row.visible = false
	acv.add_child(straight_row)

	action_card.add_child(acv)
	hud.add_child(action_card)

	# Practice-only pull-over top-down edge radar (bottom-right above speed gauge)
	pull_radar = PullRadar.new()
	pull_radar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	pull_radar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pull_radar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pull_radar.offset_left = -246
	pull_radar.offset_right = -20
	pull_radar.offset_top = -316
	pull_radar.offset_bottom = -230
	pull_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pull_radar.visible = false
	hud.add_child(pull_radar)

	# Feedback toast (below action card)
	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.offset_top = 188
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_lbl = UITheme.label("", 15, UITheme.ACCENT, 700)
	toast_panel.add_child(toast_lbl)
	toast_panel.visible = false
	hud.add_child(toast_panel)

	# Micro start tip (auto-fades once driving starts)
	start_tip_panel = PanelContainer.new()
	start_tip_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	start_tip_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	start_tip_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	start_tip_panel.offset_bottom = -96
	start_tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_tip_panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.05, 0.08, 0.11, 0.85), 9, UITheme.ACCENT, 1, 18, 9))
	start_tip_lbl = UITheme.label("", 14, UITheme.INK_PRIMARY, 500)
	start_tip_panel.add_child(start_tip_lbl)
	start_tip_panel.visible = false
	hud.add_child(start_tip_panel)

	# Bottom-center voice subtitle strip
	subtitle_panel = PanelContainer.new()
	subtitle_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	subtitle_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	subtitle_panel.offset_bottom = -24
	subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle_panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.05, 0.07, 0.84), 8, UITheme.BORDER_SOFT, 1, 18, 8))
	subtitle_lbl = UITheme.label("", 16, UITheme.INK_PRIMARY, 500)
	subtitle_panel.add_child(subtitle_lbl)
	subtitle_panel.visible = false
	hud.add_child(subtitle_panel)

	# Bottom-left minimal route progress + concise dynamic bound-key chips (frosted pill for asphalt legibility)
	var bl_pill := PanelContainer.new()
	bl_pill.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bl_pill.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bl_pill.offset_left = 20
	bl_pill.offset_bottom = -18
	bl_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_pill.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_GLASS, 8, UITheme.BORDER_SOFT, 1, 13, 7))
	var bl := VBoxContainer.new()
	bl.add_theme_constant_override("separation", 2)
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_lbl = UITheme.label("", 13, UITheme.INK_PRIMARY, 600)
	mini_keys_lbl = UITheme.label("", 12, UITheme.INK_SECONDARY, 400)
	bl.add_child(progress_lbl)
	bl.add_child(mini_keys_lbl)
	bl_pill.add_child(bl)
	hud.add_child(bl_pill)

	# Auto-demo slim playback bar (bottom-center when in demo)
	demo_bar = PanelContainer.new()
	demo_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	demo_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	demo_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	demo_bar.offset_bottom = -20
	demo_bar.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_PANEL, 10, UITheme.BORDER_SOFT, 1, 14, 8))
	var dhb := HBoxContainer.new()
	dhb.add_theme_constant_override("separation", 10)
	dhb.add_child(UITheme.label("自动示范", 13, UITheme.ACCENT, 700))
	demo_pause_btn = Button.new()
	demo_pause_btn.text = "暂停"
	UITheme.style_button(demo_pause_btn, "secondary", 13, 12, 5)
	_wire_btn(demo_pause_btn, func(): demo_toggle_pause.emit())
	dhb.add_child(demo_pause_btn)
	demo_rate_btn = Button.new()
	demo_rate_btn.text = "1×"
	UITheme.style_button(demo_rate_btn, "secondary", 13, 12, 5)
	_wire_btn(demo_rate_btn, func(): demo_cycle_rate.emit())
	dhb.add_child(demo_rate_btn)
	var b_take := Button.new()
	b_take.text = "我来练"
	UITheme.style_button(b_take, "primary", 13, 12, 5)
	_wire_btn(b_take, func(): demo_toggle_practice.emit())
	dhb.add_child(b_take)
	var b_exit := Button.new()
	b_exit.text = "返回菜单"
	UITheme.style_button(b_exit, "ghost", 13, 10, 5)
	_wire_btn(b_exit, func(): open_main_menu.emit(), "ui_back")
	dhb.add_child(b_exit)
	demo_bar.add_child(dhb)
	demo_bar.visible = false
	hud.add_child(demo_bar)

	# Bottom-right speed cluster (extra height so observation pills have clean breathing room)
	speed_gauge = SpeedGauge.new()
	speed_gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	speed_gauge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	speed_gauge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	speed_gauge.offset_left = -226
	speed_gauge.offset_right = -18
	speed_gauge.offset_top = -222
	speed_gauge.offset_bottom = -12
	speed_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(speed_gauge)

func update_hud(real_dt: float, st: Dictionary):
	if _toast_timer > 0.0:
		_toast_timer -= real_dt
		if _toast_timer <= 0.0:
			toast_panel.visible = false
	if _brief_tip_timer > 0.0:
		if float(st.get("speed_kph", 0.0)) > 4.0:
			_brief_tip_timer -= real_dt * 2.5
		else:
			_brief_tip_timer -= real_dt
		if _brief_tip_timer <= 0.0:
			start_tip_panel.visible = false

	if not hud.visible or screen != Screen.NONE:
		return
	_last_hud_update += real_dt
	if _last_hud_update < 0.033: # ~30 Hz UI text/bar refresh keeps GPU/CPU super lean!
		return
	_last_hud_update = 0.0

	var kind: String = str(st.get("kind", "free"))
	var kph: float = float(st.get("speed_kph", 0.0))
	var sig: int = int(st.get("sig", 0))
	var hazard: bool = bool(st.get("hazard", false))
	var flash_on: bool = bool(st.get("flash_on", false))
	var gear: int = int(st.get("gear", 1))
	var ratio: int = int(st.get("ratio", 1))
	var dist_km: float = float(st.get("dist_km", 0.0))
	var landmark: String = str(st.get("landmark", ""))
	var guide_lvl: int = int(st.get("guide_level", 2))
	var is_exam: bool = (kind == "exam")
	var assisted: bool = bool(st.get("assisted_exam", false))
	var g: Dictionary = st.get("guidance", {})

	var mode_names := {"demo": "自动示范", "free": "自由驾驶", "practice": "全程练习", "segment": str(st.get("seg_name", "分段练习")), "exam": "辅助模拟考试" if assisted else "模拟考试"}
	hud_mode_lbl.text = str(mode_names.get(kind, ""))
	hud_mode_lbl.add_theme_color_override("font_color", UITheme.AMBER if assisted else UITheme.ACCENT)
	if is_exam:
		hud_score_lbl.text = "%d 分" % int(st.get("score", 100))
		hud_score_lbl.add_theme_color_override("font_color", UITheme.DANGER if bool(st.get("failed", false)) else UITheme.INK_PRIMARY)
	elif kind == "segment" or kind == "practice":
		hud_score_lbl.text = "%d 分" % int(st.get("score", 100))
		hud_score_lbl.add_theme_color_override("font_color", UITheme.DANGER if bool(st.get("failed", false)) else UITheme.INK_SECONDARY)
	else:
		hud_score_lbl.text = ""
	hud_sub_lbl.text = landmark if landmark != "" else "金星西路"

	# Contextual action card (hidden in Free drive, and hidden in standard Exam for no-voice items!)
	var show_card := false
	if kind in ["practice", "segment"] and guide_lvl >= 1 and not g.is_empty():
		show_card = true
	elif kind == "exam" and assisted and not g.is_empty():
		show_card = true
	elif kind == "demo" and not g.is_empty():
		show_card = true

	action_card.visible = show_card
	if show_card:
		action_title.text = str(g.get("title", ""))
		var dm: float = float(g.get("dist_m", -1.0))
		action_dist.text = ("%d m" % roundi(dm)) if dm >= 0.0 else ""
		action_desc.text = str(g.get("action", ""))
		action_keys.text = str(g.get("key_hint", "")) if guide_lvl >= 2 or assisted else ""
		action_keys.visible = (action_keys.text != "")

		# Live blinker timer (>3.0 s strict!)
		var sig_age: float = float(st.get("sig_age", 0.0))
		if sig != 0 and not hazard:
			var pct := clampf(sig_age / 3.0, 0.0, 1.0)
			var ok3 := sig_age > 3.0
			action_prog_lbl.text = "%s %.1fs %s" % ["左灯" if sig < 0 else "右灯", sig_age, "✓ >3s" if ok3 else "/ >3s"]
			action_prog_fill.size.x = action_prog_track.size.x * pct
			action_prog_fill.color = UITheme.ACCENT if ok3 else UITheme.AMBER
			action_prog_track.get_parent().visible = true
		elif hazard:
			action_prog_lbl.text = "双闪已开启"
			action_prog_fill.size.x = action_prog_track.size.x
			action_prog_fill.color = UITheme.DANGER
			action_prog_track.get_parent().visible = true
		else:
			action_prog_track.get_parent().visible = (int(g.get("blink_req", 0)) != 0)
			action_prog_lbl.text = "请先打%s灯 >3s" % ("左" if int(g.get("blink_req", 0)) < 0 else "右")
			action_prog_fill.size.x = 0.0

		# Slowdown & observation range feedback inside action_card
		var has_zone: bool = g.has("zone_req_pct")
		zone_row.visible = has_zone
		var z_active := false
		var z_ok := false
		if has_zone:
			z_active = bool(g.get("zone_active", false))
			z_ok = bool(g.get("zone_brake_ok", false))
			var dp := int(g.get("zone_drop_pct", 0))
			var req := int(g.get("zone_req_pct", 35))
			zone_lbl.text = ("%s降速 %d%%/%d%%%s" % ["区间" if z_active else "前方", dp, req, " ✓" if z_ok else ""])
			zone_fill.color = UITheme.ACCENT if z_ok else (UITheme.AMBER if z_active else Color(0.55, 0.65, 0.72, 0.75))
			zone_fill.size.x = zone_track.size.x * clampf(float(dp) / maxf(1.0, float(req)), 0.0, 1.0)
			var rl := bool(g.get("relaxed_look", false))
			if rl:
				zone_look_lbl.text = "免观察 ✓"
				zone_look_lbl.add_theme_color_override("font_color", UITheme.ACCENT)
			else:
				var zl := bool(g.get("zone_look_l", false))
				var zr := bool(g.get("zone_look_r", false))
				zone_look_lbl.text = "左%s 右%s" % ["✓" if zl else "○", "✓" if zr else "○"]
				zone_look_lbl.add_theme_color_override("font_color", UITheme.ACCENT if (zl and zr) else (UITheme.AMBER if z_active else UITheme.INK_SECONDARY))
		var b_col := UITheme.ACCENT if (z_ok or (not z_active and int(g.get("blink_req", 0)) == 0)) else UITheme.AMBER
		action_card.add_theme_stylebox_override("panel", UITheme.box(Color(0.05, 0.09, 0.12, 0.92), 12, Color(b_col.r, b_col.g, b_col.b, 0.78), 2, 18, 12))

		# 45 km/h >= 5s bar
		var show_45 := (kind in ["practice", "demo"] or str(st.get("seg_id", "")) == "S07_STRAIGHT") and not bool(st.get("hold45_ok", false)) and float(st.get("hold45_streak", 0.0)) > 0.05
		hold45_row.visible = show_45
		if show_45:
			var hs: float = float(st.get("hold45_streak", 0.0))
			hold45_lbl.text = "45km/h：%.1f / 5.0s" % hs
			hold45_fill.size.x = hold45_fill.get_parent().size.x * clampf(hs / 5.0, 0.0, 1.0)

		# Straight-line ±30 cm meter
		var has_err: bool = g.has("straight_err")
		straight_row.visible = has_err
		if has_err:
			var err_m: float = float(g["straight_err"])
			var signed_cm: float = float(st.get("straight_signed_cm", 0.0))
			straight_lbl.text = "直线偏移：%.0f / ±30 cm" % (err_m * 100.0)
			var col := UITheme.DANGER if err_m > 0.25 else (UITheme.AMBER if err_m > 0.18 else UITheme.ACCENT)
			straight_lbl.add_theme_color_override("font_color", col)
			straight_marker.color = col
			var frac := clampf(signed_cm / 35.0, -1.0, 1.0)
			straight_marker.position.x = 106.0 + frac * 102.0
	else:
		hold45_row.visible = false
		straight_row.visible = false

	# Pull-over top-down radar (practice/assisted/demo only)
	var show_pull: bool = (not is_exam or assisted) and bool(g.get("show_pull", false)) and g.has("pull_gap_m")
	pull_radar.visible = show_pull
	if show_pull:
		pull_radar.set_gap(float(g["pull_gap_m"]))

	# Speed gauge cluster
	var speed_lim := int(g.get("speed_lim", 60))
	if kind == "free":
		speed_lim = 60
	speed_gauge.look_l_key = settings.key_name("look_left")
	speed_gauge.look_r_key = settings.key_name("look_right")
	speed_gauge.set_state(
		kph, speed_lim, gear, ratio, sig, hazard, flash_on,
		bool(st.get("look_l_act", false)), bool(st.get("look_r_act", false)),
		float(st.get("rev_hold_pct", 0.0)),
		kind != "free" and not bool(st.get("touch_active", false))
	)

	# Bottom-left slim footer (hide keyboard hint string on touch/mobile layout)
	var touch_on: bool = bool(st.get("touch_active", false))
	progress_lbl.text = "%.2f km / 2.60 km" % dist_km
	if kind == "demo":
		progress_lbl.visible = false
		mini_keys_lbl.visible = false
		demo_pause_btn.text = "继续" if bool(st.get("paused", false)) else "暂停"
		demo_rate_btn.text = "%.0f×" % float(st.get("rate", 1.0))
	else:
		progress_lbl.visible = not touch_on
		mini_keys_lbl.visible = not touch_on
		mini_keys_lbl.text = "[%s] 视角 · [%s] 重试 · [Esc] 暂停" % [settings.key_name("camera_toggle"), settings.key_name("retry")]
	# Position speed cluster & subtitles cleanly with zero overlap on Mobile AND Cockpit!
	var cam_m: int = int(st.get("cam_mode", 1))
	if touch_on:
		# Mobile landscape: tuck compact speedometer at bottom-center; move subtitles cleanly near top below action card so center road stays 100% clear!
		speed_gauge.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		speed_gauge.grow_horizontal = Control.GROW_DIRECTION_BOTH
		speed_gauge.grow_vertical = Control.GROW_DIRECTION_BEGIN
		speed_gauge.offset_left = -82
		speed_gauge.offset_right = 82
		speed_gauge.offset_top = -152
		speed_gauge.offset_bottom = -6
		subtitle_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		subtitle_panel.grow_vertical = Control.GROW_DIRECTION_END
		subtitle_panel.offset_top = 152 if action_card.visible else 22
		subtitle_panel.offset_bottom = subtitle_panel.offset_top + 42
		# Never stack start_tip over subtitle/car on phone screens!
		if subtitle_panel.visible:
			start_tip_panel.visible = false
		else:
			start_tip_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
			start_tip_panel.grow_vertical = Control.GROW_DIRECTION_END
			start_tip_panel.offset_top = 152 if action_card.visible else 22
		pull_radar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		pull_radar.offset_left = -246
		pull_radar.offset_right = -20
		pull_radar.offset_top = 152
		pull_radar.offset_bottom = 238
	else:
		# Desktop: sleek lower-right cluster (compact 156px in cockpit mode so dashboard exam monitor stays clear!)
		var sg_w := 156 if cam_m == 0 else 204
		var sg_h := 156 if cam_m == 0 else 206
		speed_gauge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		speed_gauge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		speed_gauge.grow_vertical = Control.GROW_DIRECTION_BEGIN
		speed_gauge.offset_left = -(sg_w + 14)
		speed_gauge.offset_right = -14
		speed_gauge.offset_top = -(sg_h + 10)
		speed_gauge.offset_bottom = -10
		subtitle_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		subtitle_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		subtitle_panel.offset_top = -64
		subtitle_panel.offset_bottom = -22
		start_tip_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		start_tip_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		start_tip_panel.offset_bottom = -92
		pull_radar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		pull_radar.offset_left = -246
		pull_radar.offset_right = -16
		pull_radar.offset_top = -(sg_h + 104)
		pull_radar.offset_bottom = -(sg_h + 18)

# === RESULT SCREEN ===
func _build_result_screen():
	var wrap := ColorRect.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.color = UITheme.BG_SCRIM
	root_ctrl.add_child(wrap)
	screens[Screen.RESULT] = wrap

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(720, 480)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_PANEL, 14, UITheme.BORDER_SOFT, 1, 30, 24))
	wrap.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 16)
	vbox.add_child(hdr)

	var hleft := VBoxContainer.new()
	hleft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hleft.add_theme_constant_override("separation", 2)
	result_title = UITheme.label("", 26, UITheme.INK_PRIMARY, 700)
	result_badge = UITheme.label("", 13, UITheme.ACCENT, 600)
	hleft.add_child(result_title)
	hleft.add_child(result_badge)
	hdr.add_child(hleft)

	result_score_lbl = UITheme.label("100", 48, UITheme.ACCENT, 700)
	hdr.add_child(result_score_lbl)

	result_meta_lbl = UITheme.label("", 14, UITheme.INK_SECONDARY, 500)
	vbox.add_child(result_meta_lbl)

	result_disclaimer_lbl = UITheme.label("", 12, UITheme.INK_MUTED, 400)
	result_disclaimer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(result_disclaimer_lbl)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 220)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	result_list = VBoxContainer.new()
	result_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_list.add_theme_constant_override("separation", 7)
	scroll.add_child(result_list)

	result_hint_lbl = UITheme.label("", 13, UITheme.AMBER, 500)
	vbox.add_child(result_hint_lbl)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	vbox.add_child(btns)

	result_retry_btn = Button.new()
	result_retry_btn.text = "再试一次"
	UITheme.style_button(result_retry_btn, "primary", 15, 20, 10)
	_wire_btn(result_retry_btn, func(): retry_current.emit())
	btns.add_child(result_retry_btn)

	result_next_btn = Button.new()
	result_next_btn.text = "下一段"
	UITheme.style_button(result_next_btn, "secondary", 15, 18, 10)
	_wire_btn(result_next_btn, func(): next_segment.emit())
	btns.add_child(result_next_btn)

	result_demo_btn = Button.new()
	result_demo_btn.text = "看本段示范"
	UITheme.style_button(result_demo_btn, "secondary", 15, 18, 10)
	_wire_btn(result_demo_btn, func(): watch_segment_demo.emit())
	btns.add_child(result_demo_btn)

	result_hub_btn = Button.new()
	result_hub_btn.text = "段落选择"
	UITheme.style_button(result_hub_btn, "secondary", 15, 16, 10)
	_wire_btn(result_hub_btn, func(): show_screen(Screen.PRACTICE_HUB))
	btns.add_child(result_hub_btn)

	var b_menu := Button.new()
	b_menu.text = "返回菜单"
	UITheme.style_button(b_menu, "ghost", 15, 16, 10)
	_wire_btn(b_menu, func(): open_main_menu.emit(), "ui_back")
	btns.add_child(b_menu)

func show_result(summary: Dictionary, is_seg: bool, has_next_seg: bool, hazard_pending: bool = false):
	_last_summary = summary
	var passed: bool = bool(summary.get("passed", false))
	var is_exam: bool = bool(summary.get("exam_mode", false))
	var assisted: bool = bool(summary.get("assisted_exam", false))
	var score: int = int(summary.get("score", 0))

	var simp_tag := "  ·  简单模式(免观察)" if bool(summary.get("simplified_look", false)) else ""
	if is_seg:
		result_title.text = "%s — %s" % [str(summary.get("segment_name", "分段练习")), "通过 ✓" if passed else "需重试"]
		result_badge.text = "分段训练结算  ·  用时 %.1f s%s" % [float(summary.get("segment_elapsed_s", 0.0)), simp_tag]
	elif is_exam:
		result_title.text = "模拟考试 — %s" % ("合格 ✓" if passed else "不合格")
		result_badge.text = ("辅助模拟考试（不计入标准成绩）" if assisted else "标准模拟考试") + simp_tag
	else:
		result_title.text = "全程练习 — %s" % ("合格 ✓" if passed else "未通过")
		result_badge.text = "全程练习结算" + simp_tag

	result_score_lbl.text = "%d" % score
	result_score_lbl.add_theme_color_override("font_color", UITheme.ACCENT if passed else UITheme.DANGER)
	var gap: float = float(summary.get("pull_gap_m", -1.0))
	var gap_txt := ("%.1f cm" % (gap * 100.0)) if gap >= -0.99 else "—"
	var sm_val: int = int(summary.get("smoothness", 100))
	result_meta_lbl.text = "通过项：%d   未通过项：%d   驾驶平顺度：%d / 100   45km/h 最长：%.1f s   靠边边距：%s" % [
		int(summary.get("passed_items", 0)),
		int(summary.get("failed_items", 0)),
		sm_val,
		float(summary.get("hold45_best_s", 0.0)),
		gap_txt
	]
	result_disclaimer_lbl.text = "说明：采用 100 分制模拟评分（≥90 合格）。45 km/h 保持 5 秒及靠边 30 cm 容差来自用户训练经验/模拟器设定，非官方精确标准。"

	for c in result_list.get_children():
		c.queue_free()
	var events: Array = summary.get("events", [])
	# Show failed items first for rapid review, then passed items
	var sorted_ev: Array = []
	for ev in events:
		if not bool(ev.get("ok", true)): sorted_ev.append(ev)
	for ev in events:
		if bool(ev.get("ok", true)): sorted_ev.append(ev)
	if sorted_ev.is_empty():
		result_list.add_child(UITheme.label("全程暂无扣分记录。", 14, UITheme.INK_SECONDARY, 400))
	for ev in sorted_ev:
		var ok: bool = bool(ev.get("ok", true))
		var row_p := PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", UITheme.box(
			Color(0.08, 0.14, 0.12, 0.72) if ok else Color(0.18, 0.08, 0.09, 0.80),
			8, UITheme.ACCENT if ok else UITheme.DANGER, 1, 12, 8
		))
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title_s := ("[%.1fs] %s%s" % [
			float(ev.get("t", 0.0)),
			str(ev.get("msg", "")),
			"" if ok else ("  (-%d)" % int(ev.get("deduct", 0)))
		])
		var l1 := UITheme.label(("✓ " if ok else "× ") + title_s, 14, UITheme.ACCENT if ok else UITheme.DANGER, 600)
		l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(l1)
		if not ok and str(ev.get("expected", "")) != "":
			var detail_s := "要求：%s  |  实际：%s" % [str(ev.get("expected", "")), str(ev.get("actual", ""))]
			info.add_child(UITheme.label(detail_s, 12, UITheme.INK_SECONDARY, 400))
		rh.add_child(info)
		var seg_ref: String = str(ev.get("segment_id", ""))
		if not ok and seg_ref != "":
			var jbtn := Button.new()
			jbtn.text = "去练这段"
			UITheme.style_button(jbtn, "secondary", 13, 12, 6)
			_wire_btn(jbtn, func(): start_segment.emit(seg_ref, false))
			rh.add_child(jbtn)
		row_p.add_child(rh)
		result_list.add_child(row_p)

	if hazard_pending:
		result_hint_lbl.text = "提示：已停稳！可先按 [%s] 开启危险报警灯（双闪），完成后状态自动刷新。" % settings.key_name("hazard")
		result_hint_lbl.visible = true
	else:
		result_hint_lbl.visible = false

	result_next_btn.visible = is_seg and has_next_seg
	result_demo_btn.visible = is_seg or (not is_exam)
	result_hub_btn.visible = is_seg or is_exam
	result_retry_btn.text = "重新考试" if is_exam else "再练一次"
	show_screen(Screen.RESULT)

# === CONFIRM MODAL ===
func _build_confirm_modal():
	confirm_overlay = ColorRect.new()
	confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm_overlay.color = Color(0, 0, 0, 0.58)
	confirm_overlay.visible = false
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(420, 0)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_PANEL, 12, UITheme.BORDER_STRONG, 1, 26, 22))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	confirm_title = UITheme.label("", 20, UITheme.INK_PRIMARY, 700)
	confirm_body = UITheme.label("", 14, UITheme.INK_SECONDARY, 400)
	confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(confirm_title)
	vb.add_child(confirm_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	confirm_cancel_btn = Button.new()
	confirm_cancel_btn.text = "取消"
	confirm_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(confirm_cancel_btn, "secondary", 15, 16, 8)
	_wire_btn(confirm_cancel_btn, _close_confirm, "ui_back")
	confirm_ok_btn = Button.new()
	confirm_ok_btn.text = "确认"
	confirm_ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(confirm_ok_btn, "danger", 15, 16, 8)
	_wire_btn(confirm_ok_btn, func():
		var cb := _pending_confirm_cb
		_close_confirm()
		if cb.is_valid():
			cb.call()
	)
	row.add_child(confirm_cancel_btn)
	row.add_child(confirm_ok_btn)
	vb.add_child(row)
	panel.add_child(vb)
	confirm_overlay.add_child(panel)
	add_child(confirm_overlay)

func _ask_confirm(title: String, body: String, on_ok: Callable):
	confirm_title.text = title
	confirm_body.text = body
	_pending_confirm_cb = on_ok
	_confirm_active = true
	confirm_overlay.visible = true
	confirm_cancel_btn.call_deferred("grab_focus")

func _close_confirm():
	_confirm_active = false
	confirm_overlay.visible = false
	_pending_confirm_cb = Callable()

# === KEY CAPTURE MODAL ===
func _build_capture_modal():
	capture_overlay = ColorRect.new()
	capture_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capture_overlay.color = Color(0, 0, 0, 0.65)
	capture_overlay.visible = false
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(440, 0)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.BG_PANEL, 12, UITheme.ACCENT, 2, 26, 22))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	capture_lbl = UITheme.label("", 18, UITheme.INK_PRIMARY, 700)
	capture_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(capture_lbl)
	vb.add_child(UITheme.label("按任意键绑定 · 按 Esc 取消", 13, UITheme.INK_SECONDARY, 400))

	conflict_box = VBoxContainer.new()
	conflict_box.add_theme_constant_override("separation", 8)
	conflict_lbl = UITheme.label("", 13, UITheme.AMBER, 500)
	conflict_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conflict_box.add_child(conflict_lbl)
	conflict_swap_btn = Button.new()
	conflict_swap_btn.text = "与冲突项互换键位"
	UITheme.style_button(conflict_swap_btn, "primary", 14, 14, 8)
	_wire_btn(conflict_swap_btn, func():
		if _capturing_action != "" and _conflict_code > 0:
			settings.rebind_key(_capturing_action, _conflict_code, true)
			keybinds_changed.emit()
			_close_capture()
			_render_settings_tab("keys")
	)
	conflict_box.add_child(conflict_swap_btn)
	conflict_box.visible = false
	vb.add_child(conflict_box)

	var cbtn := Button.new()
	cbtn.text = "取消"
	UITheme.style_button(cbtn, "secondary", 14, 14, 8)
	_wire_btn(cbtn, _close_capture, "ui_back")
	vb.add_child(cbtn)
	panel.add_child(vb)
	capture_overlay.add_child(panel)
	add_child(capture_overlay)

func _open_capture(action: String):
	_capturing_action = action
	_conflict_action = ""
	_conflict_code = 0
	conflict_box.visible = false
	capture_lbl.text = "请为「%s」按下新键" % str(settings.KEY_LABELS.get(action, action))
	capture_overlay.visible = true

func _try_bind_key(action: String, code: int):
	var conf: String = settings.find_key_conflict(action, code)
	if conf == "__SYSTEM__":
		conflict_lbl.text = "Esc / Enter 为系统保留键，请换用其他按键。"
		conflict_swap_btn.visible = false
		conflict_box.visible = true
		return
	if conf != "":
		_conflict_action = conf
		_conflict_code = code
		var cname: String = str(settings.KEY_LABELS.get(conf, conf))
		conflict_lbl.text = "该按键已被「%s」占用。" % cname
		conflict_swap_btn.visible = not settings.ARROW_ALIASES.values().has(code)
		conflict_box.visible = true
		return
	settings.rebind_key(action, code, false)
	keybinds_changed.emit()
	_close_capture()
	_render_settings_tab("keys")

func _close_capture():
	_capturing_action = ""
	_conflict_action = ""
	_conflict_code = 0
	capture_overlay.visible = false
