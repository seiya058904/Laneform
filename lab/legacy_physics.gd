extends SceneTree
var sim
func _initialize():call_deferred("run")
func reset(x,z,v=0.,angle=0.):
 sim.car.position=Vector3(x,sim.elevation(x),z)
 sim.yaw=angle
 sim.speed=v
 sim.gear=1
 sim.test_power=false
 sim.test_stop=false
 sim.test_steer=0.
func run():
 sim=load("res://world.tscn").instantiate()
 root.add_child(sim)
 sim.set_process(false)
 sim.testing=true
 sim.auto=false
 await physics_frame
 await physics_frame
 print("READY ",Time.get_ticks_msec())
 for hz in [30,60,120,240]:
  var dt=1./hz
  reset(95,205,0,-PI/2)
  sim.test_power=true
  var t=0.
  while sim.speed<50/3.6 and t<8:
   sim.drive(dt)
   t+=dt
  sim.test_power=false
  sim.test_stop=true
  var z=sim.car.position.z
  for i in hz*3:sim.drive(dt)
  print("Hz ",hz," 0-50 time ",t," brake50 m ",z-sim.car.position.z)
  reset(600,sim.mid(600)+6.5,8,-.1)
  for i in hz*2:sim.drive(dt)
  print("coast down 2s ",sim.speed)
  reset(900,sim.mid(900)+6.5,8,-.1)
  for i in hz*2:sim.drive(dt)
  print("coast up 2s ",sim.speed)
  reset(94.8,200,6,0.)
  for i in hz:
   sim.drive(dt)
   if sim.speed==0:break
  print("fence at 98.6, nose ",sim.car.position.x+2.25)
  reset(413,sim.mid(413)+9.5,6,PI/2)
  for i in hz:
   sim.drive(dt)
  print("curb x413, front lateral ",sim.car.position.z-sim.mid(413)+2.25," body height ",sim.car.position.y)
  reset(240,250,3)
  sim.test_steer=.59
  sim.drive(dt)
  print("low speed center turn radius ",dt*sim.speed/sim.yaw)
 quit()
