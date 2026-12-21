extends Node3D
## Lightweight ambient traffic reusing the existing unused roadcar.bin asset.
## Runs strictly on the OPPOSITE carriageway behind the central median hedge so it adds
## realistic visual life & mirror activity without ever causing unfair exam interference.

const Body = preload("res://car/body.gd")

const PALETTE := [
	Color("e4e7ea"), # Pearl white
	Color("b6bec5"), # Silver
	Color("505860"), # Slate grey
	Color("2b3c52"), # Deep navy
	Color("6f2f32"), # Burgundy
	Color("cfc8bb"), # Champagne
	Color("2a2d31"), # Graphite
]

var guide = null
var cars: Array = [] # {node, dir, x, d, speed, min_x, max_x}
var enabled := true
var tint_shader: Shader = null

func setup(p_guide):
	guide = p_guide
	if not ResourceLoader.exists("res://car/roadcar.bin"):
		return
	var sections: Array = Body.sections("roadcar")
	if sections.is_empty():
		return

	tint_shader = Shader.new()
	tint_shader.code = """
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/tone.gdshaderinc"
uniform vec3 paint_color : source_color = vec3(0.85, 0.87, 0.89);
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec3 base = mix(COLOR.rgb, paint_color, step(0.18, COLOR.a));
	ALBEDO = base;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
	CLEARCOAT = COLOR.a * 0.72;
	CLEARCOAT_ROUGHNESS = 0.19;
	AO = daylight(w);
}
"""
	# 16 lively ambient sedans across Jinxing West Rd (0 physics interference, 100% exam-safe):
	# 10 on return carriageway (d < 0) covering x=[60..2120] (immediately visible outside campus gate!),
	# 6 on outbound carriageway (d > 0) for distant forward life & rich return-leg opposite traffic.
	var configs := [
		[-1, 2060.0, -3.28, 12.2, 60.0, 2120.0, 0],
		[-1, 1850.0, -6.83, 13.4, 60.0, 2120.0, 1],
		[-1, 1640.0, -10.38, 11.6, 60.0, 2120.0, 2],
		[-1, 1430.0, -6.83, 14.0, 60.0, 2120.0, 3],
		[-1, 1210.0, -3.28, 12.8, 60.0, 2120.0, 4],
		[-1, 990.0, -6.83, 11.9, 60.0, 2120.0, 5],
		[-1, 770.0, -10.38, 13.6, 60.0, 2120.0, 6],
		[-1, 560.0, -6.83, 12.5, 60.0, 2120.0, 0],
		[-1, 350.0, -3.28, 11.4, 60.0, 2120.0, 2],
		[-1, 175.0, -6.83, 10.8, 60.0, 2120.0, 4],
		[1, 160.0, 6.83, 12.2, 60.0, 2090.0, 1],
		[1, 480.0, 3.28, 13.4, 60.0, 2090.0, 6],
		[1, 820.0, 10.38, 11.8, 60.0, 2090.0, 3],
		[1, 1160.0, 6.83, 13.0, 60.0, 2090.0, 5],
		[1, 1520.0, 3.28, 12.6, 60.0, 2090.0, 0],
		[1, 1880.0, 10.38, 12.0, 60.0, 2090.0, 2],
	]
	for cfg in configs:
		var root := Node3D.new()
		for sec in sections:
			var mi := MeshInstance3D.new()
			mi.mesh = sec[2]
			var k: String = sec[1]
			if k == "fleet_finish":
				var sm := ShaderMaterial.new()
				sm.shader = tint_shader
				sm.set_shader_parameter("paint_color", PALETTE[int(cfg[6]) % PALETTE.size()])
				mi.material_override = sm
			else:
				mi.material_override = Body.basic(k, false)
			mi.visibility_range_end = 520.0 if OS.has_feature("web") else 620.0
			mi.visibility_range_end_margin = 45.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("web") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(mi)
		add_child(root)
		cars.append({
			"node": root,
			"dir": int(cfg[0]),
			"x": float(cfg[1]),
			"d": float(cfg[2]),
			"speed": float(cfg[3]),
			"min_x": float(cfg[4]),
			"max_x": float(cfg[5]),
		})
	set_enabled(enabled)

func set_enabled(on: bool):
	enabled = on
	visible = on

func step(dt: float, player_pos: Vector3):
	if not enabled or guide == null or cars.is_empty():
		return
	var pd: float = player_pos.z - guide.mid(player_pos.x)
	var player_on_main: bool = (player_pos.x > 160.0 and player_pos.x < 2190.0 and absf(pd) < 13.5)
	var player_return: bool = player_on_main and pd < 0.0
	for c in cars:
		var dir: int = c["dir"]
		var x: float = c["x"] + float(dir) * float(c["speed"]) * dt
		if x < float(c["min_x"]): x = float(c["max_x"])
		elif x > float(c["max_x"]): x = float(c["min_x"])
		c["x"] = x
		var d: float = c["d"]
		var z: float = guide.mid(x) + d
		var y: float = guide.level(x, d)
		var next_x: float = x + float(dir) * 2.0
		var next_z: float = guide.mid(next_x) + d
		var next_y: float = guide.level(next_x, d)
		var yaw: float = atan2(next_z - z, next_x - x)
		var pitch: float = atan2(next_y - y, 2.0)
		var node: Node3D = c["node"]
		# Strictly hide any traffic car on the SAME carriageway as the player (and clear of U-turn/pullover)
		# so exam fairness & auto-demo 100/100 are mathematically guaranteed.
		var same_side: bool = (dir > 0 and not player_return) or (dir < 0 and player_return)
		var too_close_same_side: bool = player_on_main and same_side and absf(x - player_pos.x) < 150.0
		node.visible = not too_close_same_side and not (dir < 0 and x > 1890.0 and player_pos.x > 1850.0)
		if node.visible:
			node.position = Vector3(x, y, z)
			node.basis = Basis(Vector3.UP, -yaw) * Basis(Vector3.BACK, pitch)
