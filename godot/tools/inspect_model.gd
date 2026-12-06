extends SceneTree
## Prints stats for a model:  godot --headless --path godot --script tools/inspect_model.gd -- res://assets/characters/x.glb
## Reports mesh count, triangles, skeleton, animations (+lengths), bounding box and texture sizes.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else ""
	var scene := load(path) as PackedScene
	if scene == null:
		print("INSPECT FAIL: cannot load ", path)
		quit(1)
		return
	var root := scene.instantiate()
	var meshes: Array[MeshInstance3D] = []
	var skeletons: Array[Skeleton3D] = []
	var players: Array[AnimationPlayer] = []
	_walk(root, meshes, skeletons, players)
	var tris := 0
	var textures := {}
	var surfaces := 0
	var aabb := AABB()
	var first := true
	for mi in meshes:
		var m := mi.mesh
		for s in m.get_surface_count():
			surfaces += 1
			var arrays := m.surface_get_arrays(s)
			var idx: Variant = arrays[Mesh.ARRAY_INDEX]
			tris += (idx.size() if idx != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3
			var mat := mi.get_active_material(s)
			if mat is BaseMaterial3D:
				for slot in ["albedo_texture", "normal_texture", "roughness_texture", "metallic_texture"]:
					var t: Texture2D = mat.get(slot)
					if t:
						textures["%s=%dx%d" % [slot, t.get_width(), t.get_height()]] = true
		var local := mi.transform * m.get_aabb()
		aabb = local if first else aabb.merge(local)
		first = false
	print("INSPECT ", path)
	print("  meshes: %d  surfaces: %d  triangles: %d" % [meshes.size(), surfaces, tris])
	print("  skeletons: %d  bones: %s" % [skeletons.size(), str(skeletons[0].get_bone_count()) if skeletons.size() > 0 else "-"])
	print("  bbox pos: %s  size: %s" % [aabb.position, aabb.size])
	print("  textures: ", textures.keys())
	print("  animation players: %d" % players.size())
	for p in players:
		for a in p.get_animation_list():
			var anim := p.get_animation(a)
			print("    anim '%s' length %.2fs tracks %d loop %s" % [a, anim.length, anim.get_track_count(), anim.loop_mode])
	root.free()
	quit(0)

func _walk(n: Node, meshes: Array, skeletons: Array, players: Array) -> void:
	if n is MeshInstance3D: meshes.append(n)
	if n is Skeleton3D: skeletons.append(n)
	if n is AnimationPlayer: players.append(n)
	for c in n.get_children(): _walk(c, meshes, skeletons, players)
