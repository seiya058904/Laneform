extends Control
## Sleek automotive digital speed cluster with circular arc gauge, speed limit tick,
## D/R gear badge, blinker/hazard arrows, observation indicator pills, and reverse-hold bar.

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
var reverse_hold_pct := 0.0 # 0..1 while stopped holding S/Down to enter R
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
	var cx := size.x * 0.56
	var cy := size.y * 0.43
	var r := minf(size.x, size.y) * 0.34
	var start_a := deg_to_rad(145.0)
	var sweep_a := deg_to_rad(250.0)

	# Translucent instrument backdrop
	draw_circle(Vector2(cx, cy), r + 14.0, Color(0.045, 0.070, 0.092, 0.84))
	draw_arc(Vector2(cx, cy), r + 14.0, 0.0, TAU, 48, UITheme.BORDER_SOFT, 1.2, true)

	# Gauge track
	draw_arc(Vector2(cx, cy), r, start_a, start_a + sweep_a, 44, Color(1, 1, 1, 0.14), 7.0, true)

	# Speed limit arc marker (30 or 60 km/h out of 80 max display)
	var max_disp := 80.0
	var lim_frac := clampf(float(speed_limit) / max_disp, 0.0, 1.0)
	var lim_a := start_a + sweep_a * lim_frac
	var tick_in := Vector2(cx, cy) + Vector2(cos(lim_a), sin(lim_a)) * (r - 9.0)
	var tick_out := Vector2(cx, cy) + Vector2(cos(lim_a), sin(lim_a)) * (r + 9.0)
	draw_line(tick_in, tick_out, UITheme.AMBER if speed_limit <= 30 else UITheme.DANGER, 2.5, true)

	# Active speed arc
	var spd_frac := clampf(speed_kph / max_disp, 0.0, 1.0)
	var over := speed_kph > float(speed_limit) + 0.5
	var arc_col := UITheme.DANGER if over else (UITheme.AMBER if speed_kph > float(speed_limit) - 3.0 else UITheme.ACCENT)
	if spd_frac > 0.005:
		draw_arc(Vector2(cx, cy), r, start_a, start_a + sweep_a * spd_frac, maxi(4, int(44 * spd_frac)), arc_col, 7.5, true)

	# Turn signal arrows at top of gauge
	var l_lit := flash_on and (hazard or sig == -1)
	var r_lit := flash_on and (hazard or sig == 1)
	var l_col := UITheme.AMBER if l_lit else Color(1, 1, 1, 0.16)
	var r_col := UITheme.AMBER if r_lit else Color(1, 1, 1, 0.16)
	var ly := cy - r * 0.52
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 26, ly), Vector2(cx - 14, ly - 7), Vector2(cx - 14, ly + 7)
	]), l_col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx + 26, ly), Vector2(cx + 14, ly - 7), Vector2(cx + 14, ly + 7)
	]), r_col)
	if hazard:
		var hc := UITheme.DANGER if flash_on else Color(0.937, 0.325, 0.314, 0.45)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx, ly - 7), Vector2(cx - 7, ly + 6), Vector2(cx + 7, ly + 6)
		]), hc)

	# Speed number (crisp tabular)
	var f_big := UITheme.font(700)
	var f_sm := UITheme.font(600)
	var spd_str := "%d" % roundi(speed_kph)
	draw_string(f_big, Vector2(cx - 50, cy + 12), spd_str, HORIZONTAL_ALIGNMENT_CENTER, 100, 42, UITheme.DANGER if over else UITheme.INK_PRIMARY)
	draw_string(f_sm, Vector2(cx - 32, cy + 31), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 64, 12, UITheme.INK_SECONDARY)

	# Gear pill
	var g_txt := "R" if gear < 0 else ("D%d" % clampi(ratio_index, 1, 6))
	var g_col := UITheme.AMBER if gear < 0 else UITheme.ACCENT
	draw_rect(Rect2(cx - 20, cy + r * 0.56, 40, 20), Color(g_col.r, g_col.g, g_col.b, 0.22), true)
	draw_rect(Rect2(cx - 20, cy + r * 0.56, 40, 20), g_col, false, 1.0)
	draw_string(f_sm, Vector2(cx - 20, cy + r * 0.56 + 15), g_txt, HORIZONTAL_ALIGNMENT_CENTER, 40, 12, g_col)

	# Speed limit sign badge on left edge
	var sx := cx - r - 24.0
	var sy := cy - r * 0.16
	draw_circle(Vector2(sx, sy), 18.0, Color(0.97, 0.97, 0.97, 0.95))
	draw_arc(Vector2(sx, sy), 16.5, 0.0, TAU, 32, UITheme.DANGER, 3.5, true)
	draw_string(f_big, Vector2(sx - 18, sy + 6), str(speed_limit), HORIZONTAL_ALIGNMENT_CENTER, 36, 15, Color(0.08, 0.09, 0.11, 1.0))

	# Stationary reverse-hold progress bar
	if reverse_hold_pct > 0.01:
		var bar_w := r * 1.45
		var bx := cx - bar_w * 0.5
		var by := cy + r + 20.0
		draw_rect(Rect2(bx, by, bar_w, 5.0), Color(1, 1, 1, 0.18), true)
		draw_rect(Rect2(bx, by, bar_w * clampf(reverse_hold_pct, 0.0, 1.0), 5.0), UITheme.AMBER, true)
		draw_string(f_sm, Vector2(bx - 22, by + 20), "保持入倒挡 R", HORIZONTAL_ALIGNMENT_CENTER, bar_w + 44, 11, UITheme.AMBER)

	# Observation indicator pills below gauge (clean frosted backdrop, generous bottom margin)
	if show_look and reverse_hold_pct <= 0.01:
		var by := cy + r + 20.0
		draw_rect(Rect2(cx - 82, by, 164, 24), Color(0.045, 0.070, 0.092, 0.78), true)
		draw_rect(Rect2(cx - 82, by, 164, 24), UITheme.BORDER_SOFT, false, 1.0)
		var lc := UITheme.ACCENT if look_l_active else UITheme.INK_SECONDARY
		var rc := UITheme.ACCENT if look_r_active else UITheme.INK_SECONDARY
		draw_string(f_sm, Vector2(cx - 78, by + 16), ("● 左[%s]" if look_l_active else "○ 左[%s]") % look_l_key, HORIZONTAL_ALIGNMENT_CENTER, 76, 12, lc)
		draw_string(f_sm, Vector2(cx + 2, by + 16), ("● 右[%s]" if look_r_active else "○ 右[%s]") % look_r_key, HORIZONTAL_ALIGNMENT_CENTER, 76, 12, rc)
