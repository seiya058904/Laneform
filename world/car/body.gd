extends Node3D
const Loader=preload("res://geo/loader.gd")
const DECALS=["exam_plate","street_plate","exam_roof","exam_door","marque_cn","marque_rear","speed","tacho","console","exam_display"]
const METALS={
	"alloy":[.90,.175],"steel_brush":[.66,.30],"obsidian":[.22,.16],"shut":[.09,.48],"trim":[.26,.44],
	"liner":[.02,.76],"pillar":[.22,.24],"heater":[.46,.35],"rubber":[0.,.86],"tread":[0.,.94],
	"red_glass":[.32,.125],"reverse":[.26,.18],"lens":[.42,.11],"lamp_front":[.45,.18],
	"brake":[.22,.14],"blinker_l":[.28,.14],"blinker_r":[.28,.14],"sign_shell":[.12,.40],
	"screen":[.32,.22],"leather":[.06,.64],"headliner":[0.,.91],"weave":[0.,.86],"speaker":[.14,.60],"fabric":[.0,.85],"vinyl":[.08,.58],
}
var groups:Dictionary = {}
var surfaces:Dictionary = {}
var axles:Array = []
var calipers:Array=[]
var cameras={}
var inside:=false
var flash:=0
var pedal_stop:=false
var headlamps:=false
var backup:=false
var actual_speed:=0.
var actual_rpm:=790.
var cluster=null
var mirror_materials:Dictionary={}
var balls:Array=[]
static func paint(tint:Color)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.albedo_color=tint
	m.metallic=.17
	m.roughness=.185
	m.metallic_specular=.62
	m.clearcoat_enabled=true
	m.clearcoat=.96
	m.clearcoat_roughness=.055
	return m

static func basic(k:String,full:bool)->Material:
	if full and k in ["leather","fabric","weave","vinyl","headliner","rubber"]:
		var upholstery=ShaderMaterial.new()
		upholstery.shader=load("res://shaders/upholstery.gdshader")
		var seating=k in ["weave","headliner","fabric"]
		upholstery.set_shader_parameter("pattern",load("res://maps/seat_grain.png" if seating else "res://maps/hide_grain.png"))
		upholstery.set_shader_parameter("size",.198 if seating else .108 if k=="leather" else .182)
		upholstery.set_shader_parameter("amount",.12 if seating else .19 if k=="vinyl" else .24)
		upholstery.set_shader_parameter("rough",.837 if seating else .553 if k=="leather" else .695)
		upholstery.set_shader_parameter("sheen",.29 if k in ["leather","vinyl"] else .161)
		return upholstery
	if k in ["driver_display","arrow_l","arrow_r"]:
		var d=ShaderMaterial.new()
		d.shader=load("res://shaders/cluster.gdshader")
		d.set_shader_parameter("selector",0 if k=="driver_display" else -1 if k=="arrow_l" else 1)
		return d
	if k=="coach":
		return paint(Color("c1c5c7") if OS.has_feature("web") else Color("e6e8e7"))
	if (k=="glass" or k=="windscreen" or k=="lens") and full:
		var sh=ShaderMaterial.new()
		sh.shader=load("res://shaders/glass.gdshader")
		sh.set_shader_parameter("transparency",.22 if k=="glass" else (.12 if k=="lens" else .145))
		if k=="lens":sh.set_shader_parameter("tint",Color("9eb0c2"))
		return sh
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.metallic_specular=.42
	m.roughness=.7
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if METALS.has(k):
		m.metallic=METALS[k][0]
		m.roughness=METALS[k][1]
	if k=="windscreen" or k=="glass":
		m.albedo_color=Color("263441")
		m.metallic=.36
		m.roughness=.242
	if k in DECALS:
		m.albedo_texture=load("res://maps/face_"+k+".png")
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness=.43
		if k in ["exam_door","marque_cn","marque_rear"]:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold=.45
		if k in ["speed","tacho","console","exam_display"]:
			m.emission_enabled=true
			m.emission_texture=m.albedo_texture
			m.emission_energy_multiplier=.39
	if k.begins_with("mirror"):
		m.vertex_color_use_as_albedo=false
		m.albedo_color=Color("6a7f87")
		m.roughness=.04
		m.metallic=.63
	if k in ["blinker_l","blinker_r","brake","reverse","lamp_front","needle","night"]:
		m.emission_enabled=true
		m.emission_energy_multiplier=0.
		m.emission=Color("ff880d") if k.begins_with("blinker") else Color("ff1809") if k in ["brake","needle"] else Color("fff8dc")
		if k=="needle":m.emission_energy_multiplier=.57
		if k=="night":m.emission_energy_multiplier=.18
	return m

func material(k:String)->Material:
	if not surfaces.has(k):
		surfaces[k]=basic(k,true)
	return surfaces[k]

static func sections(path:String)->Array:
	var f=FileAccess.open("res://car/"+path+".bin",FileAccess.READ)
	if f==null or f.get_buffer(4).get_string_from_ascii()!="JXC2":
		push_error("Vehicle data invalid")
		return []
	var pieces=[]
	for i in f.get_32():
		var g=f.get_pascal_string()
		var k=f.get_pascal_string()
		pieces.append([g,k,Loader.fetch(f)])
	f.close()
	return pieces

