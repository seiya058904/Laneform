extends WorldEnvironment

var sun=DirectionalLight3D.new()
var level:=1
var sky_material:=PanoramaSkyMaterial.new()

func _ready():
	var env:=Environment.new()
	var sky:=Sky.new()
	sky_material.panorama=load("res://maps/sky_hdr.hdr")
	sky_material.energy_multiplier=1.02
	sky.sky_material=sky_material
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.sky=sky
	env.sky_rotation.y=-.8
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=.92
	env.ambient_light_color=Color("ccdbe8")
	env.ambient_light_energy=.86
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=1.12
	env.fog_enabled=true
	env.fog_density=.00046
	env.fog_aerial_perspective=.28
	env.fog_light_color=Color("dce4ec")
	env.fog_light_energy=1.04
	env.fog_sky_affect=.11
	env.fog_sun_scatter=.22
	env.ssao_radius=1.32
	env.ssao_intensity=1.62
	env.ssao_power=1.35
	env.ssao_detail=.75
	env.ssao_light_affect=.48
	env.ssao_ao_channel_affect=.08
	env.ssil_radius=2.6
	env.ssil_intensity=.48
	environment=env
	sun.light_energy=2.02
	sun.light_color=Color("fff2de")
	sun.light_angular_distance=1.5
	sun.shadow_enabled=true
	sun.shadow_bias=.028
	sun.shadow_normal_bias=.78
	sun.shadow_opacity=.96
	sun.directional_shadow_split_1=.06
	sun.directional_shadow_split_2=.19
	sun.directional_shadow_split_3=.44
	sun.directional_shadow_fade_start=.84
	sun.directional_shadow_blend_splits=true
	sun.rotation_degrees=Vector3(-52,29,0)
	add_child(sun)
	quality(level)

func quality(q:int):
	level=q
	var view=get_viewport()
	var is_web:=OS.has_feature("web")
	environment.ssao_enabled=(q>=1 and not is_web)
	environment.ssil_enabled=(q>=2 and not is_web)
	sun.directional_shadow_max_distance=[116.,180.,245.][q] if not is_web else [85.,135.,180.][q]
	sun.light_angular_distance=[0.,.72,1.48][q] if not is_web else [0.,0.35,0.72][q]
	sun.shadow_blur=[1.,1.15,1.36][q]
	if is_web:
		environment.tonemap_mode=Environment.TONE_MAPPER_AGX
		environment.tonemap_exposure=1.00
		environment.ambient_light_color=Color("d0dfee")
		environment.ambient_light_energy=0.88
		environment.fog_light_color=Color("dce4ec")
		environment.fog_density=0.00046
		sun.light_color=Color("f6f8fc")
		sun.light_energy=1.65
		view.msaa_3d=Viewport.MSAA_DISABLED
		view.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size([1024,2048,2048][q],true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	else:
		view.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][q]
		view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if q==0 else Viewport.SCREEN_SPACE_AA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size([2048,4096,8192][q],true)
		RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
