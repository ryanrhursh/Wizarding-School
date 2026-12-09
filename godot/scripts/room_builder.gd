class_name RoomBuilder
extends RefCounted
## Builds cozy low-poly rooms from primitives / CSG. `build(parent, "potting_shed")` returns the room root.
## Rooms: "potting_shed" (the Groundskeeper's), "headmaster_study". Shared pieces are the helpers below
## (box / cyl / ball / light, plant_pot, hanging_plant, candle, lantern, _bookshelf, portrait_frame, night_window).
## Add a new room by writing another `_room_xxx` function that uses the helpers below and registering it in `build`.

const WOOD := Color("7a5236")
const WOOD_DARK := Color("4f3424")
const STONE := Color("6e6a64")
const PLASTER := Color("8a7d68")
const TERRACOTTA := Color("b5653a")
const LEAF := Color("4f8a45")
const LEAF_DARK := Color("356b3a")
const CANDLE_FLAME := Color("ffb347")


static func build(parent: Node3D, room_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Room_" + room_id
	parent.add_child(root)
	match room_id:
		"potting_shed":
			_room_potting_shed(root)
		"headmaster_study":
			_room_headmaster_study(root)
		_:
			push_warning("RoomBuilder: unknown room '%s', using potting_shed" % room_id)
			_room_potting_shed(root)
	return root


# --- helpers -------------------------------------------------------------------------------

static func mat(color: Color, glow := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = alpha
	return m


static func box(p: Node3D, size: Vector3, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, glow := 0.0, alpha := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(color, glow, alpha)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	p.add_child(mi)
	return mi


static func cyl(p: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, color: Color, rot_deg := Vector3.ZERO, seg := 12, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(color, glow)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	p.add_child(mi)
	return mi


static func ball(p: Node3D, r: float, pos: Vector3, color: Color, squash := Vector3.ONE, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat(color, glow)
	mi.position = pos
	mi.scale = squash
	p.add_child(mi)
	return mi


static func light(p: Node3D, pos: Vector3, color: Color, energy: float, range_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.2
	p.add_child(l)
	return l


static func plant_pot(p: Node3D, pos: Vector3, scale_f := 1.0, seed_v := 0) -> void:
	var g := Node3D.new()
	g.position = pos
	g.scale = Vector3.ONE * scale_f
	p.add_child(g)
	cyl(g, 0.17, 0.12, 0.26, Vector3(0, 0.13, 0), TERRACOTTA)
	cyl(g, 0.19, 0.19, 0.05, Vector3(0, 0.27, 0), TERRACOTTA.darkened(0.1))
	cyl(g, 0.15, 0.15, 0.02, Vector3(0, 0.29, 0), Color("3a2a1d"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + seed_v
	for i in 6:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.12)
		var c := LEAF if i % 2 == 0 else LEAF_DARK
		ball(g, rng.randf_range(0.10, 0.17), Vector3(cos(a) * r, 0.42 + rng.randf() * 0.25, sin(a) * r), c, Vector3(1, 0.8, 1))


## A pot hung on a rope from `top` (a point on a beam); the pot rim sits `rope` metres below it.
static func hanging_plant(p: Node3D, top: Vector3, rope := 0.8) -> void:
	var hp := Node3D.new()
	hp.position = top
	p.add_child(hp)
	cyl(hp, 0.006, 0.006, rope, Vector3(0, -rope * 0.5, 0), WOOD_DARK, Vector3.ZERO, 4)
	cyl(hp, 0.2, 0.1, 0.2, Vector3(0, -rope - 0.1, 0), TERRACOTTA)
	for k in 5:
		var a := k * TAU / 5.0
		ball(hp, 0.14, Vector3(cos(a) * 0.17, -rope - 0.22 - k * 0.07, sin(a) * 0.17), LEAF if k % 2 == 0 else LEAF_DARK, Vector3(0.9, 1.3, 0.9))


static func candle(p: Node3D, pos: Vector3, with_light := true) -> void:
	cyl(p, 0.025, 0.028, 0.14, pos + Vector3(0, 0.07, 0), Color("efe3c4"), Vector3.ZERO, 8)
	ball(p, 0.022, pos + Vector3(0, 0.17, 0), CANDLE_FLAME, Vector3(0.8, 1.5, 0.8), 1.3)
	if with_light:
		light(p, pos + Vector3(0, 0.3, 0), Color("ffb060"), 0.9, 3.2)


static func lantern(p: Node3D, pos: Vector3, hanging_from_y := -1.0, energy := 1.4) -> void:
	if hanging_from_y > 0.0:
		var len := hanging_from_y - pos.y
		cyl(p, 0.008, 0.008, len, Vector3(pos.x, pos.y + len * 0.5, pos.z), WOOD_DARK, Vector3.ZERO, 5)
	box(p, Vector3(0.22, 0.04, 0.22), pos + Vector3(0, -0.14, 0), Color("2c2a2a"))
	box(p, Vector3(0.22, 0.04, 0.22), pos + Vector3(0, 0.16, 0), Color("2c2a2a"))
	ball(p, 0.1, pos, Color("ffb347"), Vector3(1, 1.2, 1), 1.0)
	light(p, pos, Color("ffb866"), energy, 5.5)


# --- the potting shed / greenhouse ---------------------------------------------------------------------------------

static func _room_potting_shed(root: Node3D) -> void:
	var W := 4.7     # half width
	var BACK := -4.0
	var H := 4.0

	# floor: planks
	box(root, Vector3(W * 2, 0.2, 11), Vector3(0, -0.1, 1.0), Color("6a4a33"))
	for i in 16:
		var x := -W + 0.3 + i * 0.6
		box(root, Vector3(0.025, 0.004, 11), Vector3(x, 0.002, 1.0), Color("4d3424"))

	# back wall with a window hole (CSG)
	var wall := CSGBox3D.new()
	wall.size = Vector3(W * 2, H, 0.3)
	wall.position = Vector3(0, H * 0.5, BACK)
	wall.material = mat(PLASTER)
	var hole := CSGBox3D.new()
	hole.operation = CSGShape3D.OPERATION_SUBTRACTION
	hole.size = Vector3(1.9, 1.6, 0.6)
	hole.position = Vector3(0.9, 0.7, 0)   # relative to wall centre
	wall.add_child(hole)
	root.add_child(wall)
	# timber base + upper panelling
	box(root, Vector3(W * 2, 0.9, 0.12), Vector3(0, 0.45, BACK + 0.2), WOOD)
	box(root, Vector3(W * 2, 0.08, 0.16), Vector3(0, 0.92, BACK + 0.2), WOOD_DARK)
	for i in 8:
		box(root, Vector3(0.12, H, 0.1), Vector3(-W + 0.6 + i * 1.25, H * 0.5, BACK + 0.18), WOOD_DARK)

	# window: frame, panes (cool moonlit night), cross bars, sill, moon
	var wx := 0.9
	var wy := 2.1
	box(root, Vector3(1.9, 1.6, 0.04), Vector3(wx, wy, BACK + 0.02), Color("2e4678"), Vector3.ZERO, 0.8)
	ball(root, 0.18, Vector3(wx - 0.45, wy + 0.3, BACK + 0.06), Color("e8e2b8"), Vector3(1, 1, 0.2), 0.75)
	for s in [-1, 1]:
		box(root, Vector3(0.1, 1.8, 0.12), Vector3(wx + s * 0.97, wy, BACK + 0.12), WOOD_DARK)
		box(root, Vector3(2.1, 0.1, 0.12), Vector3(wx, wy + s * 0.85, BACK + 0.12), WOOD_DARK)
	box(root, Vector3(0.06, 1.6, 0.1), Vector3(wx, wy, BACK + 0.14), WOOD_DARK)
	box(root, Vector3(1.9, 0.06, 0.1), Vector3(wx, wy, BACK + 0.14), WOOD_DARK)
	box(root, Vector3(2.2, 0.08, 0.35), Vector3(wx, wy - 0.88, BACK + 0.25), WOOD)
	plant_pot(root, Vector3(wx - 0.6, wy - 0.84, BACK + 0.28), 0.6, 1)
	plant_pot(root, Vector3(wx + 0.55, wy - 0.84, BACK + 0.28), 0.5, 2)
	# moonlight spill from the window
	var moon := SpotLight3D.new()
	moon.position = Vector3(wx, wy + 0.3, BACK + 0.4)
	moon.rotation_degrees = Vector3(-62, 0, 0)
	moon.light_color = Color("9db8ff")
	moon.light_energy = 3.0
	moon.spot_range = 9.0
	moon.spot_angle = 38.0
	moon.spot_attenuation = 0.6
	root.add_child(moon)

	# left wall: planks, with the bookshelf against it
	box(root, Vector3(0.3, H, 11), Vector3(-W - 0.15, H * 0.5, 1.0), PLASTER)
	box(root, Vector3(0.12, 0.9, 11), Vector3(-W + 0.06, 0.45, 1.0), WOOD)
	for i in 5:
		box(root, Vector3(0.1, H, 0.1), Vector3(-W + 0.05, H * 0.5, -3.4 + i * 2.2), WOOD_DARK)

	# right wall: greenhouse glass panels
	box(root, Vector3(0.12, 0.9, 11), Vector3(W - 0.06, 0.45, 1.0), WOOD)
	box(root, Vector3(0.04, H - 0.9, 11), Vector3(W - 0.03, 0.9 + (H - 0.9) * 0.5, 1.0), Color("a8d6d0"), Vector3.ZERO, 0.0, 0.22)
	for i in 6:
		box(root, Vector3(0.14, H, 0.12), Vector3(W - 0.07, H * 0.5, -3.6 + i * 2.0), WOOD_DARK)
	for y in [1.9, 2.9]:
		box(root, Vector3(0.12, 0.08, 11), Vector3(W - 0.07, y, 1.0), WOOD_DARK)

	# ceiling beams + a glass roof strip
	for i in 6:
		box(root, Vector3(W * 2, 0.22, 0.2), Vector3(0, H - 0.1, -3.6 + i * 1.7), WOOD_DARK)
	box(root, Vector3(0.25, 0.25, 11), Vector3(0, H - 0.1, 1.0), WOOD_DARK)

	# bookshelf (back-left)
	_bookshelf(root, Vector3(-3.2, 0, BACK + 0.45))

	# table with candles (right of centre)
	var tx := 2.0
	var tz := -1.9
	box(root, Vector3(2.0, 0.1, 0.95), Vector3(tx, 0.86, tz), WOOD)
	for sx in [-0.88, 0.88]:
		for sz in [-0.38, 0.38]:
			box(root, Vector3(0.1, 0.82, 0.1), Vector3(tx + sx, 0.41, tz + sz), WOOD_DARK)
	box(root, Vector3(1.8, 0.06, 0.08), Vector3(tx, 0.35, tz - 0.38), WOOD_DARK)
	candle(root, Vector3(tx - 0.55, 0.91, tz + 0.1))
	candle(root, Vector3(tx - 0.4, 0.91, tz - 0.12), false)
	plant_pot(root, Vector3(tx + 0.45, 0.91, tz), 0.9, 3)
	box(root, Vector3(0.34, 0.07, 0.24), Vector3(tx - 0.05, 0.945, tz + 0.2), Color("7a3b3b"), Vector3(0, 12, 0))
	box(root, Vector3(0.3, 0.06, 0.22), Vector3(tx - 0.04, 1.005, tz + 0.2), Color("3f5f78"), Vector3(0, -8, 0))
	cyl(root, 0.06, 0.05, 0.1, Vector3(tx + 0.85, 0.96, tz + 0.2), Color("d7c9a8"))   # mug
	# trowel
	box(root, Vector3(0.05, 0.02, 0.22), Vector3(tx + 0.1, 0.92, tz + 0.3), Color("8e8e92"), Vector3(0, 25, 0))
	# stools
	for sx in [-0.5, 0.6]:
		cyl(root, 0.2, 0.2, 0.06, Vector3(tx + sx, 0.56, tz + 0.95), WOOD)
		cyl(root, 0.05, 0.07, 0.54, Vector3(tx + sx, 0.27, tz + 0.95), WOOD_DARK, Vector3.ZERO, 8)

	# rug (round, two tones) under the cast
	cyl(root, 1.9, 1.9, 0.03, Vector3(-0.9, 0.015, -0.6), Color("7d3a3a"), Vector3.ZERO, 28)
	cyl(root, 1.5, 1.5, 0.035, Vector3(-0.9, 0.018, -0.6), Color("c9a86a"), Vector3.ZERO, 28)
	cyl(root, 1.2, 1.2, 0.04, Vector3(-0.9, 0.021, -0.6), Color("5d4a7a"), Vector3.ZERO, 28)

	# tools leaning on the back wall
	for t in [[-0.9, "rake"], [-0.45, "spade"]]:
		var tx2: float = t[0]
		cyl(root, 0.025, 0.025, 2.1, Vector3(tx2, 1.0, BACK + 0.4), Color("8a6a46"), Vector3(-6, 0, 0), 6)
		if t[1] == "rake":
			box(root, Vector3(0.5, 0.05, 0.05), Vector3(tx2, 0.06, BACK + 0.55), Color("6e6e72"))
		else:
			box(root, Vector3(0.24, 0.3, 0.03), Vector3(tx2, 0.2, BACK + 0.5), Color("7f8086"))
	# watering can
	var wc := Node3D.new()
	wc.position = Vector3(-1.8, 0, BACK + 0.6)
	root.add_child(wc)
	cyl(wc, 0.17, 0.19, 0.34, Vector3(0, 0.17, 0), Color("4f7f7a"))
	cyl(wc, 0.025, 0.04, 0.38, Vector3(0.24, 0.3, 0), Color("4f7f7a"), Vector3(0, 0, -50), 6)
	box(wc, Vector3(0.04, 0.3, 0.04), Vector3(-0.19, 0.38, 0), Color("3c5f5b"), Vector3(0, 0, 20))

	# barrel + crates (back right)
	cyl(root, 0.38, 0.34, 0.8, Vector3(4.0, 0.4, -3.3), WOOD, Vector3.ZERO, 14)
	for y in [0.2, 0.6]:
		cyl(root, 0.4, 0.4, 0.04, Vector3(4.0, y, -3.3), Color("3b3b40"), Vector3.ZERO, 14)
	box(root, Vector3(0.7, 0.5, 0.6), Vector3(-4.0, 0.25, -1.2), WOOD, Vector3(0, 12, 0))
	box(root, Vector3(0.5, 0.4, 0.5), Vector3(-3.95, 0.7, -1.1), WOOD_DARK, Vector3(0, -8, 0))
	plant_pot(root, Vector3(-4.0, 0.9, -1.2), 0.7, 4)

	# big floor plants
	plant_pot(root, Vector3(4.0, 0, -1.0), 2.2, 5)
	plant_pot(root, Vector3(3.5, 0, 0.5), 1.5, 6)
	plant_pot(root, Vector3(-4.1, 0, 1.4), 2.0, 7)
	plant_pot(root, Vector3(-3.5, 0, 2.6), 1.2, 8)

	# hanging plants + lanterns from the beams
	# rope 1.15 keeps the whole pot inside the camera's view (rim ~70 px below the top edge), and x keeps
	# them clear of the cast's heads and of the portrait panel on the right
	for hx in [-0.3, 1.0]:
		hanging_plant(root, Vector3(hx, H - 0.2, -2.6), 1.15)
	lantern(root, Vector3(-1.9, 3.0, -1.2), H - 0.2, 1.5)
	lantern(root, Vector3(1.0, 3.1, 0.2), H - 0.2, 0.9)
	# a floor lantern + soft fill so faces are never lost in the dark
	cyl(root, 0.22, 0.26, 0.3, Vector3(-3.7, 0.15, -3.0), WOOD_DARK, Vector3.ZERO, 10)
	lantern(root, Vector3(-3.7, 0.55, -3.0), -1.0, 1.0)
	light(root, Vector3(0.0, 2.6, 4.0), Color("ffd9a8"), 0.55, 12.0)


static func _bookshelf(root: Node3D, at: Vector3) -> void:
	var g := Node3D.new()
	g.position = at
	root.add_child(g)
	var w := 2.0
	var h := 2.9
	var d := 0.42
	box(g, Vector3(0.08, h, d), Vector3(-w * 0.5, h * 0.5, 0), WOOD_DARK)
	box(g, Vector3(0.08, h, d), Vector3(w * 0.5, h * 0.5, 0), WOOD_DARK)
	box(g, Vector3(w, h, 0.05), Vector3(0, h * 0.5, -d * 0.5), WOOD)
	box(g, Vector3(w + 0.16, 0.1, d + 0.06), Vector3(0, h + 0.05, 0), WOOD_DARK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var colors := [Color("7a3b3b"), Color("3f5f78"), Color("5d7a45"), Color("8a6a2e"), Color("5d4a7a"), Color("a3523a"), Color("d7c9a8")]
	for row in 5:
		var y := 0.05 + row * 0.58
		box(g, Vector3(w, 0.06, d), Vector3(0, y, 0), WOOD_DARK)
		var x := -w * 0.5 + 0.1
		while x < w * 0.5 - 0.15:
			var bw := rng.randf_range(0.07, 0.15)
			var bh := rng.randf_range(0.28, 0.5)
			if row == 4 and rng.randf() < 0.35:
				x += 0.12          # a gap
				continue
			box(g, Vector3(bw, bh, d * 0.7), Vector3(x + bw * 0.5, y + 0.03 + bh * 0.5, 0.02), colors[rng.randi() % colors.size()], Vector3(0, 0, rng.randf_range(-3, 3) if rng.randf() < 0.15 else 0))
			x += bw + 0.01
	candle(g, Vector3(-0.5, 0.06 + 3 * 0.58 + 0.03, 0.05), false)
	plant_pot(g, Vector3(0.55, 0.06 + 2 * 0.58 + 0.03, 0.0), 0.5, 9)


# --- shared pieces for the castle rooms ------------------------------------------------------------------------

## A framed painting on a wall facing +z. The sitter is a dark silhouette with two faintly glowing eyes (the
## castle's portraits watch you; that is the soft-spooky texture).
static func portrait_frame(p: Node3D, pos: Vector3, size: Vector2, canvas: Color, eyes := true, collar := Color(0, 0, 0, 0)) -> void:
	box(p, Vector3(size.x + 0.16, size.y + 0.16, 0.06), pos, Color("8a6a2e"))
	box(p, Vector3(size.x, size.y, 0.02), pos + Vector3(0, 0, 0.035), canvas)
	ball(p, size.x * 0.22, pos + Vector3(0, size.y * 0.08, 0.05), canvas.darkened(0.55), Vector3(1, 1.2, 0.15))
	box(p, Vector3(size.x * 0.7, size.y * 0.3, 0.01), pos + Vector3(0, -size.y * 0.33, 0.05), canvas.darkened(0.55))
	if collar.a > 0.0:
		for k in 5:   # a small lace ruff: a row of pale scallops under the chin
			ball(p, size.x * 0.06, pos + Vector3((k - 2) * size.x * 0.075, -size.y * 0.13, 0.06), collar, Vector3(1, 0.8, 0.3))
	if eyes:
		for s in [-1, 1]:
			ball(p, 0.018, pos + Vector3(s * size.x * 0.07, size.y * 0.11, 0.075), Color("ffe9a0"), Vector3(1, 0.6, 0.4), 1.6)


## A tall arched night window in a back wall at z = `wall_z` (the wall must already have a hole there).
static func night_window(p: Node3D, center: Vector3, w: float, h: float) -> void:
	var z := center.z
	box(p, Vector3(w, h, 0.04), Vector3(center.x, center.y, z + 0.02), Color("2e4678"), Vector3.ZERO, 0.8)
	cyl(p, w * 0.5, w * 0.5, 0.04, Vector3(center.x, center.y + h * 0.5, z + 0.02), Color("2e4678"), Vector3(90, 0, 0), 20, 0.8)
	ball(p, 0.16, Vector3(center.x + w * 0.2, center.y + h * 0.3, z + 0.06), Color("e8e2b8"), Vector3(1, 1, 0.2), 0.75)
	for s in [-1, 1]:
		box(p, Vector3(0.12, h + 0.1, 0.14), Vector3(center.x + s * (w * 0.5 + 0.02), center.y, z + 0.1), WOOD_DARK)
	box(p, Vector3(0.06, h + w * 0.5, 0.1), Vector3(center.x, center.y + w * 0.25, z + 0.13), WOOD_DARK)
	for k in 3:
		box(p, Vector3(w, 0.05, 0.1), Vector3(center.x, center.y - h * 0.5 + (k + 1) * h * 0.25, z + 0.13), WOOD_DARK)
	box(p, Vector3(w + 0.4, 0.1, 0.4), Vector3(center.x, center.y - h * 0.5 - 0.05, z + 0.22), STONE)


# --- the Headmaster's study ------------------------------------------------------------------------------------

static func _room_headmaster_study(root: Node3D) -> void:
	var W := 4.7
	var BACK := -4.0
	var H := 4.4
	var WALL := Color("4b4458")
	var STONE_FLOOR := Color("5b524b")

	# floor: flagstones + a rug under the cast
	box(root, Vector3(W * 2, 0.2, 11), Vector3(0, -0.1, 1.0), STONE_FLOOR)
	for i in 12:
		box(root, Vector3(0.03, 0.004, 11), Vector3(-W + 0.4 + i * 0.8, 0.002, 1.0), STONE_FLOOR.darkened(0.25))
	for i in 12:
		box(root, Vector3(W * 2, 0.004, 0.03), Vector3(0, 0.002, -3.6 + i * 0.8), STONE_FLOOR.darkened(0.25))
	box(root, Vector3(3.6, 0.03, 2.4), Vector3(-0.2, 0.015, -0.7), Color("6b2f45"))
	box(root, Vector3(3.2, 0.035, 2.0), Vector3(-0.2, 0.018, -0.7), Color("c9a24a"))
	box(root, Vector3(3.0, 0.04, 1.8), Vector3(-0.2, 0.021, -0.7), Color("3d2f5c"))

	# back wall with an arched window hole (CSG), wainscot, pilasters
	var wx := -0.1
	var wy := 1.95     # arch top at wy + wh/2 + ww/2 = 3.3: ~55 px below the top edge of the study camera
	var ww := 1.3
	var wh := 1.4
	var wall := CSGBox3D.new()
	wall.size = Vector3(W * 2, H, 0.3)
	wall.position = Vector3(0, H * 0.5, BACK)
	wall.material = mat(WALL)
	var hole := CSGBox3D.new()
	hole.operation = CSGShape3D.OPERATION_SUBTRACTION
	hole.size = Vector3(ww, wh, 0.6)
	hole.position = Vector3(wx, wy - H * 0.5, 0)
	wall.add_child(hole)
	var arch := CSGCylinder3D.new()
	arch.operation = CSGShape3D.OPERATION_SUBTRACTION
	arch.radius = ww * 0.5
	arch.height = 0.6
	arch.sides = 20
	arch.rotation_degrees = Vector3(90, 0, 0)
	arch.position = Vector3(wx, wy + wh * 0.5 - H * 0.5, 0)
	wall.add_child(arch)
	root.add_child(wall)
	night_window(root, Vector3(wx, wy, BACK), ww, wh)
	box(root, Vector3(W * 2, 1.0, 0.1), Vector3(0, 0.5, BACK + 0.2), WOOD_DARK)
	box(root, Vector3(W * 2, 0.08, 0.16), Vector3(0, 1.02, BACK + 0.22), Color("8a6a2e"))
	for x in [-4.2, -1.3, 1.1, 4.2]:
		box(root, Vector3(0.3, H, 0.2), Vector3(x, H * 0.5, BACK + 0.15), WALL.darkened(0.2))
	var moon := SpotLight3D.new()
	moon.position = Vector3(wx, wy + 0.4, BACK + 0.4)
	moon.rotation_degrees = Vector3(-58, 0, 0)
	moon.light_color = Color("9db8ff")
	moon.light_energy = 2.6
	moon.spot_range = 9.0
	moon.spot_angle = 34.0
	root.add_child(moon)

	# side walls
	for s in [-1, 1]:
		box(root, Vector3(0.3, H, 11), Vector3(s * (W + 0.15), H * 0.5, 1.0), WALL)
		box(root, Vector3(0.12, 1.0, 11), Vector3(s * (W - 0.06), 0.5, 1.0), WOOD_DARK)
	# ceiling beams
	for i in 6:
		box(root, Vector3(W * 2, 0.24, 0.22), Vector3(0, H - 0.12, -3.6 + i * 1.7), WOOD_DARK)

	# back-left: a sideboard under the Lady in Lace (kept low so the whole frame stays in view);
	# back-right: a bookshelf
	box(root, Vector3(2.0, 1.0, 0.5), Vector3(-2.75, 0.5, BACK + 0.45), WOOD_DARK)
	box(root, Vector3(2.1, 0.06, 0.56), Vector3(-2.75, 1.03, BACK + 0.45), WOOD)
	for k in 3:
		cyl(root, 0.07, 0.08, 0.2 + k * 0.05, Vector3(-3.45 + k * 0.22, 1.16 + k * 0.025, BACK + 0.45), [Color("5d7a6b"), Color("7a3b3b"), Color("3f5f78")][k])
	candle(root, Vector3(-2.0, 1.06, BACK + 0.45))
	portrait_frame(root, Vector3(-2.75, 1.95, BACK + 0.2), Vector2(0.75, 0.95), Color("5d4a3a"), true, Color("efe6d6"))
	_bookshelf(root, Vector3(2.65, 0, BACK + 0.45))

	# the Headmaster's desk (left), chair, and clutter
	var dx := -2.6
	var dz := -1.9
	box(root, Vector3(1.7, 0.1, 0.9), Vector3(dx, 0.84, dz), WOOD)
	box(root, Vector3(1.6, 0.74, 0.06), Vector3(dx, 0.42, dz + 0.4), WOOD_DARK)
	for sx in [-0.78, 0.78]:
		box(root, Vector3(0.12, 0.8, 0.8), Vector3(dx + sx, 0.4, dz), WOOD_DARK)
	box(root, Vector3(0.6, 1.2, 0.08), Vector3(dx - 0.1, 0.95, dz - 0.75), Color("5a2a3a"))   # chair back
	box(root, Vector3(0.6, 0.08, 0.55), Vector3(dx - 0.1, 0.5, dz - 0.5), Color("5a2a3a"))
	for b in [[0.0, Color("7a3b3b")], [0.06, Color("3f5f78")], [0.12, Color("8a6a2e")]]:
		box(root, Vector3(0.34, 0.06, 0.25), Vector3(dx + 0.5, 0.92 + b[0], dz + 0.05), b[1], Vector3(0, b[0] * 150.0, 0))
	candle(root, Vector3(dx - 0.6, 0.89, dz + 0.1))
	cyl(root, 0.05, 0.06, 0.08, Vector3(dx + 0.05, 0.93, dz + 0.2), Color("1d1a26"))          # ink pot
	box(root, Vector3(0.012, 0.3, 0.012), Vector3(dx + 0.08, 1.06, dz + 0.2), Color("f1e4c8"), Vector3(0, 0, -18))   # quill
	box(root, Vector3(0.4, 0.005, 0.3), Vector3(dx - 0.15, 0.895, dz + 0.15), Color("efe3c4"), Vector3(0, 8, 0))      # letter
	# orrery: a brass stand with a glowing sun and two orbiting worlds
	cyl(root, 0.012, 0.012, 0.32, Vector3(dx + 0.15, 1.05, dz - 0.2), Color("b08a3e"), Vector3.ZERO, 6)
	ball(root, 0.07, Vector3(dx + 0.15, 1.23, dz - 0.2), Color("ffcf6a"), Vector3.ONE, 1.4)
	cyl(root, 0.2, 0.2, 0.008, Vector3(dx + 0.15, 1.23, dz - 0.2), Color("b08a3e"), Vector3(0, 0, 8), 24)
	ball(root, 0.03, Vector3(dx + 0.35, 1.25, dz - 0.2), Color("6a8fd0"))
	ball(root, 0.025, Vector3(dx - 0.02, 1.22, dz - 0.05), Color("c86a4a"))
	light(root, Vector3(dx + 0.15, 1.5, dz - 0.2), Color("ffc46a"), 0.8, 3.0)

	# fireplace (left wall, facing +x) with a warm glow
	var fx := -W + 0.25
	var fz := -1.0
	box(root, Vector3(0.5, 1.5, 1.9), Vector3(fx, 0.75, fz), STONE)
	box(root, Vector3(0.6, 0.12, 2.1), Vector3(fx + 0.05, 1.56, fz), STONE.darkened(0.2))
	box(root, Vector3(0.1, 0.8, 1.0), Vector3(fx + 0.22, 0.45, fz), Color("1b1416"))
	for k in 2:   # logs
		cyl(root, 0.06, 0.06, 0.7, Vector3(fx + 0.32, 0.08 + k * 0.08, fz + k * 0.05), WOOD_DARK, Vector3(90, 0, 0), 8)
	for k in 4:   # flames: tall thin cones, hot core in front
		var fp := Vector3(fx + 0.3 + (k % 2) * 0.04, 0.17, fz - 0.24 + k * 0.16)
		var fh := 0.32 + 0.12 * float(k % 3)
		cyl(root, 0.0, 0.08, fh, fp + Vector3(0, fh * 0.5, 0), Color("ff7a2a"), Vector3.ZERO, 8, 1.5)
		cyl(root, 0.0, 0.045, fh * 0.6, fp + Vector3(0.05, fh * 0.3, 0), Color("ffd46a"), Vector3.ZERO, 8, 1.8)
	light(root, Vector3(fx + 0.7, 0.6, fz), Color("ff9a4a"), 1.6, 5.0)
	candle(root, Vector3(fx + 0.05, 1.62, fz - 0.6), false)
	candle(root, Vector3(fx + 0.05, 1.62, fz + 0.6), false)
	box(root, Vector3(0.18, 0.35, 0.22), Vector3(fx + 0.05, 1.8, fz), Color("2b2433"))         # mantel clock
	cyl(root, 0.07, 0.07, 0.02, Vector3(fx + 0.15, 1.85, fz), Color("efe3c4"), Vector3(0, 0, 90), 14)

	# grandfather clock (back-left corner, behind the fireplace) and a globe (front-right)
	box(root, Vector3(0.5, 2.3, 0.4), Vector3(-4.2, 1.15, -3.2), WOOD_DARK)
	cyl(root, 0.17, 0.17, 0.03, Vector3(-4.2, 1.95, -2.99), Color("efe3c4"), Vector3(90, 0, 0), 16)
	box(root, Vector3(0.02, 0.12, 0.01), Vector3(-4.2, 1.98, -2.97), Color("1d1a26"), Vector3(0, 0, 160))
	cyl(root, 0.06, 0.06, 0.02, Vector3(-4.2, 0.9, -2.99), Color("b08a3e"), Vector3(90, 0, 0), 10)
	cyl(root, 0.03, 0.18, 0.9, Vector3(2.9, 0.45, 0.4), WOOD_DARK, Vector3.ZERO, 10)
	ball(root, 0.3, Vector3(2.9, 1.2, 0.4), Color("4f7f9a"))
	cyl(root, 0.33, 0.33, 0.02, Vector3(2.9, 1.2, 0.4), Color("b08a3e"), Vector3(0, 0, 23), 24)

	# floating candles: low enough to stay fully inside the camera's view
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 7:
		var c := Vector3(-3.4 + i * 1.15, 2.75 + rng.randf_range(-0.15, 0.2), -2.9 + rng.randf_range(-0.3, 0.3))
		candle(root, c, i % 3 == 0)

	light(root, Vector3(0.0, 2.6, 4.0), Color("ffd9a8"), 0.55, 12.0)
