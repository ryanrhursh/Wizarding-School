extends Node
## Screenshot / verification harness (development tool). Run (see README):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver opengl3 -- --capture=/abs/out/dir --mode=look
## Modes:  look   -> framing report + several idle frames + motion measurement + idle/talk/walk states
##         convo  -> plays the --cast character's conversation end to end through REAL input events (mouse click,
##                   number key, Space / d-pad / joypad A), shooting key moments and printing CHECK lines. The path
##                   is driven by the data: 1st tagged choice = the loved tag (mouse), 2nd = a non-loved tag (key),
##                   plain choice = the 2nd option (d-pad + joypad A).
##         exchange -> the scene conversation --conv=<id> (default drop_in) with two speakers.
##         standin -> missing-model fallback.
##         hud    -> bond HUD states through the real mechanic: mid-track (after a tier-up) and the top tier.
## Other args: --scene=<id> (which scene, read by main.gd), --cast=<id>, --name=<file prefix> (default: cast id).
var main: Node
var args: PackedStringArray = []
var out_dir := ""
var mode := "look"
var cast_id := "groundskeeper"
var conv_id := "drop_in"
var prefix := ""
var ui: DialogueUI
var failures := 0

func _ready() -> void:
	for a in args:
		if a.begins_with("--capture="): out_dir = a.substr(10)
		if a.begins_with("--mode="): mode = a.substr(7)
		if a.begins_with("--cast="): cast_id = a.substr(7)
		if a.begins_with("--conv="): conv_id = a.substr(7)
		if a.begins_with("--name="): prefix = a.substr(7)
	if prefix == "": prefix = cast_id
	ui = main.ui
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().process_frame
	await call(mode)
	print("RESULT failures=", failures)
	get_tree().quit()

func frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func check(ok: bool, what: String) -> void:
	if not ok: failures += 1
	print("CHECK ", "ok  " if ok else "FAIL", what)

func shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [out_dir, prefix, name])
	print("SHOT ", name, " ", img.get_size())
	return img

func crop_diff(a: Image, b: Image, r: Rect2i) -> float:
	var total := 0.0
	var n := 0
	for y in range(r.position.y, r.end.y, 2):
		for x in range(r.position.x, r.end.x, 2):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			total += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
			n += 1
	return total / maxf(n, 1)

func actor_rect(id: String) -> Rect2i:
	var cam: Camera3D = main.camera
	var a: Node3D = main.actors[id]
	var h: float = a.report.get("height", 1.8)
	var feet := cam.unproject_position(a.global_position)
	var head := cam.unproject_position(a.global_position + Vector3(0, h, 0))
	return Rect2i(int(feet.x) - 200, int(head.y) - 30, 400, int(feet.y - head.y) + 60)

# --- real-input helpers ----------------------------------------------------------------------------

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(1)

