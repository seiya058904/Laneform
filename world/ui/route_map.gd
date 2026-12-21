extends Control
## Real accurate route map thumbnail drawn straight from world/sim/guide.bin.
## Highlights the selected training segment and optionally shows live vehicle position.

const UITheme = preload("res://ui/theme.gd")

var pts: PackedVector2Array = PackedVector2Array()
var pt_times: PackedFloat32Array = PackedFloat32Array()
var bounds_min := Vector2.ZERO
var bounds_max := Vector2.ONE
var highlight_t0 := -1.0
var highlight_t1 := -1.0
var completed_ranges: Array = [] # Array of [t0, t1]
var car_pos := Vector2.ZERO
var has_car := false
var show_labels := true

func load_from_guide(guide, segments: Array = []):
	pts.clear()
	pt_times.clear()
	if guide == null:
		return
	var step := maxi(1, int(guide.n / 180))
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	var i := 0
	while i < guide.n:
		var px: float = guide.sample(float(i) * guide.ds, guide.PX)
		var pz: float = guide.sample(float(i) * guide.ds, guide.PZ)
		var pt: float = guide.sample(float(i) * guide.ds, guide.TIME)
		var v := Vector2(px, pz)
		pts.append(v)
		pt_times.append(pt)
		mn.x = minf(mn.x, v.x); mn.y = minf(mn.y, v.y)
		mx.x = maxf(mx.x, v.x); mx.y = maxf(mx.y, v.y)
		i += step
	# Ensure final point included
	var end_s: float = guide.length
	var ep := Vector2(guide.sample(end_s, guide.PX), guide.sample(end_s, guide.PZ))
	pts.append(ep)
	pt_times.append(guide.sample(end_s, guide.TIME))
	bounds_min = mn - Vector2(60.0, 55.0)
	bounds_max = mx + Vector2(60.0, 55.0)
	queue_redraw()

func set_highlight(t0: float, t1: float):
	if absf(highlight_t0 - t0) < 0.01 and absf(highlight_t1 - t1) < 0.01:
		return
	highlight_t0 = t0
	highlight_t1 = t1
	queue_redraw()

func set_completed_ranges(ranges: Array):
	completed_ranges = ranges
	queue_redraw()

func set_car(pos_xz: Vector2):
	has_car = true
	car_pos = pos_xz
	queue_redraw()

func _project(world_xz: Vector2) -> Vector2:
	var pad := Vector2(20.0, 18.0)
	var avail := size - pad * 2.0
	if avail.x <= 4.0 or avail.y <= 4.0:
		return size * 0.5
	var span := bounds_max - bounds_min
	var s := minf(avail.x / maxf(1.0, span.x), avail.y / maxf(1.0, span.y))
	var used := span * s
	var off := (size - used) * 0.5
	# Mirror Z so north/east matches natural top-down map readability (campus at bottom, main road diagonal up-right)
	return off + Vector2((world_xz.x - bounds_min.x) * s, (world_xz.y - bounds_min.y) * s)

func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.055, 0.074, 0.72), true)
	draw_rect(Rect2(Vector2.ZERO, size), UITheme.BORDER_SOFT, false, 1.0)
	if pts.size() < 2:
		return

	var base_pts := PackedVector2Array()
	base_pts.resize(pts.size())
	for i in pts.size():
		base_pts[i] = _project(pts[i])

	# Subtle route shadow & base track
	draw_polyline(base_pts, Color(1.0, 1.0, 1.0, 0.22), 4.0, true)

	# Completed segments in soft emerald
	for rng in completed_ranges:
		var seg := PackedVector2Array()
		for i in pts.size():
			if pt_times[i] >= float(rng[0]) - 0.5 and pt_times[i] <= float(rng[1]) + 0.5:
				seg.append(base_pts[i])
		if seg.size() >= 2:
			draw_polyline(seg, Color(0.176, 0.831, 0.627, 0.48), 4.5, true)

	# Highlighted active segment
	if highlight_t1 > highlight_t0:
		var hseg := PackedVector2Array()
		for i in pts.size():
			if pt_times[i] >= highlight_t0 - 0.5 and pt_times[i] <= highlight_t1 + 0.5:
				hseg.append(base_pts[i])
		if hseg.size() >= 2:
			draw_polyline(hseg, Color(0.176, 0.831, 0.627, 0.30), 11.0, true)
			draw_polyline(hseg, UITheme.ACCENT, 5.0, true)
			draw_circle(hseg[0], 5.5, UITheme.ACCENT)
			draw_circle(hseg[hseg.size() - 1], 4.5, Color(1.0, 1.0, 1.0, 0.92))

	# Landmarks
	if show_labels:
		var f := UITheme.font(500)
		var marks := [
			[Vector2(150.0, 255.5), "驾校"],
			[Vector2(751.0, 9.3), "铁路桥"],
			[Vector2(1825.0, -91.7), "直线100m"],
			[Vector2(2187.0, -128.9), "掉头"],
		]
		for m in marks:
			var p := _project(m[0])
			draw_circle(p, 2.8, Color(1.0, 1.0, 1.0, 0.65))
			draw_string(f, p + Vector2(6.0, -5.0), str(m[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.INK_SECONDARY)

	# Live player dot
	if has_car:
		var cp := _project(car_pos)
		draw_circle(cp, 6.5, Color(1.0, 1.0, 1.0, 0.92))
		draw_circle(cp, 4.2, UITheme.AMBER)
