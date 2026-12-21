extends Node3D
var paints={}
var wheel
var steering=[]
func paint(c):
 if not paints.has(c):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(c)
  m.metallic=.23
  m.roughness=.22 if c=="293947" else .42
  m.cull_mode=BaseMaterial3D.CULL_DISABLED
  paints[c]=m
 return paints[c]
func part(root,x,y,z,w,h,d,c,kind=0):
 var obj=MeshInstance3D.new()
 var m
 if kind==1:
  m=CylinderMesh.new()
  m.height=1
  m.radial_segments=24
  m.rings=1
  obj.rotation.x=PI/2
 elif kind==2:
  m=TorusMesh.new()
  m.inner_radius=.398
  m.outer_radius=.5
  obj.rotation.z=PI/2
 elif kind==3:
  m=SphereMesh.new()
  m.radial_segments=20
  m.rings=8
 else:m=BoxMesh.new()
 obj.mesh=m
 obj.material_override=paint(c)
 obj.scale=Vector3(w,h,d)
 obj.position=Vector3(x,y,z)
 root.add_child(obj)
 return obj
func shell(root,rings,c):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var last=[]
 for row in rings:
  var loop=[]
  for i in 32:
   var a=i*TAU/32.
   var x=signf(cos(a))*pow(abs(cos(a)),.36)
   var z=signf(sin(a))*pow(abs(sin(a)),.36)
   loop.append(Vector3(row[1]+x*row[2],row[0],z*row[3]))
  if last:
   for i in 32:
    for pt in [last[i-1],last[i],loop[i],loop[i],loop[i-1],last[i-1]]:st.add_vertex(pt)
  last=loop
 st.generate_normals()
 var obj=MeshInstance3D.new()
 obj.mesh=st.commit()
 obj.material_override=paint(c)
 root.add_child(obj)
func sedan(c):
 shell(self,[[.17,0,1.99,.78],[.26,0,2.21,.884],[.57,.01,2.25,.908],[.77,-.03,2.19,.88],[.9,-.24,1.91,.856],[.91,-.24,0,0]],c)
 shell(self,[[.865,-.22,1.64,.836],[1.34,-.3,.99,.683],[1.425,-.3,.81,.619]],"293947")
 shell(self,[[1.37,-.31,.96,.68],[1.434,-.32,.79,.63],[1.46,-.32,0,0]],c)
 for s in [-1,1]:
  part(self,-.21,1.121,.756*s,.09,.56,.04,"202529").rotation.x=-s*.31
  part(self,.55,1.03,s*.918,.26,.146,.27,c,3)
  part(self,.48,1.027,s*.93,.19,.111,.24,"445968",3)
  for j in [-1,1]:
   part(self,j*.53-.38,.757,s*.885,.18,.038,.045,"c6c6c2")
   part(self,1.412*j,.326,.831*s,.66,.216,.66,"1b1c1e",1)
   part(self,1.412*j,.326,.942*s,.433,.02,.433,"878984",1)
   for i in 5:part(self,1.412*j,.326,.956*s,.39,.04,.024,"c5c6ca").rotation.z=i*PI/5
  part(self,-2.16,.71,s*.614,.245,.18,.49,"a82020",3)
  part(self,-2.195,.7,s*.62,.19,.049,.43,"ff7054",3)
  part(self,2.12,.68,s*.613,.218,.16,.49,"e1e4e1",3)
  part(self,-2.158,.349,s*.62,.142,.052,.26,"bd3432")
  part(self,0,.25,s*.875,2.3,.11,.05,"383a3c")
 part(self,2.24,.55,0,.04,.38,1,"1d2124")
 for i in 4:part(self,2.27,.51+i*.047,0,.02,.013,.98,"727b81")
 for s in [-1,1]:
  part(self,s*2.265,.501,0,.02,.148,.456,"ecc552")
  for i in 6:part(self,s*2.28,.501,-.152+i*.061,.008,.085,.021,"4c4534")
 part(self,-2.23,.782,0,.045,.063,.092,"bbc0c2")
 part(self,-2.231,.31,0,.046,.076,1.36,"343838")
 part(self,-.72,1.46,0,.21,.087,.071,c,3)
