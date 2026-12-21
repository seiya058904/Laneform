extends Node3D
var fixed=StaticBody3D.new()
func block(tr,size):
 var shape=BoxShape3D.new()
 shape.size=size.abs()
 var c=CollisionShape3D.new()
 c.shape=shape
 c.transform=tr.orthonormalized()
 fixed.add_child(c)
func _ready():
 add_child(fixed)
 for site in JSON.parse_string(FileAccess.get_file_as_string("res://site.json")):
  var path=PackedVector2Array()
  for v in site[0]:path.append(Vector2(v[0],-v[1]))
  var poly=CSGPolygon3D.new()
  poly.polygon=path
  poly.depth=abs(site[1])
  poly.rotation.x=-PI/2
  poly.position.y=site[1]
  poly.use_collision=true
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(site[2])
  poly.material=m
  add_child(poly)