func joy(btn: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = btn
		e.pressed = down
		Input.parse_input_event(e)
		await frames(1)

func action(name: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = name
		e.pressed = down
		Input.parse_input_event(e)
		await frames(1)

func click(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	await frames(2)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await frames(2)

func wait_for(cond: Callable, what: String, max_frames := 1500) -> bool:
	for i in max_frames:
		if cond.call(): return true
		await get_tree().process_frame
	check(false, "timeout waiting for " + what)
	return false

func line_ready() -> bool: return ui.waiting_advance and not ui.choices_visible and not ui.typing
func choices_ready() -> bool: return ui.choices_visible

# --- modes -----------------------------------------------------------------------------------------

## World-space AABB of every mesh under n.
func world_aabb(n: Node) -> AABB:
	var out := AABB()
	var have := false
	if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as Node3D).is_visible_in_tree():
		out = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).mesh.get_aabb()
		have = true
	for c in n.get_children():
		var sub := world_aabb(c)
		if sub.size == Vector3.ZERO:
			continue
		out = sub if not have else out.merge(sub)
		have = true
	return out

func report_framing() -> void:
	var cam: Camera3D = main.camera
	for id in main.actors:
		var a: CharacterActor = main.actors[id]
		var box := world_aabb(a)
		var feet := cam.unproject_position(Vector3(box.get_center().x, box.position.y, box.get_center().z))
		var head := cam.unproject_position(Vector3(box.get_center().x, box.end.y, box.get_center().z))
		var l := cam.unproject_position(Vector3(box.position.x, box.end.y, box.end.z))
		var r := cam.unproject_position(Vector3(box.end.x, box.end.y, box.end.z))
		print("FRAMING ", id, " feet_px=", feet.round(), " head_px=", head.round(), " x_px=", roundi(l.x), "..", roundi(r.x), " (dialogue box top y=742, portrait panel x>=1380)")
		check(feet.y < 742.0 and head.y > 0.0, "%s fits above the dialogue box" % id)
		check(absf(box.position.y) < 0.02, "%s feet on the floor (lowest point y=%.3f)" % [id, box.position.y])
		check(absf(box.size.y - float(a.def.get("target_height", 0))) < 0.08, "%s scaled to target height %.2f (measured %.2f)" % [id, float(a.def.get("target_height", 0)), box.size.y])

## Character vs character and character vs furniture: world AABBs must not overlap (floor-level rugs ignored).
func clip_check() -> void:
	var ids: Array = main.actors.keys()
	var boxes := {}
	for id in ids:
		boxes[id] = world_aabb(main.actors[id]).grow(-0.01)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var gap: float = maxf(boxes[ids[j]].position.x - boxes[ids[i]].end.x, boxes[ids[i]].position.x - boxes[ids[j]].end.x)
			check(not boxes[ids[i]].intersects(boxes[ids[j]]), "%s and %s do not overlap (x gap %.2f m)" % [ids[i], ids[j], gap])
	var room: Node = null
	for c in main.get_children():
		if String(c.name).begins_with("Room_"): room = c
	var hits := []
	var stack: Array = [room]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D:
			var b := world_aabb(n)
			if b.end.y < 0.06: continue   # floor, rugs
			for id in ids:
				if b.intersects(boxes[id]): hits.append("%s~%s@%s" % [id, n.get_class(), b.get_center().snapped(Vector3.ONE * 0.01)])
	check(hits.is_empty(), "no character overlaps any furniture (%d hits) %s" % [hits.size(), hits])

## Pixels the actor covers (shot with / without it): fraction that is near-black or near-white.
func texture_check(id: String, with_img: Image) -> void:
	var a: CharacterActor = main.actors[id]
	a.visible = false
	var without := await shot("tmp_without")
	a.visible = true
	DirAccess.remove_absolute("%s/%s_tmp_without.png" % [out_dir, prefix])
	var covered := 0
	var extreme := 0
	for y in range(0, with_img.get_height(), 2):
		for x in range(0, with_img.get_width(), 2):
			var c := with_img.get_pixel(x, y)
			var d := without.get_pixel(x, y)
			if absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b) < 0.06: continue
			covered += 1
			if c.get_luminance() < 0.03 or c.get_luminance() > 0.97: extreme += 1
	var frac := float(extreme) / maxf(covered, 1)
	print("TEXTURE %s covered_px=%d near_black_or_white=%d (%.2f%%)" % [id, covered * 4, extreme * 4, frac * 100.0])
	check(covered > 2000 and frac < 0.02, "%s texture reads (no black / white / missing areas)" % id)