func construct():
	var car_asset := "vehicle_web" if (OS.has_feature("web") and FileAccess.file_exists("res://car/vehicle_web.bin")) else "vehicle"
	for section in sections(car_asset):
		var g:String=section[0]
		var k:String=section[1]
		if not groups.has(g):
			var node=Node3D.new()
			node.name=g
			groups[g]=node
			add_child(node)
		var renderer=MeshInstance3D.new()
		renderer.mesh=section[2]
		renderer.name=k
		renderer.material_override=material(k)
		renderer.layers=2
		if k=="heater":
			renderer.layers=4
			renderer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k in ["glass","windscreen","lens"] or k in DECALS or k.begins_with("mirror") or g in ["inside","steer","shifter","tach_needle","speed_needle"]:
			renderer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		groups[g].add_child(renderer)
	for index in 4:
		var wheel:Node3D=groups["wheel_left" if index%2==0 else "wheel_right"]
		if index>=2:
			wheel=wheel.duplicate()
			add_child(wheel)
		var brake:Node3D=groups["caliper_l" if index%2==0 else "caliper_r"]
		if index>=2:
			brake=brake.duplicate()
			add_child(brake)
		axles.append(wheel)
		calipers.append(brake)
		wheel.position=Vector3(1.302 if index<2 else -1.302,.3015,(-1 if index%2==0 else 1)*(.73 if index<2 else .75))

		brake.position=wheel.position
	if OS.has_feature("web"):
		# WebGL 2.0 Compatibility does not render 3D Decals; use crisp analytic contact quad!
		var pm := PlaneMesh.new()
		pm.size = Vector2(5.55, 2.84)
		var qm := ShaderMaterial.new()
		qm.shader = load("res://shaders/shadow.gdshader")
		qm.set_shader_parameter("shade", load("res://maps/contact.png"))
		var sq := MeshInstance3D.new()
		sq.mesh = pm
		sq.material_override = qm
		sq.position = Vector3(-0.04, 0.015, 0.0)
		sq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sq)
	else:
		var shadow=Decal.new()
		shadow.size=Vector3(5.82,.591,3.10)
		shadow.texture_albedo=load("res://maps/contact.png")
		shadow.cull_mask=1
		shadow.normal_fade=.751
		shadow.albedo_mix=.996
		shadow.position.y=.018
		shadow.upper_fade=.26
		shadow.lower_fade=.16
		add_child(shadow)
	if groups.has("steer"):
		groups.steer.position=Vector3(.396,.911,-.361)
		groups.shifter.position=Vector3(.195,.712,0.)
		groups.tach_needle.position=Vector3(.626,.93,-.457)
		groups.speed_needle.position=Vector3(.626,.93,-.265)
		instruments(0.,790.,0.,1)

func instruments(kph:float,rpm:float,angle:float,gear:int):
	if not groups.has("steer"):return
	groups.steer.basis=Basis(Vector3.BACK,-.385)*Basis(Vector3.RIGHT,angle)
	groups.tach_needle.rotation.x=deg_to_rad(135.+270.*clampf(rpm/8000.,0.,1.))
	groups.speed_needle.rotation.x=deg_to_rad(135.+270.*clampf(kph/240.,0.,1.))
	material("driver_display").set_shader_parameter("speed",roundi(kph))
	material("driver_display").set_shader_parameter("gear",gear)
	groups.shifter.position.x=.195 if gear>0 else .262

func visibility(seated:bool):
	inside=seated
	for k in ["glass","windscreen"]:
		material(k).set_shader_parameter("from_seat",inside)

func indications(signal_id:int,brake:bool,reverse:bool,low:bool):
	flash=signal_id
	var l_on:bool=(flash<0 or flash==2)
	var r_on:bool=(flash>0)
	material("arrow_l").set_shader_parameter("enabled",l_on)
	material("arrow_r").set_shader_parameter("enabled",r_on)
	pedal_stop=brake
	headlamps=low
	backup=reverse
	material("brake").emission_energy_multiplier=1.85 if pedal_stop else .19 if low else .02
	material("reverse").emission_energy_multiplier=1.24 if reverse else 0.
	material("lamp_front").emission_energy_multiplier=1.2 if low else 0.
	material("blinker_l").emission_energy_multiplier=2.07 if l_on else .0
	material("blinker_r").emission_energy_multiplier=2.07 if r_on else .0

func motion(car):
	for i in 4:
		var w=car.wheels[i]
		var part=axles[i]
		part.position=w.anchor+Vector3.UP*w.center_y
		calipers[i].position=part.position
		calipers[i].basis=Basis(Vector3.UP,-w.steering)
		part.basis=calipers[i].basis*Basis(Vector3.BACK,w.spin)
	actual_speed=absf(car.signed_speed)*3.6
	actual_rpm=car.transmission.rpm
	instruments(actual_speed,actual_rpm,car.steering*car.RATIO,car.transmission.ratio_index)

