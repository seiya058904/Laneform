extends Control
## Responsive automotive digital speed cluster with proportional scaling across
## Desktop Chase (208px), Desktop Cockpit (166px), Mobile Landscape (144px), and 4K.

const UITheme = preload("res://ui/theme.gd")

var speed_kph := 0.0
var speed_limit := 60
var gear := 1
var ratio_index := 1
var sig := 0
var hazard := false
var flash_on := false
var look_l_active := false
var look_r_active := false
var look_l_key := "Z"
var look_r_key := "C"
var reverse_hold_pct := 0.0
var show_look := true

func set_state(p_kph: float, p_limit: int, p_gear: int, p_ratio: int, p_sig: int, p_hazard: bool, p_flash: bool, p_ll: bool, p_lr: bool, p_rev_pct: float, p_show_look: bool):
	speed_kph = p_kph
	speed_limit = p_limit
	gear = p_gear
	ratio_index = p_ratio
	sig = p_sig
	hazard = p_hazard
	flash_on = p_flash
	look_l_active = p_ll
	look_r_active = p_lr
	reverse_hold_pct = p_rev_pct
	show_look = p_show_look
	queue_redraw()

func _draw():
	var sc := clampf(minf(size.x, size.y) / 208.0, 0.62, 1.25)
	var cx := size.x * 0.57
	var cy := size.y * (0.43 if show_look else 0.49)
	var r := minf(size.x, size.y) * (0.33 if show_look else 0.37)
	var start_a := deg_to_rad(145.0)
	var sweep_a := deg_to_rad(250.0)

	# Translucent instrument backdrop
	draw_circle(Vector2(cx, cy), r + 13.0 * sc, Color(0.042, 0.066, 0.088, 0.85))
	draw_arc(Vector2(cx, cy), r + 13.0 * sc, 0.0, TAU, 48, UITheme.BORDER_SOFT, maxf(1.0, 1.2 * sc), true)

	# Gauge track
	var trk_w := maxf(4.5, 7.0 * sc)
	draw_arc(Vector2(cx, cy), r, start_a, start_a + sweep_a, 44, Color(1, 1, 1, 0.14), trk_w, true)

	# Speed limit arc marker (30 or 60 km/h out of 80 max display)
	var max_disp := 80.0
	var lim_frac := clampf(float(speed_limit) / max_disp, 0.0, 1.0)
	var lim_a := start_a + sweep_a * lim_frac
	var tick_in := Vector2(cx, cy) + Vector2(cos(lim_a), sin(lim_a)) * (r - 8.5 * sc)
	var tick_out := Vector2(cx, cy) + Vector2(cos(lim_a), sin(lim_a)) * (r + 8.5 * sc)
	draw_line(tick_in, tick_out, UITheme.AMBER if speed_limit <= 30 else UITheme.DANGER, maxf(1.8, 2.5 * sc), true)

	# Active speed arc
	var spd_frac := clampf(speed_kph / max_disp, 0.0, 1.0)
	var over := speed_kph > float(speed_limit) + 0.5
	var arc_col := UITheme.DANGER if over else (UITheme.AMBER if speed_kph > float(speed_limit) - 3.0 else UITheme.ACCENT)
	if spd_frac > 0.005:
		draw_arc(Vector2(cx, cy), r, start_a, start_a + sweep_a * spd_frac, maxi(4, int(44 * spd_frac)), arc_col, trk_w + 0.5, true)

	# Turn signal arrows at top of gauge
	var l_lit := flash_on and (hazard or sig == -1)
	var r_lit := flash_on and (hazard or sig == 1)
	var l_col := UITheme.AMBER if l_lit else Color(1, 1, 1, 0.16)
	var r_col := UITheme.AMBER if r_lit else Color(1, 1, 1, 0.16)
	var ly := cy - r * 0.52
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 24.0 * sc, ly), Vector2(cx - 13.0 * sc, ly - 6.5 * sc), Vector2(cx - 13.0 * sc, ly + 6.5 * sc)
	]), l_col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx + 24.0 * sc, ly), Vector2(cx + 13.0 * sc, ly - 6.5 * sc), Vector2(cx + 13.0 * sc, ly + 6.5 * sc)
	]), r_col)
	if hazard:
		var hc := UITheme.DANGER if flash_on else Color(0.937, 0.325, 0.314, 0.45)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx, ly - 6.5 * sc), Vector2(cx - 6.5 * sc, ly + 5.5 * sc), Vector2(cx + 6.5 * sc, ly + 5.5 * sc)
		]), hc)

	# Speed number
	var f_big := UITheme.font(700)
	var f_sm := UITheme.font(600)
	var spd_str := "%d" % roundi(speed_kph)
	var fs_big := maxi(22, roundi(40.0 * sc))
	var fs_unit := maxi(10, roundi(12.0 * sc))
	draw_string(f_big, Vector2(cx - 50.0 * sc, cy + 12.0 * sc), spd_str, HORIZONTAL_ALIGNMENT_CENTER, 100.0 * sc, fs_big, UITheme.DANGER if over else UITheme.INK_PRIMARY)
	draw_string(f_sm, Vector2(cx - 32.0 * sc, cy + 30.0 * sc), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 64.0 * sc, fs_unit, UITheme.INK_SECONDARY)

	# Gear pill
	var g_txt := "R" if gear < 0 else ("D%d" % clampi(ratio_index, 1, 6))
	var g_col := UITheme.AMBER if gear < 0 else UITheme.ACCENT
	var gw := 38.0 * sc
	var gh := 19.0 * sc
	var gy := cy + r * 0.56
	draw_rect(Rect2(cx - gw * 0.5, gy, gw, gh), Color(g_col.r, g_col.g, g_col.b, 0.22), true)
	draw_rect(Rect2(cx - gw * 0.5, gy, gw, gh), g_col, false, 1.0)
	draw_string(f_sm, Vector2(cx - gw * 0.5, gy + gh * 0.76), g_txt, HORIZONTAL_ALIGNMENT_CENTER, gw, fs_unit, g_col)

	# Speed limit sign badge on left edge
	var sr := 16.5 * sc
	var sx := maxf(sr + 3.0, cx - r - 21.0 * sc)
	var sy := cy - r * 0.16
	draw_circle(Vector2(sx, sy), sr, Color(0.97, 0.97, 0.97, 0.95))
	draw_arc(Vector2(sx, sy), sr - 1.5 * sc, 0.0, TAU, 32, UITheme.DANGER, maxf(2.2, 3.2 * sc), true)
	draw_string(f_big, Vector2(sx - sr, sy + 5.5 * sc), str(speed_limit), HORIZONTAL_ALIGNMENT_CENTER, sr * 2.0, maxi(11, roundi(14.5 * sc)), Color(0.08, 0.09, 0.11, 1.0))

	# Stationary reverse-hold progress bar
	if reverse_hold_pct > 0.01:
		var bar_w := r * 1.45
		var bx := cx - bar_w * 0.5
		var by := cy + r + 18.0 * sc
		draw_rect(Rect2(bx, by, bar_w, 5.0 * sc), Color(1, 1, 1, 0.18), true)
		draw_rect(Rect2(bx, by, bar_w * clampf(reverse_hold_pct, 0.0, 1.0), 5.0 * sc), UITheme.AMBER, true)
		draw_string(f_sm, Vector2(bx - 22.0 * sc, by + 18.0 * sc), "保持入倒挡 R", HORIZONTAL_ALIGNMENT_CENTER, bar_w + 44.0 * sc, maxi(10, roundi(11.0 * sc)), UITheme.AMBER)

	# Observation indicator pills below gauge
	if show_look and reverse_hold_pct <= 0.01:
		var by := cy + r + 18.0 * sc
		var pw := 156.0 * sc
		var ph := 23.0 * sc
		draw_rect(Rect2(cx - pw * 0.5, by, pw, ph), Color(0.045, 0.070, 0.092, 0.78), true)
		draw_rect(Rect2(cx - pw * 0.5, by, pw, ph), UITheme.BORDER_SOFT, false, 1.0)
		var lc := UITheme.ACCENT if look_l_active else UITheme.INK_SECONDARY
		var rc := UITheme.ACCENT if look_r_active else UITheme.INK_SECONDARY
		var fs_lk := maxi(10, roundi(11.5 * sc))
		draw_string(f_sm, Vector2(cx - pw * 0.48, by + ph * 0.68), ("● 左[%s]" if look_l_active else "○ 左[%s]") % look_l_key, HORIZONTAL_ALIGNMENT_CENTER, pw * 0.46, fs_lk, lc)
		draw_string(f_sm, Vector2(cx + pw * 0.02, by + ph * 0.68), ("● 右[%s]" if look_r_active else "○ 右[%s]") % look_r_key, HORIZONTAL_ALIGNMENT_CENTER, pw * 0.46, fs_lk, rc)
