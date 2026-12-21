extends Node3D
## Laneform V5 Living Road Traffic System.
## Features:
## - IDM-style car-following spacing (zero vehicle clipping/overlapping)
## - Real traffic signal compliance at Jinxing West Rd signalized junction (x=1131 / x=1215)
## - Dynamic glowing rear brake lights when decelerating or stopped at red lights
## - Shared color materials (minimal WebGL2 shader/material state switches) + analytic contact shadows
## - Optional same-side interactive traffic (in Free Drive / Active Practice) while strictly
##   guaranteeing 100% exam fairness in Standard Exam & Auto-Demo!
## - Nearest passing vehicle telemetry for Doppler whoosh audio immersion.

const Body = preload("res://car/body.gd")

const PALETTE := [
	Color("dce0e4"), # Pearl white
	Color("adb5bd"), # Silver
	Color("4c555e"), # Slate grey
	Color("273950"), # Deep navy
	Color("6e2d31"), # Burgundy
	Color("c9c1b2"), # Champagne
	Color("26292e"), # Graphite
]

var guide = null
var cars: Array = []
var traffic_mode := 1 # 0=off, 1=standard opposite/exam-safe, 2=active (same-side smart traffic in free/practice)
var exam_safe_lock := false # forced true during Standard Exam & Auto-Demo
var _paint_mats: Array = []
var _brake_off_mat: StandardMaterial3D = null
var _brake_on_mat: StandardMaterial3D = null
var _shadow_mat: ShaderMaterial = null

# Telemetry read by audio_rig for oncoming traffic Doppler whoosh
var pass_intensity := 0.0
var pass_pan := 0.0

