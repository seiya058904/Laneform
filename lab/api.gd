extends SceneTree
func _initialize():
 for c in ["RigidBody3D","PhysicsDirectSpaceState3D","Environment","CameraAttributesPractical","RenderingServer","Viewport","GeometryInstance3D","MultiMesh","StandardMaterial3D","ArrayMesh","BaseMaterial3D","PhysicsServer3D","PhysicsDirectBodyState3D","World3D","PhysicsBody3D","AudioStreamGeneratorPlayback"]:
  print(c," methods ",ClassDB.class_get_method_list(c,true).map(func(m):return m.name))
  print(c," props ",ClassDB.class_get_property_list(c,true).map(func(m):return m.name))
  print(c," consts ",ClassDB.class_get_integer_constant_list(c,true))
 print("physics ",ProjectSettings.get_setting("physics/3d/physics_engine"))
 for a in [PackedVector2Array(),PackedVector3Array(),PackedColorArray(),PackedInt32Array()]:print(typeof(a))
 print(var_to_bytes(PackedVector3Array([Vector3(1,2,3)])))
 quit()


