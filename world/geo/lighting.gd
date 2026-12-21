extends WorldEnvironment
## Laneform V5 Photographic Lighting & Atmosphere Controller.
## Supports 3 CC0 Poly Haven sky presets (Sunny Daylight default, Soft Overcast, Golden Afternoon),
## calibrated Vulkan Forward+ vs WebGL 2.0 photometric parity, quality presets (0/1/2),
## and smooth dynamic bridge-underpass eye adaptation.

const SKY_PATHS := [
	"res://maps/sky_sunny_hdr.hdr",
	"res://maps/sky_hdr.hdr",
	"res://maps/sky_golden_hdr.hdr",
]

var sun := DirectionalLight3D.new()
var level := 1
var atmosphere := 0 # 0: Sunny Summer Morning (Default), 1: Soft Overcast, 2: Golden Afternoon
var sky_material := PanoramaSkyMaterial.new()
var _sky_cache: Dictionary = {}
var _base_exposure := 1.06
var _cur_exposure := 1.06

func _ready():
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if OS.has_feature("web") else Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.ssao_radius = 1.18
	env.ssao_intensity = 1.72
	env.ssao_power = 1.42
	env.ssao_detail = 0.78
	env.ssao_light_affect = 0.45
	env.ssao_ao_channel_affect = 0.10
	env.ssil_radius = 2.8
	env.ssil_intensity = 0.55
	env.ssr_max_steps = 36
	env.ssr_fade_in = 0.18
	env.ssr_fade_out = 1.8
	env.ssr_depth_tolerance = 0.24
	env.glow_normalized = false
	env.glow_intensity = 0.22
	env.glow_strength = 0.68
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.28
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment = env

	sun.shadow_enabled = true
	sun.shadow_bias = 0.025
	sun.shadow_normal_bias = 0.72
	sun.shadow_opacity = 0.96
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.19
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_fade_start = 0.85
	sun.directional_shadow_blend_splits = true
	add_child(sun)

	set_atmosphere(atmosphere)
	quality(level)

func _load_sky(idx: int) -> Texture2D:
	var ci := clampi(idx, 0, SKY_PATHS.size() - 1)
	if _sky_cache.has(ci):
		return _sky_cache[ci]
	var p: String = SKY_PATHS[ci]
	var tex: Texture2D = null
	if ResourceLoader.exists(p):
		tex = load(p)
	elif ResourceLoader.exists("res://maps/sky_hdr.hdr"):
		tex = load("res://maps/sky_hdr.hdr")
	_sky_cache[ci] = tex
	return tex

