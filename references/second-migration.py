p='world/drive.gd'
s=open(p,encoding='utf8').read()
s=s.replace("var dims=[]",'''var people=[]
var lorry=preload("res://motor.gd").new()
var slot=2012.
var car_lights=[]
func populate():
 add_child(lorry)
 lorry.truck()
 for i in 5:
  var person=preload("res://motor.gd").new()
  add_child(person)
  person.pedestrian()
  people.append(person)
 for s in [-1,1]:
  var node=MeshInstance3D.new()
  node.mesh=BoxMesh.new()
  node.scale=Vector3(.035,.091,.186)
  var lamp=StandardMaterial3D.new()
  lamp.emission_enabled=true
  lamp.emission=Color("ff9d24")
  lamp.emission_energy_multiplier=3
  node.material_override=lamp
  node.position=Vector3(-2.247,.691,s*.672)
  exterior.add_child(node)
  car_lights.append(node)
func ambience():
 for i in range(2):car_lights[i].visible=(sig==2*i-1 and fmod(age,.78)<.39)
 for i in people.size():
  var v=people[i]
  v.position=Vector3(113+i*12+sin(elapsed*.08+i)*4,0,242 if i%2 else 258)
  v.rotation.y=PI if cos(elapsed*.08+i)<0 else 0.
 var x=clampf(700+(elapsed-235)*11.8,200,2169)
 lorry.position=Vector3(x,elevation(x),mid(x)+10)
 lorry.rotation.y=.085
 lorry.visible=elapsed>184 and elapsed<362 and lorry.position.distance_to(car.position)>9
''')
s=s.replace(' inside.setup(self)',' inside.setup(self)\n populate()')
s=s.replace(' var phase=fmod',' ambience()\n var phase=fmod')
s=s.replace(' if t<=q[0]:return',' if t<=q[0]:return')
s=s.replace(' var x=lerpf(p[1],q[1],k)\n var z=lerpf(p[2],q[2],k)',''' var a0=Vector2(p[1],p[2])
 var a1=Vector2(q[1],q[2])
 var handle=minf(3.,a0.distance_to(a1)*.36)
 var pt=a0.bezier_interpolate(a0+Vector2.from_angle(deg_to_rad(p[3]))*handle,a1-Vector2.from_angle(deg_to_rad(q[3]))*handle,a1,k) if clock<182 or (clock>359 and clock<367) else a0.lerp(a1,k)
 var x=pt.x
 var z=pt.y''')
s=s.replace('lerpf(p[3],q[3],k)','lerpf(p[3],q[3],smoothstep(0.,1.,k))')
s=s.replace('func jump(t):','func jump(t):\n brake=-10\n left=-10\n right=-10\n until=0\n straight=false\n golden=0\n gear=1')
s=s.replace(' if x>2012:return',' if x>slot:return').replace('int(x-1912)','int(x-slot+100)').replace('x<2012 and x>1800','x<slot and x>1800').replace('if x<1912 or','if x<slot-100 or')
s=s.replace(' if x>146 and x<2184',''' if previous>slot and x<=slot and z<0:
  if sig==1:warn("请等靠边口令后再打右灯")
 if x>146 and x<2184''')
s=s.replace(' if previous<point and',' if previous<point and')
s=s.replace(' if practice:check_rules(dt)',''' if practice:
  if car.position.x<105 and car.position.z>91 and dest.z<=91 and elapsed-minf(brake,minf(left,right))>6:warn("校内横道前请减速并左右观察")
  check_rules(dt)''').replace(' if hit:speed=0',' var previous_z=car.position.z\n if hit:speed=0').replace('and car.position.z>91 and dest','and previous_z>91 and dest')
s=s.replace('   jump(94)\n','   jump(94)\n')
s=s.replace('  KEY_P:\n   jump(94)','  KEY_P:\n   checkpoint=94\n   jump(94)')
s=s.replace(' if auto:\n  if not shots',' if auto:\n  if not shots')
s=s.replace(' info.position=Vector2(26,get_viewport().size.y-54)',' info.position=Vector2(26,get_viewport().get_visible_rect().size.y-54)')
s=s.replace('var orbit=0.0','').replace('var last_cross=-1','')
s=s.replace('var wall=0','var wall=0').replace('var stamp=Time.get_ticks_usec()','var stamp=Time.get_ticks_usec()')
s=s.replace('   drive(1./60)','   elapsed=94.+i/60.\n   drive(1./60)').replace('elapsed=clock if auto else elapsed+dt','elapsed=clock if auto else elapsed+(0 if testing else dt)')
s=s.replace('  var wall=0','  var wall=0').replace('  for i in 30000:', '  for i in 30000:')
open(p,'w',encoding='utf8').write(s)