func look() -> void:
	var def := GameState.character(cast_id)
	var actor: CharacterActor = main.actors[cast_id]
	for other in main.actors:   # only the character under test moves, so the motion numbers are its own
		if other != cast_id: main.actors[other].set_process(false)
	ui.show_line(def.display_name, "Mind the third step. It bites.", "neutral", def.portraits.neutral, def.display_name)
	await frames(90)
	report_framing()
	var r := actor_rect(cast_id)
	var img0 := await shot("01_room_idle_f0")
	await texture_check(cast_id, img0)
	await frames(27)   # ~0.45 s: about a quarter breath cycle
	var img1 := await shot("02_room_idle_f1")
	await frames(27)
	var img2 := await shot("03_room_idle_f2")
	var d01 := crop_diff(img0, img1, r)
	var d12 := crop_diff(img1, img2, r)
	print("MOTION idle crop diff f0-f1=%.4f f1-f2=%.4f (procedural=%s anim=%s)" % [d01, d12, actor.procedural, actor.report.animation])
	check(d01 > 0.0005 and d12 > 0.0005, "idle animation changes the pixels between frames")
	# state selection
	for st in ["talk", "walk"]:
		check(actor.has_state(st), "%s selectable" % st)
	actor.play("talk")
	await frames(40)
	var t0 := await shot("04_state_talk_f0")
	await frames(9)
	var t1 := await shot("05_state_talk_f1")
	check(crop_diff(t0, t1, r) > 0.0005, "talk state moves")
	actor.play("walk")
	await frames(40)
	var w0 := await shot("06_state_walk_f0")
	await frames(9)
	var w1 := await shot("07_state_walk_f1")
	check(crop_diff(w0, w1, r) > 0.0005, "walk state moves")
	actor.play("idle")
	await frames(30)
	var box := world_aabb(actor)
	check(absf(box.position.y) < 0.03 and absf(box.size.y - float(def.target_height)) < 0.12, "back to idle: no lasting distortion (h=%.2f, low=%.3f)" % [box.size.y, box.position.y])

## The data node whose choices are on screen right now.
func current_choice_node(nodes: Dictionary) -> Dictionary:
	var shown := ui.choice_button(0).text
	for k in nodes:
		var n: Dictionary = nodes[k]
		if n.has("choices") and shown.ends_with(String(n.choices[0].text)):
			return n
	return {}

func convo() -> void:
	var id := cast_id
	var def := GameState.character(id)
	var nodes: Dictionary = def.conversation.nodes
	var conv: Conversation = main.conversation
	var loved: String = def.loved_tag
	var done := [false]
	conv.finished.connect(func(): done[0] = true)
	conv.run(id)
	check(GameState.bonds[id] == 0, "starts at bond 0 (%s)" % GameState.tier_label(id))

	# greeting: let the typewriter run, then check it is partially typed at some point
	await wait_for(func(): return ui.typing, "typewriter to start")
	await frames(1)
	var total: int = ui._text.get_total_character_count()
	check(ui.typing and ui._text.visible_characters >= 0 and ui._text.visible_characters < total, "typewriter is revealing text (%d of %d chars after 1 frame)" % [ui._text.visible_characters, total])
	await wait_for(line_ready, "greeting typed")
	await shot("convo_01_greeting_line")
	var advances := 0
	var tagged := 0
	var shots := {}
	var tier_seen := false
	while not done[0]:
		await wait_for(func(): return done[0] or line_ready() or choices_ready(), "next line or choice")
		if done[0]: break
		if choices_ready():
			await frames(20)
			var n := current_choice_node(nodes)
			var cs: Array = n.get("choices", [])
			var loved_i := -1
			for i in cs.size():
				if String(cs[i].get("tag", "")) == loved: loved_i = i
			if cs.size() > 0 and cs[0].has("tag") and tagged == 0:
				tagged += 1
				await shot("convo_03_q1_choices_no_heart")
				check(_heart_count() == 0, "no heart marker on choices before discovering the loved tag")
				check(loved_i >= 0, "first choice offers the loved tag '%s' (choice %d)" % [loved, loved_i + 1])
				var kb := ui.choice_button(loved_i)
				check(kb.text.begins_with("%d." % (loved_i + 1)), "button %d is the %s choice" % [loved_i + 1, loved])
				var before: int = GameState.bonds[id]
				await click(kb.global_position + kb.size * 0.5)          # MOUSE
				await wait_for(func(): return ui.typing or line_ready(), "outcome line")
				check(GameState.bonds[id] == before + 2, "loved-tag choice gave +2 (bond=%d)" % GameState.bonds[id])
				check(GameState.is_loved_known(id, loved), "loved tag revealed")
				await wait_for(line_ready, "outcome typed")
				await shot("convo_04_loved_outcome")
				await key(KEY_SPACE)
				await wait_for(line_ready, "loved reaction")
				await frames(10)
				await shot("convo_05_loved_reaction_talking")
				check(main.actors[id].state == "talk", "speaker is in the talk state while speaking")
				await key(KEY_SPACE)
			elif cs.size() > 0 and cs[0].has("tag"):
				tagged += 1
				await shot("convo_06_q2_choices_with_heart")
				var hearts := _heart_count()
				check(hearts == (1 if loved_i >= 0 else 0), "heart markers on the choices now: %d (loved option offered: %s)" % [hearts, loved_i >= 0])
				if loved_i >= 0:
					check(ui.choice_button(loved_i).get_child_count() == 1, "heart is on the %s choice" % loved)
				var pick := 0 if loved_i != 0 else 1
				var before: int = GameState.bonds[id]
				await key(KEY_1 + pick)                                   # NUMBER KEY
				await wait_for(line_ready, "q2 outcome")
				check(GameState.bonds[id] == before + 1, "non-loved choice gave +1 (bond=%d)" % GameState.bonds[id])
				await key(KEY_SPACE)
			else:
				await action("ui_down")                                   # D-PAD + JOYPAD A -> 2nd option
				await frames(2)
				await shot("convo_08_ask_focus_dpad")
				await joy(JOY_BUTTON_A)
				await wait_for(line_ready, "line after plain choice")
				await shot("convo_09_goodbye")
				await key(KEY_SPACE)
			continue
		# a plain line: shoot the special ones, then advance with a rotating input method
		if ui._text.get_parsed_text().contains("Bond deepened"):
			tier_seen = true
			await shot("convo_07_tier_up")
			check(GameState.tier_label(id) != def.tier_labels[0], "tier label changed to '%s'" % GameState.tier_label(id))
		elif advances == 0:
			await shot("convo_02_narration")
		match advances % 3:
			0: await key(KEY_SPACE)
			1: await action("ui_accept")                                 # what Enter / controller A map to
			2: await key(KEY_ENTER)
		advances += 1
	check(tier_seen, "a tier-up happened during the conversation")
	check(done[0], "conversation ran end to end")
	print("BOND ", id, " = ", GameState.bonds[id], " tier=", GameState.tier_label(id), " seen=", GameState.seen[id])
	await frames(5)
	await shot("convo_10_after_hud")

