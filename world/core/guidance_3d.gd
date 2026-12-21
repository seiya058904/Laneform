extends Node3D
## Practice-mode restrained world-space visual guidance.
## Strictly aligned with guide.bin road elevation (+0.07m offset), zero z-fighting,
## never obscures real road markings, and is strictly hidden during standard Exam mode.

const ARROW_COUNT := 10
const ARROW_SPACING := 6.5

var guide = null
var arrow_mm: MultiMeshInstance3D = null
var arrow_mat: ShaderMaterial = null
var pull_strip: MeshInstance3D = null
var pull_mat: StandardMaterial3D = null
var rail_l: MeshInstance3D = null
var rail_r: MeshInstance3D = null
var rail_mat: StandardMaterial3D = null
var zone_bar: MeshInstance3D = null
var zone_mat: StandardMaterial3D = null

var _enabled := false
var _time := 0.0
var _straight_ref_d := 3.28
var _straight_locked := false

func setup(p_guide):
	guide = p_guide
	_build_arrows()
	_build_pull_strip()
	_build_straight_rails()
	_build_zone_bar()
	set_enabled(false)

func _build_arrows():
	# Sleek ground chevron arrow mesh (+X forward)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [
		Vector3(0.95, 0.0, 0.0),
		Vector3(-0.35, 0.0, -1.05),
		Vector3(-0.85, 0.0, -1.05),
		Vector3(0.28, 0.0, 0.0),
		Vector3(-0.85, 0.0, 1.05),
		Vector3(-0.35, 0.0, 1.05),
	]
	# Left wing
	for i in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(pts[i])
	# Right wing
	for i in [0, 3, 4, 0, 4, 5]:
		st.add_vertex(pts[i])
	st.generate_normals()
	var mesh := st.commit()

	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform vec4 base_color : source_color = vec4(0.18, 0.83, 0.63, 0.42);
