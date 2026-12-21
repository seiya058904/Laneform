extends Node3D
## Local, typed JX03 (pre-bucketed) & JX02 (legacy) geometry loader.
## Collision layers: 1 hard, 2 surfaces, 4 curbs, 8 player, 16 vehicles.
const Catalog = preload("res://geo/catalog.gd")
var palette := Catalog.new()
var extra: Dictionary
var collisions := 0
var tiles := 0
var instances := 0
var skip_visual := false
var skip_collision := false
var shape_library: Dictionary = {}
var fleet: Dictionary = {}
var _vis_layers: Dictionary = {}
var _staged_reveal := false

func _ensure_layers():
	if not _vis_layers.is_empty():
		return
	for lname in ["ground", "arch", "foliage", "props"]:
		var n := Node3D.new()
		n.name = "layer_" + lname
		n.visible = not _staged_reveal
		add_child(n)
		_vis_layers[lname] = n

func reveal_layers_async(tree: SceneTree, progress_cb: Callable):
	visible = true
	# 2-stage progressive reveal: halves cold ANGLE/D3D11 shader compile freeze while
	# keeping SwiftShader & cached reload overhead minimal (only 2 frames!).
	for lname in ["ground", "arch"]:
		if _vis_layers.has(lname):
			_vis_layers[lname].visible = true
	if progress_cb.is_valid():
		progress_cb.call(0.96, "正在编译道路与建筑管线…")
	await tree.process_frame
	for lname in ["foliage", "props"]:
		if _vis_layers.has(lname):
			_vis_layers[lname].visible = true
	if progress_cb.is_valid():
		progress_cb.call(1.0, "正在进入主菜单…")
	await tree.process_frame

static func fetch(f: FileAccess, lods: Dictionary = {}) -> ArrayMesh:
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	for n in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
		arrays[n] = bytes_to_var(f.get_buffer(f.get_32()))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	return m

func models(path: String):
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "JXL1":
		push_error("Invalid library " + path)
		return
	for i in f.get_32():
		var part = f.get_pascal_string()
		var lods = {}
		for j in f.get_32():
			var pixel_error = f.get_float()
			lods[pixel_error] = f.get_buffer(f.get_32()).to_int32_array()
		palette.shapes[part] = fetch(f, lods)
	f.close()

static func multi(m: Mesh, buf: PackedFloat32Array) -> MultiMeshInstance3D:
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = int(buf.size() / 16.0)
	mm.buffer = buf
	var node = MultiMeshInstance3D.new()
	node.multimesh = mm
	return node

func mount(node: GeometryInstance3D, k: String, dist: int):
	_ensure_layers()
	node.material_override = palette.library(k)
	node.visibility_range_end = dist
	node.visibility_range_end_margin = minf(dist * 0.15, 45.0)
	if k in ["main", "yard", "paint", "service", "field", "lawn", "walk", "tactile", "underbody", "exam_door", "exam_roof", "exam_plate", "street_plate", "tuft", "root_shade", "kerb", "marker", "distantwall"]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif k == "steel" and dist <= 135:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif k == "plain" and dist <= 150:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif k == "render" and dist >= 1800:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif k in ["canopy", "bark"] and dist >= 700:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lname := "props"
	if k in ["main", "service", "yard", "paint", "lawn", "field", "walk", "tactile"]:
		lname = "ground"
	elif k in ["precast", "kerb", "render", "bark", "masonry", "distantwall", "fenestra"]:
		lname = "arch"
	elif k in ["canopy", "bush", "tuft"]:
		lname = "foliage"
	_vis_layers[lname].add_child(node)
	tiles += 1

func solid(kind: String) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.set_meta("surface", kind)
	body.collision_layer = 2 if kind in ["pave", "soil", "walk", "gravel"] else 4 if kind == "curb" else 16 if kind == "parked" else 1
	body.collision_mask = 0
	var mat = PhysicsMaterial.new()
	mat.friction = 0.53 if body.collision_layer == 1 else 0.71
	mat.bounce = 0.015
	body.physics_material_override = mat
	add_child(body)
	return body

