extends Control
## Practice-mode top-down pull-over edge distance radar.
## Clearly visualizes the white edge line (d = -12.095), the 0-30 cm emerald zone,
## 30-50 cm amber zone, and the live car body offset in centimetres.

const UITheme = preload("res://ui/theme.gd")

var gap_m := 0.8 # positive = inside edge line, negative = crossed edge line
var yaw_err_rad := 0.0

func set_gap(p_gap_m: float, p_yaw_err_rad: float = 0.0):
	gap_m = p_gap_m
	yaw_err_rad = p_yaw_err_rad
	queue_redraw()

func _draw():
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.068, 0.092, 0.88), true)
	draw_rect(Rect2(Vector2.ZERO, size), UITheme.BORDER_SOFT, false, 1.0)

	# Dedicated right schematic lane area (never overlaps left numeric column)
	var edge_x := w - 20.0
	var lane_left := w - 118.0
	var ppm := 46.0
	# Ideal 0..30 cm strip
	draw_rect(Rect2(edge_x - 0.30 * ppm, 10.0, 0.30 * ppm, h - 20.0), Color(0.176, 0.831, 0.627, 0.30), true)
	# Acceptable 30..50 cm strip
	draw_rect(Rect2(edge_x - 0.50 * ppm, 10.0, 0.20 * ppm, h - 20.0), Color(0.961, 0.651, 0.137, 0.22), true)
	# White edge line
	draw_line(Vector2(edge_x, 8.0), Vector2(edge_x, h - 8.0), Color(0.96, 0.96, 0.94, 0.95), 3.0)

	# Car right-side tire reference box (clamped inside schematic box)
	var clamped_gap := clampf(gap_m, -0.25, 1.35)
	var car_right_x := maxf(lane_left + 28.0, edge_x - clamped_gap * ppm)
	var car_w := 26.0
	var car_h := h - 28.0
	var status_col := UITheme.ACCENT if (gap_m >= 0.0 and gap_m <= 0.30) else (UITheme.AMBER if (gap_m > 0.30 and gap_m <= 0.50) else UITheme.DANGER)
	draw_rect(Rect2(car_right_x - car_w, (h - car_h) * 0.5, car_w, car_h), Color(0.86, 0.90, 0.93, 0.88), true)
	draw_rect(Rect2(car_right_x - car_w, (h - car_h) * 0.5, car_w, car_h), status_col, false, 2.0)

	# Left text readout column (clean, zero overlap)
	var f := UITheme.font(700)
	var gap_txt := ""
	if gap_m < -0.02:
		gap_txt = "压线 %.0f cm" % (gap_m * 100.0)
	elif gap_m >= 2.0:
		gap_txt = "%.1f m" % gap_m
	else:
		gap_txt = "%.0f cm" % (gap_m * 100.0)
	draw_string(f, Vector2(12.0, 24.0), "靠边边距", HORIZONTAL_ALIGNMENT_LEFT, 96, 11, UITheme.INK_SECONDARY)
	draw_string(f, Vector2(12.0, 48.0), gap_txt, HORIZONTAL_ALIGNMENT_LEFT, 98, 17, status_col)
	draw_string(UITheme.font(400), Vector2(12.0, 68.0), "目标 ≤30 cm", HORIZONTAL_ALIGNMENT_LEFT, 96, 11, UITheme.INK_MUTED)
