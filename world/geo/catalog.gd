extends RefCounted
## All geometry colors stored in linear space. Textures are imported as albedo, normal, ORM.
const PAVING = {
	"main":["tar",0,3.75], "service":["tar",1,3.2], "yard":["tar",2,3.36],
	"paint":["tar",3,2.7], "lawn":["grass",4,3.68],"field":["grass",5,5.1],
	"walk":["path",6,2.3],"tactile":["curb",7,.46]
}
const SOLIDS = {
	"precast":["cast",0,3.77], "kerb":["curb",1,1.55], "render":["curb",2,2.47],
	"bark":["bark",3,1.7], "masonry":["cast",4,4.0]
}
const COATING = {
	"steel":[.40,.60], "painted":[.31,.24], "rubber":[.88,0.],
	"zinc":[.28,.69], "alu":[.225,.81], "window":[.23,.39], "panel":[.47,.31],
	"asbestos":[.86,0.], "enamel":[.28,.25], "trim":[.34,.14]
}
var cache:Dictionary = {}
var shapes:Dictionary = {}
var lights:Array = []
var special:Callable

func library(k:String)->Material:
	if cache.has(k):
		return cache[k]
	var mat:Material
	if special.is_valid():
		mat=special.call(k)
	if k in ["canopy","bush","tuft"]:
		mat=ShaderMaterial.new()
		mat.shader=load("res://shaders/foliage.gdshader")
		mat.set_shader_parameter("atlas",load("res://maps/leaf.png"))
		mat.set_shader_parameter("scale_wind",.038 if k=="canopy" else .008 if k=="bush" else .019)
		if k=="tuft":
			mat.set_shader_parameter("is_tuft",true)
	if k=="water":
		mat=ShaderMaterial.new()
		mat.shader=load("res://shaders/water.gdshader")
	if k=="fabric_flag":
		mat=coating("plain")
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if k=="distantwall":
		mat=ShaderMaterial.new()
		mat.shader=load("res://shaders/block.gdshader")
	if k=="fenestra":
		mat=ShaderMaterial.new()
		mat.shader=load("res://shaders/fenestra.gdshader")
	if k=="fleet_finish" or k=="underbody":
		mat=ShaderMaterial.new()
		mat.shader=load("res://shaders/fleet.gdshader" if k=="fleet_finish" else "res://shaders/shadow.gdshader")
		if k=="underbody":
			mat.set_shader_parameter("shade",load("res://maps/contact.png"))
		elif OS.has_feature("web"):
			mat.set_shader_parameter("web_albedo_gain", 0.78)
	if k in ["exam_door","exam_roof","exam_plate","street_plate"]:
		mat=load("res://car/body.gd").basic(k,false)
	if mat == null:
		if PAVING.has(k):
			mat=surface(PAVING[k],true)
		elif SOLIDS.has(k):
			mat=surface(SOLIDS[k],false)
		else:
			mat=coating(k)
	cache[k]=mat
	return mat

func surface(spec:Array,ground:bool)->ShaderMaterial:
	var m=ShaderMaterial.new()
	m.shader=load("res://shaders/paving.gdshader" if ground else "res://shaders/architecture.gdshader")
	m.set_shader_parameter("sky_road",load("res://maps/sky_road.png"))
	m.set_shader_parameter("sky_school",load("res://maps/sky_school.png"))
	m.set_shader_parameter("kind",spec[1])
	m.set_shader_parameter("metres",spec[2])
	var src="res://maps/"+str(spec[0])
	m.set_shader_parameter("base_map",load(src+"_color.jpg"))
	m.set_shader_parameter("detail_map",load(src+"_normal.jpg"))
	m.set_shader_parameter("properties",load(src+"_pbr.jpg"))
	if ground:
		m.set_shader_parameter("aggregate",load("res://maps/road_color.jpg"))
		if OS.has_feature("web") and spec[1] in [4,5]:
			m.set_shader_parameter("field_gain", 0.78 if spec[1]==5 else 0.86)
			m.set_shader_parameter("field_desat", 0.14 if spec[1]==5 else 0.06)
	return m

func coating(k:String)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=.78
	m.metallic_specular=.34
	if COATING.has(k):
		m.roughness=COATING[k][0]
		m.metallic=COATING[k][1]
	if OS.has_feature("web") and k in ["enamel","painted","panel","plain"]:
		# Prevent LDR highlight clipping & fluorescent yellow oversaturation on WebGL 2.0
		m.albedo_color=Color(0.84, 0.84, 0.84) if k!="enamel" else Color(0.76, 0.76, 0.74)
	if k.begins_with("sign"):
		m.albedo_texture=load("res://maps/"+k+".png")
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness=.53
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=.39
	elif k=="marker":
		m.roughness=.32
		m.emission_enabled=true
		m.emission=Color("ffdfa0")
		m.emission_energy_multiplier=1.65
	elif k.begins_with("lamp"):
		m.emission_enabled=true
		m.emission=Color.WHITE
		m.emission_energy_multiplier=1.1
		lights.append([k,m])
		lamp_state(k,m,0 if k[4].to_int()%2 else 2)
	return m

func unit(k:String)->Mesh:
	if shapes.has(k):
		return shapes[k]
	var m
	if k=="box":
		m=BoxMesh.new()
	elif k=="ball":
		m=SphereMesh.new()
		m.radial_segments=10
		m.rings=6
	else:
		m=CylinderMesh.new()
		m.radial_segments=12 if k=="pole" else 24
		m.rings=1
		m.height=1.
	shapes[k]=m
	return m
func lamp_state(k:String,material:StandardMaterial3D,on:int):
	var j=int(k[-1])
	var light=Color(["ff2312","ffa208","00c965"][j])
	material.albedo_color=light if on==j else Color(["2a100e","2e210e","0a2118"][j])
	material.emission=light
	material.emission_energy_multiplier=2.85 if on==j else .012
func update_signals(phases:Array):
	for item in lights:
		lamp_state(item[0],item[1],phases[int(item[0][4])])