func build(base: String = "res://geo/map"):
	_build_internal(base, null, Callable())

func build_async(tree: SceneTree, progress_cb: Callable, base: String = "res://geo/map"):
	_staged_reveal = true
	await _build_internal(base, tree, progress_cb)

func _build_internal(base: String, tree: SceneTree, progress_cb: Callable):
	var f = FileAccess.open(base + ".bin", FileAccess.READ)
	if f == null:
		push_error("Cannot open geometry " + base)
		return
	var magic := f.get_buffer(4).get_string_from_ascii()
	if magic != "JX03" and magic != "JX02":
		push_error("Invalid geometry magic " + magic + " in " + base)
		return
	var is_prebucketed := (magic == "JX03")
	var use_yield: bool = (tree != null)
	# Smooth 32 ms slice budget on Web eliminates 220 ms UI long-frame stutters while keeping throughput high.
	var slice_budget_ms := 32
	var slice_start := Time.get_ticks_msec()
	if not skip_visual:
		models("res://geo/plants.bin")
	if use_yield:
		if progress_cb.is_valid(): progress_cb.call(0.06, "正在读取道路与建筑网格…")
		await tree.process_frame
		slice_start = Time.get_ticks_msec()
	var meshes = f.get_32()
	var batches = f.get_32()
	var bodies = f.get_32()
	for i in meshes:
		var k = f.get_pascal_string()
		var kind = f.get_pascal_string()
		var dist = f.get_32()
		if skip_visual and (kind == "" or skip_collision):
			for j in 5:
				var size = f.get_32()
				f.seek(f.get_position() + size)
			continue
		var resource = fetch(f)
		if not skip_visual:
			var node = MeshInstance3D.new()
			node.mesh = resource
			mount(node, k, dist)
		if kind != "" and not skip_collision:
			var shape = resource.create_trimesh_shape()
			shape.backface_collision = true
			var body = solid(kind)
			var owner = body.create_shape_owner(body)
			body.shape_owner_add_shape(owner, shape)
			collisions += 1
		if use_yield and Time.get_ticks_msec() - slice_start > slice_budget_ms:
			if progress_cb.is_valid(): progress_cb.call(0.06 + 0.34 * float(i) / maxf(1.0, float(meshes)), "正在构建道路与建筑… %d%%" % int(100.0 * i / maxf(1.0, float(meshes))))
			await tree.process_frame
			slice_start = Time.get_ticks_msec()

	if is_prebucketed:
		# Fast JX03 path: directly upload pre-bucketed MultiMesh buffers with ZERO GDScript per-instance loops!
		for i in batches:
			var part = f.get_pascal_string()
			var k = f.get_pascal_string()
			var dist = f.get_32()
			var sz = f.get_32()
			if skip_visual:
				f.seek(f.get_position() + sz)
				continue
			var raw = f.get_buffer(sz).to_float32_array()
			if k == "fleet_finish":
				if not fleet.has(part):
					fleet[part] = load("res://car/body.gd").sections(part)
				for section in fleet[part]:
					var node = multi(section[2], raw)
					mount(node, section[1], dist if section[1] == "fleet_finish" else 148)
					instances += node.multimesh.instance_count
			else:
				var node = multi(palette.unit(part), raw)
				var is_hedgewood = (part == "hedgewood")
				mount(node, k, dist)
				if is_hedgewood:
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				instances += node.multimesh.instance_count
			if use_yield and Time.get_ticks_msec() - slice_start > slice_budget_ms:
				if progress_cb.is_valid(): progress_cb.call(0.40 + 0.38 * float(i) / maxf(1.0, float(batches)), "正在布置树木与设施… %d%%" % int(100.0 * i / maxf(1.0, float(batches))))
				await tree.process_frame
				slice_start = Time.get_ticks_msec()
	else:
		# Legacy JX02 fallback
		var merged_batches: Dictionary = {}
		for i in batches:
			var part = f.get_pascal_string()
			var k = f.get_pascal_string()
			var dist = f.get_32()
			var buf = f.get_buffer(f.get_32())
			if not skip_visual:
				var raw = buf.to_float32_array()
				var count = int(raw.size() / 16.0)
				var cell_size = 360.0 if (part in ["box", "pole", "ball"]) else (120.0 if (k in ["bush", "tuft"] or part == "hedgewood") else 60.0)
				for j in count:
					var off = j * 16
					var cx = int(floor(raw[off + 3] / cell_size))
					var cz = int(floor(raw[off + 11] / cell_size))
					var key = "%s|%s|%d|%d|%d" % [part, k, dist, cx, cz]
					if not merged_batches.has(key):
						merged_batches[key] = [part, k, dist, PackedFloat32Array()]
					var dst: PackedFloat32Array = merged_batches[key][3]
					var pos_old = dst.size()
					dst.resize(pos_old + 16)
					for c in 16:
						dst[pos_old + c] = raw[off + c]
		if not skip_visual:
			for item in merged_batches.values():
				var part: String = item[0]
				var k: String = item[1]
				var dist: int = item[2]
				var raw: PackedFloat32Array = item[3]
				if k == "fleet_finish":
					if not fleet.has(part):
						fleet[part] = load("res://car/body.gd").sections(part)
					for section in fleet[part]:
						var node = multi(section[2], raw)
						mount(node, section[1], dist if section[1] == "fleet_finish" else 148)
						instances += node.multimesh.instance_count
				else:
					var node = multi(palette.unit(part), raw)
					mount(node, k, dist)
					if part == "hedgewood":
						node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					instances += node.multimesh.instance_count

	for i in bodies:
		var kind = f.get_pascal_string()
		var typ = f.get_pascal_string()
		var pose = f.get_buffer(f.get_32()).to_float32_array()
		if skip_collision:
			continue
		var body = solid(kind)
		for j in range(0, pose.size(), 12):
			var basis = Basis(Vector3(pose[j], pose[j + 4], pose[j + 8]), Vector3(pose[j + 1], pose[j + 5], pose[j + 9]), Vector3(pose[j + 2], pose[j + 6], pose[j + 10]))
			var origin = Vector3(pose[j + 3], pose[j + 7], pose[j + 11])
			var size = basis.get_scale().abs()
			var is_post = typ == "cylinder"
			var key = Vector4i(roundi(size.x * 1000.0), roundi(size.y * 1000.0), roundi(size.z * 1000.0), 1 if is_post else 0)
			var shape = shape_library.get(key)
			if not shape:
				if is_post:
					shape = CylinderShape3D.new()
					shape.radius = size.x * 0.5
					shape.height = size.y
				else:
					shape = BoxShape3D.new()
					shape.size = size
				shape_library[key] = shape
			var owner = body.create_shape_owner(body)
			body.shape_owner_set_transform(owner, Transform3D(basis.orthonormalized(), origin))
			body.shape_owner_add_shape(owner, shape)
			collisions += 1
		if use_yield and Time.get_ticks_msec() - slice_start > slice_budget_ms:
			if progress_cb.is_valid(): progress_cb.call(0.78 + 0.16 * float(i) / maxf(1.0, float(bodies)), "正在建立物理碰撞… %d%%" % int(100.0 * i / maxf(1.0, float(bodies))))
			await tree.process_frame
			slice_start = Time.get_ticks_msec()
	assert(f.get_position() == f.get_length())
	f.close()
	extra = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if use_yield and progress_cb.is_valid(): progress_cb.call(0.95, "正在预热渲染管线…")
	print("District ", tiles, " tiles, ", instances, " instances, ", collisions, " contact shapes, ", Time.get_ticks_msec(), " ms")