func cabin():
 var ink="24262a"
 part(self,.883,.805,0,.69,.26,1.8,ink)
 part(self,.779,.94,-.332,.46,.238,.603,"303238",3)
 for s in [-1,1]:
  part(self,.697,1.268,s*.779,.117,.868,.091,"57575a").rotation.z=.68
  part(self,.12,.737,s*.852,1.61,.353,.104,ink)
  part(self,.667,1.038,s*.945,.129,.16,.29,ink,3)
  part(self,.618,1.04,s*.945,.074,.145,.254,"222327")
  part(self,.54,.906,.03+s*.095,.039,.13,.13,"9b9e9e",3)
  part(self,.53,.906,.03+s*.095,.046,.117,.117,"131619",3)
 part(self,.58,1.616,0,.75,.087,1.62,"999693")
 part(self,.87,1.524,0,.049,.111,.312,ink)
 part(self,.841,1.528,0,.012,.093,.29,"51616b")
 part(self,.573,.866,.347,.035,.297,.36,"17191b")
 part(self,.552,.872,.347,.013,.245,.311,"364855")
 wheel=Node3D.new()
 add_child(wheel)
 wheel.position=Vector3(.397,.947,-.34)
 wheel.rotation.z=-.31
 part(wheel,0,0,0,.387,.387,.387,"17181a",2)
 part(wheel,0,0,0,.081,.135,.18,"27292d",3)
 part(wheel,0,0,0,.032,.052,.36,"34363a")
 part(wheel,0,-.098,0,.046,.16,.054,"34363a")
 part(wheel,-.042,0,0,.011,.022,.036,"afafb1")

var reflections=[]
func mirror(root,pos,w,h,side):
 var vp=SubViewport.new()
 vp.size=Vector2i(320,112) if side==0 else Vector2i(192,128)
 vp.world_3d=get_world_3d()
 vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
 add_child(vp)
 var cam=Camera3D.new()
 vp.add_child(cam)
 cam.environment=root.camera.environment
 cam.cull_mask=1
 cam.far=240
 cam.fov=28 if side==0 else 39
 var glass=MeshInstance3D.new()
 glass.mesh=QuadMesh.new()
 glass.mesh.size=Vector2(w,h)
 glass.position=pos
 glass.rotation.y=-PI/2
 var m=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.albedo_texture=vp.get_texture()
 m.uv1_scale=Vector3(-1,1,1)
 m.uv1_offset=Vector3(1,0,0)
 glass.material_override=m
 add_child(glass)
 reflections.append([vp,cam,side])
func setup(root):
 mirror(root,Vector3(.827,1.524,0),.292,.094,0)
 for s in [-1,1]:
  mirror(root,Vector3(.579,1.045,.945*s),.21,.098,s)
  part(self,.677,.98,s*.853,.075,.04,.195,"212429")
  part(self,.98,.854,s*.732,.321,.173,.25,"24262a")
  part(self,-.38,1.135,s*.819,.136,.932,.105,"35373b")
  part(self,-.991,.78,0,.58,.68,1.55,"39393b")
  part(self,-.88,1.14,s*.44,.21,.258,.32,"444446",3)
  for j in range(5):part(self,.502,.868+j*.018,.03+s*.095,.015,.007,.096,"515457")
 part(self,.869,1.585,0,.05,.08,.041,"333337")
 part(self,.56,.767,0,.07,.16,.29,"27282a")
 for obj in find_children("*","MeshInstance3D",true,false):
  obj.layers=2
  obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func reflect_road():
 if not visible:return
 for r in reflections:
  var s=r[2]
  if Engine.get_process_frames()%3!=(s+1):continue
  var cam=r[1]
  cam.global_transform=global_transform*Transform3D(Basis.looking_at(Vector3(-1,-.067,.27*s)),Vector3(-.47,1.27,s*.98))
  r[0].render_target_update_mode=SubViewport.UPDATE_ONCE

func pedestrian():
 part(self,0,1.63,0,.219,.256,.219,"b78970",3)
 part(self,0,1.74,0,.232,.134,.244,"353031",3)
 part(self,0,1.189,0,.262,.67,.397,"b5c6cc",3)
 for s in [-1,1]:
  part(self,0,1.173,.202*s,.107,.602,.1,"b5c6cc",3)
  part(self,0,.521,.104*s,.169,.923,.151,"333d48",3)
  part(self,.049,.08,.104*s,.26,.134,.147,"333436",3)
func truck():
 part(self,0,.74,0,9.8,.48,2.33,"8a4148")
 part(self,3.5,1.83,0,2.46,2.25,2.38,"a24342")
 part(self,3.56,2.28,0,2.43,.89,2.41,"394954")
 part(self,-1.31,2.12,0,7.23,2.42,2.4,"b6b4af")
 for z in [-1.1,1.1]:
  for j in range(9):part(self,-4.775+j*.854,2.13,z*1.1,.074,2.39,.06,"8e8985")
  for x in [-3.89,-2.69,3.41]:part(self,x,.52,z,1.05,.34,1.05,"242428",1)
  part(self,-4.93,.67,z*.79,.133,.22,.42,"be3434")
  part(self,-4.94,2.1,z*.53,.06,2.3,.052,"504948")
 part(self,-4.965,.75,0,.088,.28,.53,"e3bd4a")

