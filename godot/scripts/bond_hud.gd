class_name BondHUD
extends CanvasLayer
## Small bond HUD (top-left): one row per cast member: name, tier label, bond bar, and a heart + loved tag once discovered.

var _rows: Dictionary = {}   # id -> {bar, tier, heart, loved, delta}

func _ready() -> void:
	layer = 9
	var box := VBoxContainer.new()
	box.position = Vector2(36, 28)
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	box.name = "Rows"
	GameState.bond_changed.connect(_on_bond_changed)


func add_character(id: String) -> void:
	var def := GameState.character(id)
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.08, 0.16, 0.82)
	sb.border_color = Color("d9a441")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	pc.add_theme_stylebox_override("panel", sb)
	get_node("Rows").add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	var name_l := Label.new()
	name_l.text = String(def.get("display_name", id))
	name_l.add_theme_font_size_override("font_size", 28)
	name_l.add_theme_color_override("font_color", Color("fbeccb"))
	top.add_child(name_l)
	var tier := Label.new()
	tier.add_theme_font_size_override("font_size", 24)
	tier.add_theme_color_override("font_color", Color("d9a441"))
	top.add_child(tier)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(330, 16)
	bar.show_percentage = false
	bar.min_value = 0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("e0577a")
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.16)
	bg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	v.add_child(bar)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 8)
	v.add_child(low)
	var heart := HeartIcon.new(24.0)
	low.add_child(heart)
	var loved := Label.new()
	loved.add_theme_font_size_override("font_size", 22)
	loved.add_theme_color_override("font_color", Color("fbeccb"))
	low.add_child(loved)
	var delta := Label.new()
	delta.add_theme_font_size_override("font_size", 26)
	delta.add_theme_color_override("font_color", Color("ff9db5"))
	delta.modulate.a = 0.0
	low.add_child(delta)
	_rows[id] = {"bar": bar, "tier": tier, "heart": heart, "loved": loved, "delta": delta}
	refresh(id)


func refresh(id: String) -> void:
	if not _rows.has(id):
		return
	var r: Dictionary = _rows[id]
	var bond: int = GameState.bonds.get(id, 0)
	var nxt := GameState.next_threshold(id)
	var th: Array = GameState.bond_rules().tier_thresholds
	var t := GameState.tier_of(bond)
	var lo: int = 0 if t == 0 else int(th[t - 1])
	var hi: int = nxt if nxt > 0 else maxi(bond, lo + 1)
	r.bar.min_value = lo
	r.bar.max_value = hi
	r.bar.value = bond
	r.tier.text = GameState.tier_label(id)
	var loved_tag: String = GameState.character(id).get("loved_tag", "")
	var known := GameState.is_loved_known(id, loved_tag)
	r.heart.dim = not known
	r.heart.queue_redraw()
	r.loved.text = ("loves %s" % loved_tag) if known else "loves ???"
	r.loved.modulate.a = 1.0 if known else 0.6


func _on_bond_changed(id: String, old_bond: int, new_bond: int, _loved: bool, _tier_up: bool) -> void:
	refresh(id)
	if not _rows.has(id):
		return
	var d: Label = _rows[id].delta
	d.text = "+%d" % (new_bond - old_bond)
	d.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(d, "modulate:a", 0.0, 0.8)