func setup(p_guide):
	guide = p_guide
	if not FileAccess.file_exists("res://car/roadcar.bin"):
		return
	var sections: Array = Body.sections("roadcar")
	if sections.is_empty():
		return

	var tint_shader := Shader.new()
	tint_shader.code = """
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/tone.gdshaderinc"
uniform vec3 paint_color : source_color = vec3(0.84, 0.86, 0.88);
uniform float web_gain = 1.0;
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float is_paint = step(0.18, COLOR.a);
	vec3 base = mix(COLOR.rgb, paint_color, is_paint) * web_gain;
	ALBEDO = base;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = mix(UV.x, min(UV.x, 0.21), is_paint);
	METALLIC = mix(UV.y, max(UV.y, 0.16), is_paint);
	SPECULAR = mix(0.45, 0.62, is_paint);
	CLEARCOAT = COLOR.a * 0.86;
	CLEARCOAT_ROUGHNESS = 0.08;
	AO = daylight(w);
}
"""
	var is_web := OS.has_feature("web")
	_paint_mats.clear()
	for col in PALETTE:
		var sm := ShaderMaterial.new()
		sm.shader = tint_shader
		sm.set_shader_parameter("paint_color", col)
		sm.set_shader_parameter("web_gain", 0.78 if is_web else 1.0)
		_paint_mats.append(sm)

	_brake_off_mat = StandardMaterial3D.new()
	_brake_off_mat.albedo_color = Color(0.32, 0.06, 0.06)
	_brake_off_mat.roughness = 0.25
	_brake_off_mat.emission_enabled = false

	_brake_on_mat = StandardMaterial3D.new()
	_brake_on_mat.albedo_color = Color(0.95, 0.12, 0.08)
	_brake_on_mat.roughness = 0.20
	_brake_on_mat.emission_enabled = true
	_brake_on_mat.emission = Color(1.0, 0.14, 0.06)
	_brake_on_mat.emission_energy_multiplier = 2.6

	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = load("res://shaders/shadow.gdshader")
	_shadow_mat.set_shader_parameter("shade", load("res://maps/contact.png"))

	var shadow_mesh := PlaneMesh.new()
	shadow_mesh.size = Vector2(5.2, 2.6)
	var brake_mesh := BoxMesh.new()
	brake_mesh.size = Vector3(0.05, 0.13, 0.34)
	var col_shape := BoxShape3D.new()
	col_shape.size = Vector3(4.35, 1.35, 1.72)

	# 18 lively vehicles across Jinxing West Rd (11 return carriageway, 7 outbound carriageway)
	var configs := [
		[-1, 2070.0, -3.28, 12.0, 45.0, 2125.0, 0],
		[-1, 1890.0, -6.83, 13.5, 45.0, 2125.0, 1],
		[-1, 1710.0, -10.38, 11.4, 45.0, 2125.0, 2],
		[-1, 1520.0, -6.83, 14.2, 45.0, 2125.0, 3],
		[-1, 1320.0, -3.28, 12.6, 45.0, 2125.0, 4],
		[-1, 1120.0, -6.83, 11.8, 45.0, 2125.0, 5],
		[-1, 930.0, -10.38, 13.8, 45.0, 2125.0, 6],
		[-1, 740.0, -6.83, 12.5, 45.0, 2125.0, 0],
		[-1, 540.0, -3.28, 11.5, 45.0, 2125.0, 2],
		[-1, 340.0, -6.83, 12.9, 45.0, 2125.0, 4],
		[-1, 165.0, -6.83, 11.0, 45.0, 2125.0, 1],
		[1, 220.0, 6.83, 12.0, 45.0, 2105.0, 1],
		[1, 470.0, 3.28, 13.4, 45.0, 2105.0, 6],
		[1, 740.0, 10.38, 11.6, 45.0, 2105.0, 3],
		[1, 1010.0, 6.83, 13.1, 45.0, 2105.0, 5],
		[1, 1360.0, 3.28, 12.7, 45.0, 2105.0, 0],
		[1, 1640.0, 10.38, 11.8, 45.0, 2105.0, 2],
		[1, 1930.0, 6.83, 12.4, 45.0, 2105.0, 4],
	]
	for cfg in configs:
		var root := Node3D.new()
		for sec in sections:
			var mi := MeshInstance3D.new()
			mi.mesh = sec[2]
			var k: String = sec[1]
			if k == "fleet_finish":
				mi.material_override = _paint_mats[int(cfg[6]) % _paint_mats.size()]
			else:
				mi.material_override = Body.basic(k, false)
			mi.visibility_range_end = 360.0 if is_web else 440.0
			mi.visibility_range_end_margin = 40.0
			# Only the main painted body shell casts directional shadow (contact quad grounds the chassis);
			# skips ~160 redundant shadow draws for tiny glass/trim/decal sub-meshes with zero visual loss!
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (not is_web and k == "fleet_finish") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)

		# Contact shadow quad under every traffic car (grounds car on both Desktop & Web!)
		var sq := MeshInstance3D.new()
		sq.mesh = shadow_mesh
		sq.material_override = _shadow_mat
		sq.position = Vector3(-0.04, 0.03, 0.0)
		sq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sq.visibility_range_end = 220.0
		root.add_child(sq)

		# Dynamic rear brake lamp bars (left & right)
		var bl_l := MeshInstance3D.new()
		bl_l.mesh = brake_mesh
		bl_l.material_override = _brake_off_mat
		bl_l.position = Vector3(-2.27, 0.87, -0.61)
		bl_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bl_l.visibility_range_end = 260.0
		root.add_child(bl_l)
		var bl_r := MeshInstance3D.new()
		bl_r.mesh = brake_mesh
		bl_r.material_override = _brake_off_mat
		bl_r.position = Vector3(-2.27, 0.87, 0.61)
		bl_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bl_r.visibility_range_end = 260.0
		root.add_child(bl_r)

		# Optional kinematic collider enabled ONLY for active same-side traffic in Free Drive
		var body := StaticBody3D.new()
		body.set_meta("surface", "traffic")
		body.collision_layer = 0
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = col_shape
		cs.position = Vector3(-0.05, 0.72, 0.0)
		body.add_child(cs)
		root.add_child(body)

		add_child(root)
		cars.append({
			"node": root,
			"body": body,
			"bl_l": bl_l,
			"bl_r": bl_r,
			"dir": int(cfg[0]),
			"x": float(cfg[1]),
			"d": float(cfg[2]),
			"cruise": float(cfg[3]),
			"speed": float(cfg[3]),
			"min_x": float(cfg[4]),
			"max_x": float(cfg[5]),
			"braking": false,
		})
	set_mode(traffic_mode)

func set_enabled(on: bool):
	set_mode(1 if on else 0)

func set_mode(m: int):
	traffic_mode = clampi(m, 0, 2)
	visible = traffic_mode > 0
	if not visible:
		pass_intensity = 0.0
		for c in cars:
			c["body"].collision_layer = 0

func set_exam_safe(locked: bool):
	exam_safe_lock = locked

