p='world/drive.gd'
s=open(p,encoding='utf8').read()
s=s[:s.index('func vehicle')]+'''var sites=preload("res://sites.gd").new()
var view=preload("res://view.gd").new()
var exterior
var inside=preload("res://motor.gd").new()
var parked=[]
var sedans={}
func vehicle(parent,color):
 var obj=MeshInstance3D.new()
 if not sedans.has(color):
  var model=preload("res://motor.gd").new()
  model.sedan(color)
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for child in model.get_children():
   var arr=child.mesh.get_mesh_arrays()
   var ids=arr[Mesh.ARRAY_INDEX]
   var verts=arr[Mesh.ARRAY_VERTEX]
   var normals=arr[Mesh.ARRAY_NORMAL]
   var c=child.material_override.albedo_color.srgb_to_linear()
   for i in (ids if ids!=null and ids.size()>0 else range(verts.size())):
    st.set_color(c)
    st.set_normal((child.transform.basis.orthonormalized()*normals[i]).normalized())
    st.add_vertex(child.transform*verts[i])
  sedans[color]=st.commit()
  model.free()
 obj.mesh=sedans[color]
 obj.material_override=mat("b")
 parent.add_child(obj)
 return obj
'''+s[s.index('func world'):]
s=s.replace('   continue\n  var key','''   sites.block(v.transform.translated(Vector3.UP*.68),Vector3(4.48,1.36,1.8))
   parked.append(pos)
   continue
  var key''').replace('  chunks[key].append','''  if (k=="b" and (r[6]>1.65 or (r[5]>4 and r[7]>4 and r[3]>-.9 and r[6]>.35))) or (k=="p" and r[6]>4 and r[5]>.12) or k=="hedge" and r[6]>.36:
   sites.block(Transform3D(b,pos),Vector3(r[5],r[6],r[7]))
  chunks[key].append''').replace(' world()\n add_child(car)',' add_child(sites)\n world()\n add_child(car)').replace(' vehicle(car,"ecece5")',' exterior=vehicle(car,"ecece5")\n car.add_child(inside)\n inside.cabin()')
s=s.replace(' env.ambient_light_energy=.79',''' env.ambient_light_energy=.55
 env.ssao_enabled=true
 env.ssao_radius=1.7
 env.ssao_intensity=2.7
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=1.15''').replace('sky.sky_curve=.19','sky.sky_curve=.47').replace('sun.light_energy=1.35','sun.light_energy=1.16').replace('Vector3(-59,-34,0)','Vector3(-51,-21,0)').replace('func jump(t):','func jump(t):\n view.snap=true\n elapsed=t')
s=s[:s.index(' car.visible=')]+''' look=move_toward(look,1.21*(int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q))),dt*5)
 view.update(self,dt)
'''+s[s.index(' info.position='):]
s=s[:s.index('func drive(dt)')]
open(p,'w',encoding='utf8').write(s)

