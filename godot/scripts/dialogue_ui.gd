class_name DialogueUI
extends CanvasLayer
## Bottom dialogue box (speaker, typewriter text, 2-3 choices) + a large expression-portrait slot on the right.
## Input: mouse click, number keys 1-3, Space / Enter / controller A (ui_accept), d-pad / stick to move between choices.
## Meshy faces are painted into the texture, so expressions are 2D portraits (data: characters[id].portraits).

signal line_typed            # typewriter finished (or was skipped)
signal advanced              # player continued past a finished line (only when there are no choices)
signal choice_picked(index: int)

const CHARS_PER_SEC := 60.0
const PARCHMENT := Color("f1e4c8")
const INK := Color("2e2118")
const PLUM := Color("3a2a46")
const GOLD := Color("d9a441")

var typing := false
var waiting_advance := false
var choices_visible := false
var current_expression := "neutral"

var _text: RichTextLabel
var _name: Label
var _name_box: PanelContainer
var _choices: VBoxContainer
var _hint: Label
var _panel: PanelContainer
var _portrait_root: Control
var _portrait_color: ColorRect
var _portrait_tex: TextureRect
var _portrait_label: Label
var _portrait_who: Label
var _buttons: Array[Button] = []
var _accum := 0.0


func _ready() -> void:
	layer = 10
	_build()
	clear_all()


func _style(bg: Color, border: Color, radius := 14, bw := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# portrait slot (right side, above the box)
	_portrait_root = Control.new()
	_portrait_root.position = Vector2(1380, 60)
	_portrait_root.size = Vector2(480, 640)
	_portrait_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_portrait_root)
	var frame := PanelContainer.new()
	frame.size = Vector2(480, 640)
	frame.add_theme_stylebox_override("panel", _style(Color("1d1424"), GOLD, 18, 6))
	_portrait_root.add_child(frame)
	_portrait_color = ColorRect.new()
	_portrait_color.position = Vector2(14, 14)
	_portrait_color.size = Vector2(452, 612)
	_portrait_color.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_root.add_child(_portrait_color)
	_portrait_tex = TextureRect.new()
	_portrait_tex.position = _portrait_color.position
	_portrait_tex.size = _portrait_color.size
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_root.add_child(_portrait_tex)
	_portrait_label = Label.new()
	_portrait_label.position = _portrait_color.position
	_portrait_label.size = _portrait_color.size
	_portrait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_label.add_theme_font_size_override("font_size", 64)
	_portrait_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	_portrait_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	_portrait_label.add_theme_constant_override("outline_size", 8)
	_portrait_root.add_child(_portrait_label)
	_portrait_who = Label.new()
	_portrait_who.position = Vector2(14, 552)
	_portrait_who.size = Vector2(452, 56)
	_portrait_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_who.add_theme_font_size_override("font_size", 28)
	_portrait_who.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	_portrait_who.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_portrait_who.add_theme_constant_override("outline_size", 6)
	_portrait_root.add_child(_portrait_who)

	# dialogue box
	_panel = PanelContainer.new()
	_panel.position = Vector2(60, 742)
	_panel.size = Vector2(1800, 300)
	_panel.add_theme_stylebox_override("panel", _style(PARCHMENT, Color("6b4f3a")))
	_panel.gui_input.connect(_on_panel_input)
	root.add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel.add_child(vb)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = false
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(0, 96)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_size_override("normal_font_size", 32)
	_text.add_theme_font_size_override("italics_font_size", 32)
	_text.add_theme_color_override("default_color", INK)
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 8)
	vb.add_child(_choices)

	# speaker name tab sits on the top-left edge of the box
	_name_box = PanelContainer.new()
	_name_box.position = Vector2(100, 682)
	var tab := _style(PLUM, GOLD, 12, 4)
	tab.content_margin_top = 4
	tab.content_margin_bottom = 4
	_name_box.add_theme_stylebox_override("panel", tab)
	root.add_child(_name_box)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 32)
	_name.add_theme_color_override("font_color", Color("fbeccb"))
	_name_box.add_child(_name)

	_hint = Label.new()
	_hint.text = "Space / Enter / click"
	_hint.position = Vector2(1560, 1000)
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", Color("6b4f3a"))
	root.add_child(_hint)


func clear_all() -> void:
	_portrait_root.visible = false
	_text.text = ""
	_name_box.visible = false
	_hint.visible = false
	_clear_choices()
	typing = false
	waiting_advance = false


func _clear_choices() -> void:
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	choices_visible = false


# --- showing things ------------------------------------------------------------------------------------