uniform float pulse_t = 0.0;
void fragment(){
	float wave = 0.62 + 0.38 * sin(pulse_t * 3.8);
	ALBEDO = base_color.rgb;
	ALPHA = base_color.a * wave;
}
"""
	arrow_mat = ShaderMaterial.new()
	arrow_mat.shader = sh

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.mesh = mesh
	mm.instance_count = ARROW_COUNT
	arrow_mm = MultiMeshInstance3D.new()
	arrow_mm.multimesh = mm
	arrow_mm.material_override = arrow_mat
	arrow_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow_mm.extra_cull_margin = 120.0
	add_child(arrow_mm)

func _build_pull_strip():
	# 30 cm tolerance strip right inside white edge line (d = -12.095 -> [-12.095, -11.795])
	var pm := PlaneMesh.new()
	pm.size = Vector2(96.0, 0.30)
	pull_mat = StandardMaterial3D.new()
	pull_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pull_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pull_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	pull_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pull_mat.albedo_color = Color(0.18, 0.84, 0.62, 0.34)
	pull_strip = MeshInstance3D.new()
	pull_strip.mesh = pm
	pull_strip.material_override = pull_mat
	pull_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pull_strip.visible = false
	add_child(pull_strip)

func _build_straight_rails():
	var pm := PlaneMesh.new()
	pm.size = Vector2(100.0, 0.08)
	rail_mat = StandardMaterial3D.new()
	rail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rail_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	rail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rail_mat.albedo_color = Color(0.18, 0.84, 0.62, 0.48)
	rail_l = MeshInstance3D.new()
	rail_l.mesh = pm
	rail_l.material_override = rail_mat
	rail_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rail_l.visible = false
	add_child(rail_l)
	rail_r = MeshInstance3D.new()
	rail_r.mesh = pm
	rail_r.material_override = rail_mat
	rail_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rail_r.visible = false
	add_child(rail_r)

func _build_zone_bar():
	# Subtle horizontal threshold marker right before crosswalk/bus/signal stop line
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.7, 9.6)
	zone_mat = StandardMaterial3D.new()
	zone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zone_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	zone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	zone_mat.albedo_color = Color(0.96, 0.66, 0.16, 0.36)
	zone_bar = MeshInstance3D.new()
	zone_bar.mesh = pm
	zone_bar.material_override = zone_mat
	zone_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone_bar.visible = false
	add_child(zone_bar)

func set_enabled(on: bool):
	_enabled = on
	visible = on

func step(real_dt: float, s_pos: float, player_pos: Vector3, d: float, guide_level: int, judge):
	var show_world := _enabled and guide_level >= 1 and guide != null
	visible = show_world
	if not show_world:
		return
	_time += real_dt
	arrow_mat.set_shader_parameter("pulse_t", _time)

	# Full guide (2): 10 arrows; Slim guide (1): 5 arrows
	var n_active := ARROW_COUNT if guide_level >= 2 else 5
	var flow := fmod(_time * 4.5, ARROW_SPACING)
	var mm := arrow_mm.multimesh
	var max_s: float = guide.length
	for i in ARROW_COUNT:
		var s := s_pos + 7.5 + float(i) * ARROW_SPACING + flow
		if i >= n_active or s > max_s - 2.0:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -100, 0)))
			continue
		var px: float = guide.sample(s, guide.PX)
		var py: float = guide.sample(s, guide.PY)
		var pz: float = guide.sample(s, guide.PZ)
		var yaw: float = guide.sample(s, guide.YAW)
		var pitch: float = guide.sample(s, guide.PITCH)
		var roll: float = guide.sample(s, guide.ROLL)
		var b := Basis(Vector3.UP, -yaw) * Basis(Vector3.BACK, pitch) * Basis(Vector3.RIGHT, roll)
		var sc := 0.85 if i < 2 else (1.0 - float(i) * 0.04)
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * sc), Vector3(px, py + 0.08, pz)))

	# Highlight color responds subtly to active task urgency
	var px_now := player_pos.x
	var urgent: bool = judge.sig_dir != 0 and judge.sig_age <= 3.0
	var col := Color(0.96, 0.65, 0.14, 0.44) if urgent else Color(0.18, 0.83, 0.63, 0.36)
	arrow_mat.set_shader_parameter("base_color", col)

	# Straight-line ±30 cm rails
	var near_straight := (d > 0.0 and px_now >= 1720.0 and px_now <= 1890.0)
	rail_l.visible = near_straight
	rail_r.visible = near_straight
	if near_straight:
		if judge.straight_active:
			_straight_ref_d = judge.straight_start_d
			_straight_locked = true
		elif not _straight_locked or px_now < 1770.0:
			_straight_ref_d = d
		var err := absf(d - _straight_ref_d) if judge.straight_active else 0.0
		rail_mat.albedo_color = Color(0.94, 0.33, 0.31, 0.65) if err > 0.25 else (Color(0.96, 0.65, 0.14, 0.56) if err > 0.18 else Color(0.18, 0.84, 0.62, 0.48))
		var rx := 1825.0
		var z_mid: float = guide.mid(rx)
		var yaw_r := atan2(guide.mid(rx + 2.0) - z_mid, 2.0)
		var b_r := Basis(Vector3.UP, -yaw_r)
		var y_r: float = guide.level(rx, _straight_ref_d) + 0.075
		rail_l.position = Vector3(rx, y_r, z_mid + _straight_ref_d - 0.30)
		rail_l.basis = b_r
		rail_r.position = Vector3(rx, y_r, z_mid + _straight_ref_d + 0.30)
		rail_r.basis = b_r
	else:
		_straight_locked = false

	# Pull-over 30 cm tolerance corridor (d = -12.095 -> edge inside 0.30 m)
	var near_pull := (d < 0.0 and px_now >= 1900.0 and px_now <= 2070.0)
	pull_strip.visible = near_pull
	if near_pull:
		var gap := (d - 0.852) - (-12.095)
		if gap < -0.02 or gap > 0.50:
			pull_mat.albedo_color = Color(0.96, 0.65, 0.14, 0.36) if gap > 0.50 else Color(0.94, 0.33, 0.31, 0.50)
		elif gap <= 0.30:
			pull_mat.albedo_color = Color(0.18, 0.84, 0.62, 0.48)
		else:
			pull_mat.albedo_color = Color(0.96, 0.72, 0.18, 0.44)
		var cx := 1962.0
		var zd: float = guide.mid(cx) - 11.945
		var yaw_p := atan2(guide.mid(cx + 2.0) - guide.mid(cx), 2.0)
		pull_strip.position = Vector3(cx, guide.level(cx, -11.945) + 0.075, zd)
		pull_strip.basis = Basis(Vector3.UP, -yaw_p)

	# Slowdown approach zone marker bar for crosswalk / bus / signal / 2nd crossing
	var show_bar := false
	var bar_pos := Vector3.ZERO
	var bar_yaw := 0.0
	if player_pos.x >= 84.0 and player_pos.x <= 103.0 and player_pos.z >= 91.0 and player_pos.z <= 135.0:
		show_bar = true
		bar_pos = Vector3(94.55, 0.075, 111.5)
		bar_yaw = -PI * 0.5
		zone_mat.albedo_color = Color(0.96, 0.66, 0.16, 0.40)
	elif d > 0.0 and d < 13.0:
		for xl in [429.27, 1131.0, 1326.0]:
			if px_now >= xl - 70.0 and px_now <= xl + 2.0:
				var bx: float = xl - 30.0
				var bz: float = guide.mid(bx) + 6.83
				bar_pos = Vector3(bx, guide.level(bx, 6.83) + 0.08, bz)
				bar_yaw = atan2(guide.mid(bx + 2.0) - guide.mid(bx), 2.0)
				zone_mat.albedo_color = Color(0.96, 0.66, 0.16, 0.36) if px_now < xl - 30.0 else Color(0.18, 0.84, 0.62, 0.38)
				show_bar = true
				break
	zone_bar.visible = show_bar
	if show_bar:
		zone_bar.position = bar_pos
		zone_bar.basis = Basis(Vector3.UP, -bar_yaw)
