class_name CharacterActor
extends Node3D
## One character in the 3D scene. Everything is driven by its data entry (data/characters.json):
##  - instances the GLB at `model_path` (or a primitive stand-in if it is missing / empty)
##  - auto-fits: scales to `target_height`, feet on y=0, centred on x/z, turned by `yaw_offset`
##  - replaces every surface material with an UNLIT one that uses ONLY the embedded albedo texture
##  - plays the mapped idle animation on loop, or a tiny procedural breathing/sway if there are none

var def: Dictionary = {}
var model: Node3D = null
var anim_player: AnimationPlayer = null
var is_standin := false
var procedural := false
var state := "idle"
var report: Dictionary = {}

var _fit: Node3D          # holds the fitted model (scale / yaw / offset)
var _pivot: Node3D        # procedural motion is applied here (origin at the feet)
var _t := 0.0
var _talk := 0.0          # 0..1 blend toward talking
var _walk := 0.0


func setup(character_def: Dictionary) -> void:
	def = character_def
	name = String(def.get("id", "character"))
	var p: Array = def.get("position", [0, 0, 0])
	position = Vector3(p[0], p[1], p[2])
	rotation_degrees.y = float(def.get("stage_yaw", 0.0))

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	_fit = Node3D.new()
	_fit.name = "Fit"
	_pivot.add_child(_fit)

	var scene := _try_load(String(def.get("model_path", "")))
	if scene:
		model = scene.instantiate() as Node3D
	if model == null:
		model = _make_standin()
		is_standin = true
	_fit.add_child(model)

	var target_h := float(def.get("target_height", 1.75))
	var yaw := float(def.get("yaw_offset", 0.0))
	_fit_model(target_h, yaw)
	var mats := _make_unlit(model)

	anim_player = _find_anim_player(model)
	play("idle")
	procedural = anim_player == null or not anim_player.is_playing()
	report = {
		"id": def.get("id"), "standin": is_standin, "materials_replaced": mats,
		"animation": "procedural (no usable GLB animation)" if procedural else "GLB: " + String(anim_player.current_animation),
		"height": _world_aabb_size().y,
	}


func play(new_state: String) -> void:
	state = new_state
	if anim_player == null:
		return
	var mapped := String(def.get("animations", {}).get(new_state, ""))
	if mapped != "" and anim_player.has_animation(mapped):
		var a := anim_player.get_animation(mapped)
		a.loop_mode = Animation.LOOP_LINEAR
		anim_player.play(mapped, 0.25)
	elif new_state != "idle":
		play("idle")


func has_state(s: String) -> bool:
	if anim_player:
		var mapped := String(def.get("animations", {}).get(s, ""))
		return mapped != "" and anim_player.has_animation(mapped)
	return true if s == "idle" or s == "talk" or s == "walk" else false   # procedural versions


func _process(delta: float) -> void:
	_t += delta
	if not procedural:
		return
	_talk = move_toward(_talk, 1.0 if state == "talk" else 0.0, delta * 4.0)
	_walk = move_toward(_walk, 1.0 if state == "walk" else 0.0, delta * 4.0)
	var breath := sin(_t * 1.7) * 0.012
	var talk_bob := sin(_t * 9.0) * 0.012 * _talk
	_pivot.scale = Vector3(1.0 - breath * 0.5, 1.0 + breath + talk_bob, 1.0 - breath * 0.5)
	_pivot.rotation.z = sin(_t * 0.8) * 0.018 + sin(_t * 5.5) * 0.02 * _walk
	_pivot.rotation.x = sin(_t * 4.3) * 0.02 * _talk
	_pivot.position.y = abs(sin(_t * 5.5)) * 0.06 * _walk


# ---------------------------------------------------------------------------------------------

func _try_load(path: String) -> PackedScene:
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res := load(path)
	return res as PackedScene


func _fit_model(target_h: float, yaw_deg: float) -> void:
	var local := _local_aabb(model, Transform3D.IDENTITY)
	if local.size.y <= 0.0001:
		return
	var s := target_h / local.size.y
	var basis := Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis.from_scale(Vector3.ONE * s)
	var box: AABB = Transform3D(basis, Vector3.ZERO) * local
	var c := box.get_center()
	_fit.transform = Transform3D(basis, Vector3(-c.x, -box.position.y, -c.z))


## AABB of all meshes under n, in the space of n's parent (includes n's own transform).
func _local_aabb(n: Node, acc: Transform3D) -> AABB:
	var out := AABB()
	var have := false
	var xf := acc
	if n is Node3D:
		xf = acc * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = xf * (n as MeshInstance3D).mesh.get_aabb()
		have = true
	for c in n.get_children():
		var sub := _local_aabb(c, xf)
		if sub.size == Vector3.ZERO and sub.position == Vector3.ZERO:
			continue
		out = sub if not have else out.merge(sub)
		have = true
	return out


func _world_aabb_size() -> Vector3:
	var a := _local_aabb(model, _fit.transform)
	return a.size


## Every surface -> unlit StandardMaterial3D with ONLY the albedo texture (normal / roughness / metal ignored).
func _make_unlit(n: Node) -> int:
	var count := 0
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				var src := mi.get_active_material(i)
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if src is BaseMaterial3D:
					var b := src as BaseMaterial3D
					m.albedo_texture = b.albedo_texture
					m.albedo_color = Color.WHITE if b.albedo_texture else b.albedo_color
					m.cull_mode = b.cull_mode
				mi.set_surface_override_material(i, m)
				count += 1
	for c in n.get_children():
		count += _make_unlit(c)
	return count


func _find_anim_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_anim_player(c)
		if r:
			return r
	return null


## Primitive stand-in used until the real GLB is available: a robed figure with a hat.
func _make_standin() -> Node3D:
	var root := Node3D.new()
	root.name = "StandIn"
	var col := Color.from_string(String(def.get("standin_color", "#7a6a9a")), Color(0.48, 0.42, 0.6))
	var robe := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.18
	cone.bottom_radius = 0.42
	cone.height = 1.2
	robe.mesh = cone
	robe.position.y = 0.6
	root.add_child(robe)
	var head := MeshInstance3D.new()
	head.mesh = SphereMesh.new()
	(head.mesh as SphereMesh).radius = 0.2
	(head.mesh as SphereMesh).height = 0.4
	head.position.y = 1.4
	root.add_child(head)
	var hat := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.0
	hm.bottom_radius = 0.26
	hm.height = 0.45
	hat.mesh = hm
	hat.position.y = 1.72
	root.add_child(hat)
	for mi: MeshInstance3D in [robe, head, hat]:
		var m := StandardMaterial3D.new()
		m.albedo_color = col if mi != head else Color(0.93, 0.78, 0.62)
		mi.set_surface_override_material(0, m)
	return root