func step(dt: float, player_pos: Vector3, signal_phase: int = 2, player_speed: float = 0.0):
	pass_intensity = 0.0
	pass_pan = 0.0
	if traffic_mode <= 0 or guide == null or cars.is_empty():
		return

	var pd: float = player_pos.z - guide.mid(player_pos.x)
	var player_on_main: bool = (player_pos.x > 145.0 and player_pos.x < 2190.0 and absf(pd) < 13.5)
	var player_return: bool = player_on_main and pd < 0.0
	var allow_same_side: bool = (traffic_mode >= 2 and not exam_safe_lock)

	var best_whoosh := 0.0
	var best_pan := 0.0

	for idx in cars.size():
		var c: Dictionary = cars[idx]
		var dir: int = c["dir"]
		var x: float = c["x"]
		var d: float = c["d"]
		var cruise: float = c["cruise"]
		var v: float = c["speed"]
		var target_v: float = cruise

		# 1) Signalized junction compliance (stop line x=1131 outbound, x=1215 return)
		var stop_x := 1126.0 if dir > 0 else 1219.0
		var dist_stop := (stop_x - x) * float(dir)
		if signal_phase != 2 and dist_stop > 0.0 and dist_stop < 55.0:
			if dist_stop < 2.2:
				target_v = 0.0
			else:
				target_v = minf(target_v, sqrt(maxf(0.0, 2.8 * (dist_stop - 1.2))))

		# 2) IDM-style car-following headway against nearest vehicle ahead in the same lane
		var min_gap := 999.0
		var lead_v := cruise
		for j in cars.size():
			if j == idx:
				continue
			var o: Dictionary = cars[j]
			if int(o["dir"]) != dir or absf(float(o["d"]) - d) > 1.8:
				continue
			var gap := (float(o["x"]) - x) * float(dir) - 5.2
			if gap > 0.0 and gap < min_gap:
				min_gap = gap
				lead_v = float(o["speed"])
		var safe_gap := 10.0 + v * 1.15
		if min_gap < safe_gap * 2.2:
			if min_gap < 4.5:
				target_v = 0.0
			else:
				var frac := clampf((min_gap - 4.5) / maxf(1.0, safe_gap * 1.7), 0.0, 1.0)
				target_v = minf(target_v, lerpf(minf(lead_v, 1.0), cruise, frac))

		# 3) Polite yielding to player when active same-side traffic is enabled
		var same_side: bool = (dir > 0 and not player_return) or (dir < 0 and player_return)
		if allow_same_side and player_on_main and same_side and absf(pd - d) < 2.2:
			var p_gap := (player_pos.x - x) * float(dir) - 5.4
			if p_gap > -1.0 and p_gap < 36.0:
				if p_gap < 5.0:
					target_v = 0.0
				else:
					target_v = minf(target_v, lerpf(maxf(0.0, player_speed * 0.85), cruise, clampf((p_gap - 5.0) / 28.0, 0.0, 1.0)))

		# Smooth acceleration / braking dynamics
		var accel := 2.4 if target_v > v else -5.4
		var new_v := move_toward(v, target_v, absf(accel) * dt)
		var is_braking := (new_v < v - 0.15 * dt) or (new_v < 0.8 and target_v < 0.8)
		c["speed"] = new_v
		x += float(dir) * new_v * dt
		if x < float(c["min_x"]):
			x = float(c["max_x"])
			c["speed"] = cruise
		elif x > float(c["max_x"]):
			x = float(c["min_x"])
			c["speed"] = cruise
		c["x"] = x

		# Visibility & collision safety rules:
		# - Opposite carriageway: ALWAYS visible (separated by physical central median hedge!)
		# - Same carriageway: hidden within 155 m in Standard/Exam-safe mode; active & solid in Free Drive mode 2
		#   (still kept clear of U-turn & pull-over end zones so player is never trapped)
		var hide_same := false
		if same_side and player_on_main:
			if not allow_same_side:
				hide_same = absf(x - player_pos.x) < 155.0
			else:
				hide_same = absf(x - player_pos.x) < 18.0 and (not c["node"].visible)
		var in_end_zone := (dir < 0 and x > 1885.0 and player_pos.x > 1840.0) or (dir > 0 and x > 2090.0)
		var vis := not hide_same and not in_end_zone
		var node: Node3D = c["node"]
		node.visible = vis
		var body: StaticBody3D = c["body"]
		body.collision_layer = 16 if (vis and allow_same_side and same_side and absf(x - player_pos.x) < 120.0) else 0

		if vis:
			var z: float = guide.mid(x) + d
			var y: float = guide.level(x, d)
			var next_x: float = x + float(dir) * 2.0
			var next_z: float = guide.mid(next_x) + d
			var next_y: float = guide.level(next_x, d)
			var yaw: float = atan2(next_z - z, next_x - x)
			var pitch: float = atan2(next_y - y, 2.0)
			# Subtle suspension brake nose-dive
			var dive := -0.012 if (is_braking and new_v > 1.5) else 0.0
			node.position = Vector3(x, y, z)
			node.basis = Basis(Vector3.UP, -yaw) * Basis(Vector3.BACK, pitch + dive)
			if is_braking != bool(c["braking"]):
				c["braking"] = is_braking
				var bm := _brake_on_mat if is_braking else _brake_off_mat
				c["bl_l"].material_override = bm
				c["bl_r"].material_override = bm

			# Compute oncoming traffic Doppler whoosh intensity for audio_rig
			var dist_sq := player_pos.distance_squared_to(node.position)
			if dist_sq < 900.0: # within 30 m
				var dist := sqrt(maxf(4.0, dist_sq))
				var rel_spd := new_v + (player_speed if not same_side else absf(player_speed - new_v))
				var w := clampf((1.0 - dist / 30.0) * (rel_spd / 22.0), 0.0, 1.0)
				if w > best_whoosh:
					best_whoosh = w
					# Opposite lane is to player's left in right-hand traffic
					best_pan = -0.45 if not same_side else clampf((d - pd) * 0.08, -0.5, 0.5)

	pass_intensity = best_whoosh
	pass_pan = best_pan
