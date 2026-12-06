extends Node
## Screenshot / verification harness (development tool). Run (see README):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver opengl3 -- --capture=/abs/out/dir --mode=look
## Modes:  look   -> framing report + several idle frames + motion measurement + idle/talk/walk states
##         convo  -> plays the conversation end to end through REAL input events (mouse click, number key,
##                   Space / d-pad / joypad A), shooting key moments and printing CHECK lines.
var main: Node
var args: PackedStringArray = []
var out_dir := ""
var mode := "look"
var cast_id := "groundskeeper"
var ui: DialogueUI
var failures := 0

func _ready() -> void:
	for a in args:
		if a.begins_with("--capture="): out_dir = a.substr(10)
		if a.begins_with("--mode="): mode = a.substr(7)
		if a.begins_with("--cast="): cast_id = a.substr(7)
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
	img.save_png("%s/%s_%s.png" % [out_dir, cast_id, name])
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

func report_framing() -> void:
	var cam: Camera3D = main.camera
	for id in main.actors:
		var a: Node3D = main.actors[id]
		var h: float = a.report.get("height", 1.8)
		var feet := cam.unproject_position(a.global_position)
		var head := cam.unproject_position(a.global_position + Vector3(0, h, 0))
		print("FRAMING ", id, " feet_px=", feet.round(), " head_px=", head.round(), " (dialogue box top is y=742)")
		check(feet.y < 742.0 and head.y > 0.0, "%s fits above the dialogue box" % id)

func look() -> void:
	var def := GameState.character(cast_id)
	var actor: CharacterActor = main.actors[cast_id]
	ui.show_line(def.display_name, "Mind the third step. It bites.", "neutral", def.portraits.neutral, def.display_name)
	await frames(90)
	report_framing()
	var r := actor_rect(cast_id)
	var img0 := await shot("01_room_idle_f0")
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

func convo() -> void:
	var id := cast_id
	var def := GameState.character(id)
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
	await key(KEY_SPACE)                                 # advance via keyboard (Space)
	await wait_for(line_ready, "narration line")
	await shot("convo_02_narration")
	await action("ui_accept")                            # advance via the ui_accept action (what Enter / controller A map to)
	await wait_for(line_ready, "intro line")
	await key(KEY_ENTER)
	await wait_for(choices_ready, "choice 1")
	await shot("convo_03_q1_choices_no_heart")
	var markers_before := _heart_count()
	check(markers_before == 0, "no heart marker on choices before discovering the loved tag")
	# pick the loved choice (kindness, index 1) with a MOUSE CLICK
	var kb := ui.choice_button(1)
	check(kb.text.contains("quietly tell it") and kb.text.begins_with("2."), "choice 2 is the kindness choice (loved tag '%s')" % loved)
	await click(kb.global_position + kb.size * 0.5)
	await wait_for(func(): return ui.typing or line_ready(), "outcome line")
	check(GameState.bonds[id] == 2, "loved-tag choice gave +2 (bond=%d)" % GameState.bonds[id])
	check(GameState.is_loved_known(id, loved), "loved tag revealed")
	await wait_for(line_ready, "outcome typed")
	await shot("convo_04_loved_outcome")
	await key(KEY_SPACE)
	await wait_for(line_ready, "loved reaction")
	await frames(10)
	await shot("convo_05_loved_reaction_talking")
	check(main.actors[id].state == "talk", "speaker is in the talk state while speaking")
	await key(KEY_SPACE)
	await wait_for(line_ready, "mid line")
	await key(KEY_SPACE)
	await wait_for(line_ready, "hoot")
	await key(KEY_SPACE)
	await wait_for(choices_ready, "choice 2")
	await frames(20)
	await shot("convo_06_q2_choices_with_heart")
	var hearts := _heart_count()
	check(hearts == 1, "exactly one heart marker on the choices now (found %d)" % hearts)
	check(ui.choice_button(1).get_child_count() == 1, "heart is on the kindness choice")
	# pick jokes (index 0, +1) with the NUMBER KEY
	await key(KEY_1)
	await wait_for(line_ready, "q2 outcome")
	check(GameState.bonds[id] == 3, "non-loved choice gave +1 (bond=%d)" % GameState.bonds[id])
	await key(KEY_SPACE)
	await wait_for(line_ready, "q2 reaction")
	await key(KEY_SPACE)
	await wait_for(line_ready, "tier-up line")
	await shot("convo_07_tier_up")
	check(GameState.tier_label(id) != def.tier_labels[0], "tier label changed to '%s'" % GameState.tier_label(id))
	await key(KEY_SPACE)
	await wait_for(choices_ready, "ask")
	# controller path: d-pad down to choice 2 ("Say goodnight") then joypad A
	await action("ui_down")
	await frames(2)
	await shot("convo_08_ask_focus_dpad")
	await joy(JOY_BUTTON_A)
	await wait_for(line_ready, "bye")
	await shot("convo_09_goodbye")
	await key(KEY_SPACE)
	await wait_for(func(): return done[0], "conversation end")
	check(done[0], "conversation ran end to end")
	print("BOND ", id, " = ", GameState.bonds[id], " tier=", GameState.tier_label(id), " seen=", GameState.seen[id])
	await frames(5)
	await shot("convo_10_after_hud")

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
	def.position = [0.9, 0, -0.6]
	var a := CharacterActor.new()
	main.add_child(a)
	a.setup(def)
	check(a.is_standin, "missing model_path falls back to the primitive stand-in")
	check(absf(a.report.height - float(def.target_height)) < 0.05, "stand-in is auto-fitted to target height (%.2f)" % a.report.height)
	main.actors[cast_id].position.x = -2.2
	await frames(60)
	await shot("00_standin_fallback")
