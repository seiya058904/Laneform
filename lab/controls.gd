extends SceneTree
func _initialize():call_deferred("run")
func key(k,state=true):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=state
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func run():
	var s=load("res://world.tscn").instantiate()
	root.add_child(s)
	await process_frame
	key(KEY_F)
	key(KEY_W)
	var start=s.car.position
	for i in 95:await process_frame
	key(KEY_D)
	key(KEY_V)
	for i in 25:await process_frame
	key(KEY_D,false)
	key(KEY_W,false)
	print("manual ",not s.auto," mode ",s.mode," displacement ",s.car.position.distance_to(start)," speed ",s.speed," steer ",s.car.steering)
	key(KEY_SPACE)
	for i in 110:await process_frame
	print("brake ",s.speed)
	key(KEY_SPACE,false)
	key(KEY_X)
	print("gear ",s.car.transmission.gear)
	key(KEY_P)
	await process_frame
	print("practice ",s.practice)
	key(KEY_G)
	await process_frame
	print("auto ",s.auto)
	quit()