## Two-character scene conversation: the speaker alternates, only the speaker is in the talk state,
## a tagged choice changes the bond of the character who asked it.
func exchange() -> void:
	var conv: Conversation = main.conversation
	var cdef: Dictionary = conv.scene_conversations.get(conv_id, {})
	check(not cdef.is_empty(), "scene conversation '%s' exists" % conv_id)
	report_framing()
	clip_check()
	var done := [false]
	conv.finished.connect(func(): done[0] = true)
	var bonds_before: Dictionary = GameState.bonds.duplicate()
	conv.run(conv_id)
	var speakers := []
	var shot_for := {}
	var picked := false
	var asker := ""
	var n_shot := 1
	while not done[0]:
		await wait_for(func(): return done[0] or line_ready() or choices_ready(), "next line or choice")
		if done[0]: break
		await frames(12)
		if choices_ready():
			var cn := current_choice_node(cdef.nodes)
			asker = String(cn.get("speaker", cdef.get("owner", "")))
			n_shot += 1
			await shot("exchange_%02d_choice" % n_shot)
			var b := ui.choice_button(0)
			await click(b.global_position + b.size * 0.5)
			picked = true
			continue
		var who := conv.current_speaker
		var name_shown: String = ui._name.text if ui._name_box.visible else ""
		if who != "":
			speakers.append(who)
			var others_idle := true
			for o in main.actors:
				if o != who and main.actors[o].state != "idle": others_idle = false
			check(main.actors[who].state == "talk" and others_idle, "line by %s: speaker talks, the other idles (name box '%s')" % [who, name_shown])
			check(name_shown == String(GameState.character(who).display_name), "name box matches the speaker")
			if not shot_for.has(who):
				shot_for[who] = true
				n_shot += 1
				await shot("exchange_%02d_%s_speaks" % [n_shot, who])
		await key(KEY_SPACE)
	var switches := 0
	for i in range(1, speakers.size()):
		if speakers[i] != speakers[i - 1]: switches += 1
	print("SPEAKERS ", speakers)
	check(shot_for.size() >= 2 and switches >= 4, "two characters take turns (%d speakers, %d switches)" % [shot_for.size(), switches])
	check(picked, "the exchange offered a choice and it was picked (mouse)")
	var changed := []
	for id in GameState.bonds:
		if GameState.bonds[id] != bonds_before.get(id, 0): changed.append("%s %d->%d" % [id, bonds_before.get(id, 0), GameState.bonds[id]])
	print("BOND CHANGES ", changed)
	check(changed.size() == 1 and changed[0].begins_with(asker + " "), "the choice changed only the asker's (%s) bond" % asker)
	check(done[0], "exchange ran end to end")
	await frames(5)
	n_shot += 1
	await shot("exchange_%02d_after_hud" % n_shot)

