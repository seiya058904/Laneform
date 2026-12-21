extends Node
## Reflected eye over the driver's left shoulder, right shoulder and central glass.
## Render from the virtual eye toward the mirror, with an expanded angle on convex mirrors.
## V3: exclude player car (layer 2) from its own mirrors, strip unused SubViewport passes,
## and strictly stagger at most 1 mirror SubViewport per frame to eliminate multi-pass spikes.
const SITES=[
	[Vector3(.745,1.012,-.901),Vector3(-.98,-.069,-.223),.191,.091,24.,Vector2i(448,216),"mirror_l"],
	[Vector3(.751,1.012,.884),Vector3(-.98,-.069,.214),.191,.091,23.,Vector2i(448,216),"mirror_r"],
	[Vector3(.354,1.255,-.022),Vector3(-1.,-.006,0.),.229,.062,9.7,Vector2i(640,176),"mirror_c"],
	[Vector3(.763,1.11,-.888),Vector3(-.88,-.197,-.494),.105,.058,34.,Vector2i(224,124),"mirror_aux"]
]
const EYE=Vector3(-.169,1.215,-.352)
# Round-robin schedules: never render 2+ mirror SubViewports in one frame at quality 0/1.
const SCHED_Q0=[0,-1,2,-1,1,-1,3,-1]
const SCHED_Q1=[0,2,1,2,0,2,1,3]
var views:Array=[]
var mirrors:Array=[]
var base=null
var targets:Array=[]
var frame:=0
var enabled:=false
var quality:=1
var force_refresh:=0
var force_all:=false
var pending_init:Array=[]

func attach(vehicle,environment:Environment):
	base=vehicle
	var env=environment.duplicate()
	env.ssao_enabled=false
	env.ssil_enabled=false
	env.ssr_enabled=false
	env.glow_enabled=false
	var is_web:=OS.has_feature("web")
	for site in SITES:
		var view=SubViewport.new()
		var sz:Vector2i=site[5]
		view.size=Vector2i(maxi(128,sz.x/2),maxi(72,sz.y/2)) if is_web else sz
		view.disable_3d=false
		view.use_hdr_2d=false
		view.positional_shadow_atlas_size=0
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		view.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
		view.handle_input_locally=false
		view.mesh_lod_threshold=5.5 if is_web else 4.2
		add_child(view)
		var cam=Camera3D.new()
		cam.environment=env
		cam.fov=site[4]
		cam.far=190. if is_web else 300.
		cam.cull_mask=1
		view.add_child(cam)
		var shader=ShaderMaterial.new()
		shader.shader=load("res://shaders/mirror.gdshader")
		shader.set_shader_parameter("curvature",.009 if views.size()==2 else .042)
		shader.set_shader_parameter("reflected",view.get_texture())
		var piece=vehicle.groups["inside" if views.size()==2 else "shell"].get_node(site[6])
		piece.layers=4
		piece.material_override=shader
		mirrors.append(cam)
		views.append(view)
		targets.append(site[1].normalized())
	pending_init=[0,1,2,3]

func _update_one(i:int,eye:Vector3):
	var view=views[i]
	var cam=mirrors[i]
	var p:Vector3=SITES[i][0]
	var central=(p-EYE).normalized()
	var n=(central-targets[i]).normalized()
	var virtual_eye=eye-n*2.*(eye-p).dot(n)
	var axis=(p-virtual_eye).normalized()
	cam.near=(p-virtual_eye).length()+(.997 if i==2 else .298)
	var at=base.global_transform*virtual_eye
	cam.global_position=at
	cam.look_at(at+base.global_basis*axis,base.global_basis.y)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE

func refresh(seated:bool,eye:Vector3=EYE):
	if not base:return
	if seated!=enabled:
		enabled=seated
		if enabled:
			pending_init=[2,0,1,3]
			force_refresh=4
	frame+=1
	if not enabled:
		for view in views:
			view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	if force_all:
		force_all=false
		pending_init.clear()
		force_refresh=0
		for i in views.size():
			_update_one(i,eye)
		return
	if pending_init.size()>0:
		var pick:int=pending_init.pop_front()
		for i in views.size():
			if i==pick:_update_one(i,eye)
			else:views[i].render_target_update_mode=SubViewport.UPDATE_DISABLED
		force_refresh=maxi(0,force_refresh-1)
		return
	if quality==2:
		# High quality: refresh center + alternating side mirror (at most 2/frame)
		var slot=frame%3
		for i in views.size():
			if i==2 or i==slot or (slot==2 and i==3):_update_one(i,eye)
			else:views[i].render_target_update_mode=SubViewport.UPDATE_DISABLED
	else:
		var sched=SCHED_Q1 if quality==1 else SCHED_Q0
		var pick:int=sched[frame%sched.size()]
		for i in views.size():
			if i==pick:_update_one(i,eye)
			else:views[i].render_target_update_mode=SubViewport.UPDATE_DISABLED
	force_refresh=maxi(0,force_refresh-1)
