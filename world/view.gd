extends RefCounted
var angle=0.
var pitch=.27
var zoom=6.8
var horizontal=0.
var vertical=0.
var idle=0.
var distance=6.8
var last_mode=-1
var blend=1.
var from:Transform3D
var snap=true
func motion(e,mode):
 if e is InputEventMouseMotion and (e.button_mask&MOUSE_BUTTON_MASK_RIGHT):
  horizontal=wrapf(horizontal+e.relative.x*.005,-PI,PI)
  vertical=clampf(vertical+e.relative.y*.004,-.2,1.22)
  idle=1.25
 if e is InputEventMouseButton and e.pressed and mode==1:
  zoom=clampf(zoom+.65*(int(e.button_index==5)-int(e.button_index==4)),4.4,10.)
func update(root,dt):
 var cam=root.camera
 var mode=root.mode
 var car=root.car
 var yaw=root.yaw
 var p=car.position+Vector3.UP*1.15
 var k=1-exp(-dt*6)
 if idle>0:idle-=dt
 elif mode!=2:
  horizontal=lerp_angle(horizontal,0,k)
  vertical=lerpf(vertical,0,k)
 if snap:
  angle=yaw
  horizontal=0.
  vertical=0.
  blend=1
 elif mode!=last_mode and mode!=2 and last_mode!=2:
  from=cam.global_transform
  blend=0
 else:angle=lerp_angle(angle,yaw,1-exp(-dt*5.5))
 last_mode=mode
 var a=(yaw if mode==0 else angle)+horizontal+root.look
 var f=Vector3(cos(a),0,sin(a))
 var focus=p
 var dest=p
 var blocked=false
 if mode==0:
  dest=car.to_global(Vector3(-.114,1.294,-.34))
  focus=dest+f+Vector3.UP*(car.rotation.z-.056-vertical)
 elif mode==1:
  var el=clampf(pitch+vertical,.025,1.32)
  var back=Vector3.UP*sin(el)-f*cos(el)
  var length=zoom+minf(1.35,root.speed*.071)
  var state=car.get_world_3d().direct_space_state
  for offset in [Vector3.ZERO,Vector3(f.z,0,-f.x)*.26,Vector3(-f.z,0,f.x)*.26,Vector3.UP*.2]:
   var ray=PhysicsRayQueryParameters3D.create(p+offset,p+offset+back*length)
   var hit=state.intersect_ray(ray)
   if hit:length=minf(length,maxf(.35,(p+offset).distance_to(hit.position)-.35))
  distance=minf(length,lerpf(distance,length,k)) if not snap else length
  dest=p+back*distance
  focus=p+f*minf(3.6,distance*.47)+Vector3.UP*.18
  blocked=distance<2.6
 else:
  var el=clampf(root.tilt+vertical,.11,1.56)
  dest=p+(Vector3.UP*sin(el)-f*cos(el))*root.dist
  blend=1
 var tr=Transform3D(Basis.looking_at(focus-dest),dest)
 blend=minf(1,blend+dt*2.65)
 cam.global_transform=tr if blend>=1 or blocked else from.interpolate_with(tr,smoothstep(0.,1.,blend))
 var gap=cam.position.distance_to(p)
 root.exterior.visible=mode!=0 and not blocked and gap>2.25
 root.inside.visible=mode==0 and gap<.6 and not root.shots
 root.inside.wheel.rotation.x=root.steer*10
 cam.fov=lerpf(cam.fov,59 if mode==0 else 62+minf(5,root.speed*.24),1-exp(-dt*8)) if not snap else (59 if mode==0 else 62)
 snap=false