func hud() -> void:
	var ids: Array = main.actors.keys()
	var top: int = int(GameState.bond_rules().tier_thresholds[-1])
	var first: String = ids[0]
	while GameState.bonds[first] < top:   # loved tag (+2) up to the top tier
		GameState.apply_choice(first, String(GameState.character(first).loved_tag))
	if ids.size() > 1:
		for i in 4:                       # +1 x4: just past the first tier-up
			GameState.apply_choice(ids[1], "")
	await frames(20)
	for id in ids:
		var row: Dictionary = main.hud._rows[id]
		print("HUD %s bond=%d tier=%s bar=%d/%d text='%s'" % [id, GameState.bonds[id], row.tier.text, row.bar.value, row.bar.max_value, row.progress.text])
	var r0: Dictionary = main.hud._rows[first]
	check(r0.bar.value == r0.bar.max_value and r0.progress.text.contains("complete") and r0.fill.bg_color == BondHUD.FILL_MAX, "top tier: bar full, gold, says complete")
	if ids.size() > 1:
		var r1: Dictionary = main.hud._rows[ids[1]]
		check(r1.bar.value > 0 and r1.progress.text.begins_with("%d / " % GameState.bonds[ids[1]]), "mid tier: bar shows progress past the first notch, readout names the next tier")
	await shot("hud_states")

func _heart_count() -> int:
	var n := 0
	for i in 4:
		var b := ui.choice_button(i)
		if b == null: break
		for c in b.get_children():
			if c is HeartIcon: n += 1
	return n

func inputtest() -> void:
	var got := [-1]
	ui.choice_picked.connect(func(i): got[0] = i)
	for method in ["space", "enter", "joyA", "mouse"]:
		got[0] = -1
		ui.show_choices([{"text": "a"}, {"text": "b"}])
		await frames(5)
		await action("ui_down")
		await frames(3)
		match method:
			"space": await key(KEY_SPACE)
			"enter": await key(KEY_ENTER)
			"joyA": await joy(JOY_BUTTON_A)
			"mouse":
				var b := ui.choice_button(1)
				await click(b.global_position + b.size * 0.5)
		await frames(4)
		var ok: bool = got[0] == 1
		check(ok, "input method '%s' picks the focused choice (got %d)" % [method, got[0]])
		ui._clear_choices()

## Phase-0 check: a character whose model_path is missing gets the primitive stand-in and still idles.
func standin() -> void:
	var def := GameState.character(cast_id).duplicate(true)
	def.id = "standin_test"
	def.model_path = "res://assets/characters/does_not_exist.glb"
	var me: Node3D = main.actors[cast_id]
	for other in main.actors:          # only the character under test and its stand-in are shown
		main.actors[other].visible = other == cast_id
	def.position = [me.position.x + 1.8, 0, me.position.z]
	var a := CharacterActor.new()
	main.add_child(a)
	a.setup(def)
	check(a.is_standin, "missing model_path falls back to the primitive stand-in")
	check(absf(a.report.height - float(def.target_height)) < 0.05, "stand-in is auto-fitted to target height (%.2f)" % a.report.height)
	await frames(60)
	await shot("00_standin_fallback")