func set_atmosphere(idx: int):
	atmosphere = clampi(idx, 0, 2)
	var is_web := OS.has_feature("web")
	var env := environment
	if env == null:
		return
	var tex := _load_sky(atmosphere)
	if tex != null:
		sky_material.panorama = tex

	if atmosphere == 0:
		# Flagship Sunny Beijing Summer Daylight: crisp sun/shadow sculpting + clear blue-cloud reflections
		env.sky_rotation.y = 0.62
		sky_material.energy_multiplier = 0.82 if is_web else 1.06
		env.ambient_light_sky_contribution = 0.88 if is_web else 0.94
		env.ambient_light_color = Color("bdd2e8") if is_web else Color("c9ddf0")
		env.ambient_light_energy = 0.54 if is_web else 0.72
		env.fog_light_color = Color("cadced") if is_web else Color("cfe1f2")
		env.fog_light_energy = 0.96 if is_web else 1.04
		env.fog_density = 0.00036
		env.fog_aerial_perspective = 0.38
		env.fog_sky_affect = 0.13
		env.fog_sun_scatter = 0.28
		sun.rotation_degrees = Vector3(-44.0, 34.0, 0.0)
		sun.light_color = Color("fff3df") if is_web else Color("fff0d6")
		sun.light_energy = 1.24 if is_web else 2.62
		_base_exposure = 0.86 if is_web else 1.04
		env.adjustment_enabled = not is_web
		env.adjustment_contrast = 1.05
		env.adjustment_saturation = 1.04
		env.adjustment_brightness = 1.0
	elif atmosphere == 1:
		# Classic Soft Overcast (refined neutral balance vs V4)
		env.sky_rotation.y = -0.8
		sky_material.energy_multiplier = 0.78 if is_web else 1.00
		env.ambient_light_sky_contribution = 0.88 if is_web else 0.92
		env.ambient_light_color = Color("c8d6e4")
		env.ambient_light_energy = 0.58 if is_web else 0.82
		env.fog_light_color = Color("d4dde6")
		env.fog_light_energy = 0.98
		env.fog_density = 0.00042
		env.fog_aerial_perspective = 0.30
		env.fog_sky_affect = 0.11
		env.fog_sun_scatter = 0.18
		sun.rotation_degrees = Vector3(-52.0, 29.0, 0.0)
		sun.light_color = Color("f6f6f8") if is_web else Color("fff4e4")
		sun.light_energy = 1.12 if is_web else 1.98
		_base_exposure = 0.88 if is_web else 1.08
		env.adjustment_enabled = not is_web
		env.adjustment_contrast = 1.03
		env.adjustment_saturation = 1.01
		env.adjustment_brightness = 1.0
	else:
		# Warm Golden Late Afternoon (optional scenic mood)
		env.sky_rotation.y = 1.25
		sky_material.energy_multiplier = 0.84 if is_web else 1.04
		env.ambient_light_sky_contribution = 0.86 if is_web else 0.92
		env.ambient_light_color = Color("d8c4b4")
		env.ambient_light_energy = 0.52 if is_web else 0.68
		env.fog_light_color = Color("e2c9b2")
		env.fog_light_energy = 0.95
		env.fog_density = 0.00040
		env.fog_aerial_perspective = 0.44
		env.fog_sky_affect = 0.16
		env.fog_sun_scatter = 0.42
		sun.rotation_degrees = Vector3(-22.0, 56.0, 0.0)
		sun.light_color = Color("ffd5a4") if is_web else Color("ffcf94")
		sun.light_energy = 1.26 if is_web else 2.55
		_base_exposure = 0.88 if is_web else 1.06
		env.adjustment_enabled = not is_web
		env.adjustment_contrast = 1.06
		env.adjustment_saturation = 1.05
		env.adjustment_brightness = 1.0

	_cur_exposure = _base_exposure
	env.tonemap_exposure = _cur_exposure

func step_exposure(dt: float, in_tunnel_factor: float, seated: bool):
	if environment == null:
		return
	# Smooth camera/human eye adaptation entering the dark railway underpass and inside the cabin.
	var boost := in_tunnel_factor * (0.14 if seated else 0.09) + (0.04 if seated else 0.0)
	var target := _base_exposure + boost
	_cur_exposure = lerpf(_cur_exposure, target, 1.0 - exp(-clampf(dt, 0.001, 0.1) * 2.6))
	environment.tonemap_exposure = _cur_exposure

func quality(q: int):
	level = clampi(q, 0, 2)
	var view := get_viewport()
	var is_web := OS.has_feature("web")
	environment.ssao_enabled = (level >= 1 and not is_web)
	environment.glow_enabled = (level >= 2 and not is_web)
	environment.ssil_enabled = (level >= 2 and not is_web)
	environment.ssr_enabled = (level >= 2 and not is_web)
	sun.directional_shadow_max_distance = [116.0, 185.0, 260.0][level] if not is_web else [80.0, 130.0, 175.0][level]
	sun.light_angular_distance = [0.0, 0.65, 1.35][level] if not is_web else [0.0, 0.30, 0.65][level]
	sun.shadow_blur = [1.0, 1.12, 1.32][level]
	if is_web:
		view.msaa_3d = Viewport.MSAA_DISABLED
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 2048][level], true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	else:
		view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192][level], true)
		RenderingServer.directional_soft_shadow_filter_set_quality([
			RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
			RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
			RenderingServer.SHADOW_QUALITY_SOFT_HIGH
		][level])
	set_atmosphere(atmosphere)