## speaker "" = narration (italic, no name tab). portrait = {"label","color","texture"} for the expression (may be empty).
func show_line(speaker: String, text: String, expression := "neutral", portrait := {}, portrait_name := "") -> void:
	_clear_choices()
	waiting_advance = false
	_hint.visible = false
	_name_box.visible = speaker != ""
	_name.text = speaker
	if speaker == "":
		_text.text = "[i]%s[/i]" % text
	else:
		_text.text = text
	_text.visible_characters = 0
	_accum = 0.0
	typing = true
	if speaker != "" or not portrait.is_empty():
		set_portrait(expression, portrait, portrait_name)


func set_portrait(expression: String, portrait: Dictionary, who := "") -> void:
	current_expression = expression
	_portrait_root.visible = not portrait.is_empty()
	if portrait.is_empty():
		return
	_portrait_color.color = Color.from_string(String(portrait.get("color", "#6b5b7b")), Color("6b5b7b"))
	_portrait_label.text = String(portrait.get("label", expression)).to_upper()
	_portrait_who.text = who
	var tex_path := String(portrait.get("texture", ""))
	_portrait_tex.texture = load(tex_path) as Texture2D if tex_path != "" and ResourceLoader.exists(tex_path) else null
	_portrait_label.visible = _portrait_tex.texture == null
	_portrait_root.modulate.a = 0.0
	create_tween().tween_property(_portrait_root, "modulate:a", 1.0, 0.18)


## choices: Array of {"text": String, "heart": bool}.  Emits choice_picked(index).
func show_choices(choices: Array) -> void:
	_clear_choices()
	_hint.visible = false
	waiting_advance = false
	for i in choices.size():
		var c: Dictionary = choices[i]
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, c.text]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 52)
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size", 29)
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_focus_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)
		b.add_theme_stylebox_override("normal", _btn_style(Color("e4d1aa"), Color("b99a68")))
		b.add_theme_stylebox_override("hover", _btn_style(Color("f6dc9a"), GOLD))
		b.add_theme_stylebox_override("focus", _btn_style(Color("f6dc9a"), GOLD))
		b.add_theme_stylebox_override("pressed", _btn_style(Color("ecc86e"), GOLD))
		if c.get("heart", false):
			var h := HeartIcon.new(34.0)
			h.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
			h.position = Vector2(-60, 0)
			h.anchor_left = 1.0
			h.anchor_right = 1.0
			h.anchor_top = 0.5
			h.anchor_bottom = 0.5
			h.offset_left = -56.0
			h.offset_right = -22.0
			h.offset_top = -17.0
			h.offset_bottom = 17.0
			b.add_child(h)
		b.pressed.connect(_on_choice.bind(i))
		b.mouse_entered.connect(b.grab_focus)
		_choices.add_child(b)
		_buttons.append(b)
	choices_visible = true
	if _buttons.size() > 0:
		_buttons[0].grab_focus.call_deferred()


func choice_button(i: int) -> Button:
	return _buttons[i] if i < _buttons.size() else null


func _btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	s.content_margin_left = 20
	s.content_margin_right = 70
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


# --- input & typewriter --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if typing:
		_accum += delta * CHARS_PER_SEC
		var total := _text.get_total_character_count()
		_text.visible_characters = mini(int(_accum), total)
		if _text.visible_characters >= total:
			_finish_typing()
	elif waiting_advance:
		_hint.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 260.0)


func _finish_typing() -> void:
	typing = false
	_text.visible_characters = -1
	waiting_advance = true
	_hint.visible = true
	line_typed.emit()


## Used by the runner after a line that has choices: no "continue" hint, no advance.
func suppress_advance() -> void:
	waiting_advance = false
	_hint.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and choices_visible:
		var idx := -1
		match event.keycode:
			KEY_1, KEY_KP_1: idx = 0
			KEY_2, KEY_KP_2: idx = 1
			KEY_3, KEY_KP_3: idx = 2
			KEY_4, KEY_KP_4: idx = 3
		if idx >= 0 and idx < _buttons.size():
			get_viewport().set_input_as_handled()
			_on_choice(idx)
			return
	if event.is_action_pressed("ui_accept") and not (event is InputEventKey and event.echo):
		if _continue():
			get_viewport().set_input_as_handled()


func _on_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_continue()


## Skip the typewriter, or advance a finished line. Returns true if it did something.
func _continue() -> bool:
	if typing:
		_text.visible_characters = -1
		_accum = 1.0e9
		_finish_typing_now()
		return true
	if waiting_advance and not choices_visible:
		waiting_advance = false
		_hint.visible = false
		advanced.emit()
		return true
	return false


func _finish_typing_now() -> void:
	if typing:
		_finish_typing()


func show_continue_hint(on: bool) -> void:
	_hint.visible = on


func _on_choice(i: int) -> void:
	if not choices_visible:
		return
	choices_visible = false
	for b in _buttons:
		b.disabled = true
	choice_picked.emit(i)
