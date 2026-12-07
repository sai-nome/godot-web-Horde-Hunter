extends CanvasLayer
signal upgrade_selected(id: String)
signal retry_requested
signal pause_requested
signal resume_requested
signal title_requested
signal countdown_finished
signal settings_opened
signal pause_shown
signal upgrade_transition_finished
signal character_selection_requested
signal character_selected(index: int)
signal no_cooldown_toggled(enabled: bool)
signal map_selection_requested
signal map_selected(index: int)
var settings: Node
var menu_state := ""
var settings_origin := "pause"
var countdown_remaining := 0.0
var countdown_label: Label
var impact_edges: Array[ColorRect] = []
var impact_tween: Tween
var upgrade_tween: Tween
var combo_tween: Tween
var combo_banner: PanelContainer
var combo_label: Label
var combo_burst: Control
var unlock_celebration: Control
var unlock_tween: Tween
var result_data: Array = []
var left_label: Label
var right_label: Label
var cooldown_label: Label
var cooldown_bar: ProgressBar
var cooldown_status: Label
var time_label: Label
var rush_label: Label
var upgrades_container: Control
var upgrades_signature := ""
var hp_bar: ProgressBar
var exp_bar: ProgressBar
var overlay: ColorRect
var dialog: VBoxContainer
var gameplay_root: Control
var title_background: Control
var guide_page := 0
const GUIDE_PAGE_COUNT := 7
const SKILL_RANK_COLORS := [Color("f16d73"), Color("f6a44e"), Color("72d988"), Color("68b6ff"), Color("ce8cff")]
const SKILL_UNRANKED_COLOR := Color("a5b9c9")
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	var ui_theme := Theme.new()
	ui_theme.default_font = load("res://assets/fonts/MPLUSRounded1c-Bold.ttf")
	root.theme = ui_theme
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	gameplay_root = Control.new()
	gameplay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gameplay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(gameplay_root)
	var left := VBoxContainer.new()
	left.position = Vector2(24, 18)
	left.custom_minimum_size = Vector2(300, 0)
	gameplay_root.add_child(left)
	left_label = make_label(left, 20)
	hp_bar = make_bar(left)
	exp_bar = make_bar(left)
	setup_health_bars()
	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.offset_left = -370
	right.offset_right = -24
	right.offset_top = 18
	gameplay_root.add_child(right)
	right_label = make_label(right, 20)
	right_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	upgrades_container = Control.new()
	upgrades_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameplay_root.add_child(upgrades_container)
	upgrades_container.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	time_label = make_label(gameplay_root, 22)
	time_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	time_label.offset_left = -180
	time_label.offset_right = 180
	time_label.offset_top = 18
	time_label.offset_bottom = 48
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rush_label = make_label(gameplay_root, 22)
	rush_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	rush_label.offset_left = -180
	rush_label.offset_right = 180
	rush_label.offset_top = 50
	rush_label.offset_bottom = 110
	rush_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rush_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.25))
	for preset in [Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE, Control.PRESET_LEFT_WIDE, Control.PRESET_RIGHT_WIDE]:
		var edge := ColorRect.new()
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edge.set_anchors_preset(preset)
		match preset:
			Control.PRESET_TOP_WIDE: edge.offset_bottom = 12
			Control.PRESET_BOTTOM_WIDE: edge.offset_top = -12
			Control.PRESET_LEFT_WIDE: edge.offset_right = 12
			Control.PRESET_RIGHT_WIDE: edge.offset_left = -12
		edge.color = Color(1.0, 0.7, 0.15, 0.0)
		gameplay_root.add_child(edge)
		impact_edges.append(edge)
	cooldown_label = make_label(gameplay_root, 22)
	cooldown_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cooldown_label.offset_left = -220
	cooldown_label.offset_right = 220
	cooldown_label.offset_top = -58
	cooldown_label.offset_bottom = -18
	cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cooldown_panel := VBoxContainer.new()
	cooldown_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cooldown_panel.offset_left = -224
	cooldown_panel.offset_right = -24
	cooldown_panel.offset_top = -70
	cooldown_panel.offset_bottom = -20
	cooldown_panel.add_theme_constant_override("separation", 4)
	gameplay_root.add_child(cooldown_panel)
	cooldown_status = make_label(cooldown_panel, 16)
	cooldown_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cooldown_bar = ProgressBar.new()
	cooldown_bar.custom_minimum_size = Vector2(200, 14)
	cooldown_bar.max_value = 1.0
	cooldown_bar.show_percentage = false
	var bar_background := StyleBoxFlat.new()
	bar_background.bg_color = Color(0.03, 0.08, 0.12, 0.9)
	bar_background.set_corner_radius_all(3)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.24, 0.85, 1.0)
	bar_fill.set_corner_radius_all(3)
	cooldown_bar.add_theme_stylebox_override("background", bar_background)
	cooldown_bar.add_theme_stylebox_override("fill", bar_fill)
	cooldown_panel.add_child(cooldown_bar)
	overlay = ColorRect.new()
	overlay.color = Color(0.01, 0.02, 0.04, 0.88)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	root.add_child(overlay)
	title_background = preload("res://scripts/title_background.gd").new()
	title_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_background.visible = false
	overlay.add_child(title_background)
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margins.add_theme_constant_override(side, 16)
	overlay.add_child(margins)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margins.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	dialog = VBoxContainer.new()
	dialog.custom_minimum_size = Vector2(400, 0)
	dialog.add_theme_constant_override("separation", 14)
	center.add_child(dialog)
	combo_burst = preload("res://scripts/combo_burst.gd").new()
	combo_burst.name = "ComboBurst"
	combo_burst.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	combo_burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_burst.visible = false
	root.add_child(combo_burst)
	combo_banner = PanelContainer.new()
	combo_banner.name = "ComboBanner"
	combo_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	combo_banner.offset_left = -250
	combo_banner.offset_right = 250
	combo_banner.offset_top = 28
	combo_banner.offset_bottom = 114
	var banner_style := StyleBoxFlat.new()
	banner_style.bg_color = Color(0.10, 0.055, 0.015, 0.96)
	banner_style.border_color = Color("ffe375")
	banner_style.set_border_width_all(3)
	banner_style.set_corner_radius_all(10)
	banner_style.set_content_margin_all(10)
	combo_banner.add_theme_stylebox_override("panel", banner_style)
	root.add_child(combo_banner)
	combo_label = make_label(combo_banner, 22)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	combo_label.add_theme_color_override("font_color", Color("ffe375"))
	combo_banner.visible = false
func _process(delta: float) -> void:
	if menu_state == "countdown":
		countdown_remaining = maxf(0.0, countdown_remaining - delta)
		countdown_label.text = str(maxi(1, ceili(countdown_remaining)))
		if countdown_remaining <= 0.0:
			menu_state = ""
			countdown_finished.emit()
func show_combo_unlock() -> void:
	clear_combo_unlock()
	combo_label.text = tr("combo_skill_unlocked") + "\n" + tr("convergence")
	combo_banner.visible = true
	combo_banner.modulate.a = 0.0
	combo_banner.pivot_offset = Vector2(250, 43)
	combo_banner.scale = Vector2(0.82, 0.82)
	combo_burst.progress = 0.0
	combo_burst.visible = true
	combo_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	combo_tween.set_parallel(true)
	combo_tween.tween_property(combo_banner, "modulate:a", 1.0, 0.16)
	combo_tween.tween_property(combo_banner, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	combo_tween.tween_property(combo_burst, "progress", 1.0, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	combo_tween.chain().tween_interval(1.3)
	combo_tween.chain().tween_property(combo_banner, "modulate:a", 0.0, 0.4)
	combo_tween.chain().tween_callback(func(): combo_banner.visible = false; combo_burst.visible = false)
func clear_combo_unlock() -> void:
	if combo_tween and combo_tween.is_valid():
		combo_tween.kill()
	combo_tween = null
	combo_banner.visible = false
	combo_burst.visible = false

func show_impact(kills: int) -> void:
	if kills < 50:
		return
	if impact_tween and impact_tween.is_valid():
		impact_tween.kill()
	impact_tween = create_tween().set_parallel(true)
	var alpha := (0.1 if kills < 100 else (0.16 if kills < 150 else 0.22)) * (0.5 if settings.intensity == 0 else (1.2 if settings.intensity == 2 else 1.0))
	for edge in impact_edges:
		edge.color = Color(1.0, 0.55 if kills >= 150 else 0.78, 0.16, alpha)
		impact_tween.tween_property(edge, "color:a", 0.0, 0.35)
func make_label(parent: Node, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label
func make_bar(parent: Node) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(300, 16)
	bar.show_percentage = false
	parent.add_child(bar)
	return bar
func update_upgrades(progress: RefCounted) -> void:
	var signature := str([progress.ranks, progress.special_ranks, progress.convergence_unlocked, TranslationServer.get_locale(), gameplay_root.size.x])
	if signature == upgrades_signature:
		return
	upgrades_signature = signature
	for child in upgrades_container.get_children():
		child.free()
	var entries: Array = []
	for id in progress.ranks:
		var rank: int = progress.ranks[id]
		if rank > 0:
			entries.append({"id": id, "text": "%s %d" % [tr(id), rank], "color": SKILL_RANK_COLORS[clampi(rank - 1, 0, 4)]})
	for id in progress.special_ranks:
		var rank: int = progress.special_ranks[id]
		if rank > 0:
			var color: Color = Color("ffe375") if progress.SPECIAL[id].has("map") else SKILL_RANK_COLORS[clampi(rank - 1, 0, 4)]
			entries.append({"id": id, "text": "%s %d" % [tr(id), rank], "color": color})
	if progress.convergence_unlocked:
		entries.append({"id": "convergence", "text": tr("convergence"), "color": Color("ffe375")})
	if entries.is_empty():
		return
	var available := maxf(1.0, minf(500.0, gameplay_root.size.x - 48.0))
	var header := make_label(upgrades_container, 15)
	header.text = tr("upgrades")
	header.size = header.get_combined_minimum_size()
	var labels: Array[Label] = []
	var row_height := 0.0
	for entry in entries:
		var label := make_label(upgrades_container, 15)
		label.name = "Skill_" + str(entry.id)
		label.text = entry.text
		label.add_theme_color_override("font_color", entry.color)
		label.size = label.get_combined_minimum_size()
		if label.size.x > available:
			label.add_theme_font_size_override("font_size", maxi(1, floori(15.0 * available / label.size.x)))
			label.size = label.get_combined_minimum_size()
		row_height = maxf(row_height, label.size.y + 4.0)
		labels.append(label)
	var x := 0.0
	var y := header.size.y + 4.0
	for label in labels:
		if x > 0.0 and x + label.size.x > available:
			x = 0.0
			y += row_height
		label.position = Vector2(x, y)
		x += label.size.x + 14.0
	var height := y + row_height
	upgrades_container.offset_left = 24.0
	upgrades_container.offset_right = 24.0 + available
	upgrades_container.offset_top = -20.0 - height
	upgrades_container.offset_bottom = -20.0

func setup_health_bars() -> void:
	for pair in [[hp_bar, Color("ef5750")], [exp_bar, Color("30c7f0")]]:
		var bar: ProgressBar = pair[0]
		var background := StyleBoxFlat.new()
		background.bg_color = Color("17263c")
		background.border_color = Color("091322")
		background.set_border_width_all(2)
		background.set_corner_radius_all(4)
		var fill := StyleBoxFlat.new()
		fill.bg_color = pair[1]
		fill.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("background", background)
		bar.add_theme_stylebox_override("fill", fill)
	left_label.add_theme_color_override("font_outline_color", Color("101f32"))
	left_label.add_theme_constant_override("outline_size", 3)
func update_state(player: Node, progress: RefCounted, score: RefCounted, count: int, maximum: int, cooldown: float, cooldown_duration: float, difficulty: RefCounted) -> void:
	left_label.text = "%s  %d / %d    %s  %d\n%s  %.1f / %.0f" % [tr("hp"), player.hp, player.max_hp, tr("level"), progress.level, tr("exp"), progress.experience, progress.required_exp()]
	hp_bar.max_value = player.max_hp
	hp_bar.value = player.hp
	exp_bar.max_value = progress.required_exp()
	exp_bar.value = progress.experience
	right_label.text = "%s  %d\n%s  %d / %d\n%s  %d\n%s  %d  ·  %s × %.1f" % [tr("score"), score.total_score, tr("enemies"), count, maximum, tr("max_kills"), score.max_kills, tr("last"), score.last_kills, tr("bonus"), score.last_multiplier]
	var remaining := ceili(maxf(0.0, 300.0 - difficulty.elapsed))
	time_label.text = "%02d:%02d   %s %d" % [remaining / 60, remaining % 60, tr("stage"), difficulty.stage_index + 1]
	var clock_rate: float = get_parent().idle_clock_rate()
	if clock_rate > 1.0:
		time_label.text += "  x%.1f" % clock_rate
	time_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.28) if remaining <= 30 else Color(0.88, 0.96, 1.0))
	rush_label.visible = difficulty.is_rush_active() or difficulty.is_final_rush()
	if difficulty.is_final_rush():
		rush_label.text = "%s\n%02d:%02d" % [tr("final_rush"), remaining / 60, remaining % 60]
	else:
		rush_label.text = tr("horde_rush") + "  %.1f s" % difficulty.rush_remaining()
	cooldown_label.text = "SPACE  ·  " + tr("guide_attack")
	cooldown_label.visible = difficulty.elapsed < 10.0
	cooldown_status.text = tr("ready") if cooldown <= 0.0 else "%.1f s" % cooldown
	if player.character_index == 4:
		cooldown_status.text += "  |  DODGE: %s" % ("READY" if player.dodge_cooldown <= 0.0 else "%.1fs" % player.dodge_cooldown)
	cooldown_bar.value = 1.0 - clampf(cooldown / maxf(cooldown_duration, 0.001), 0.0, 1.0)
	update_upgrades(progress)
func clear_dialog() -> void:
	if upgrade_tween and upgrade_tween.is_valid():
		upgrade_tween.kill()
	upgrade_tween = null
	title_background.visible = false
	for child in dialog.get_children():
		dialog.remove_child(child)
		child.queue_free()
func show_upgrade_transition(player: Node, progress: RefCounted) -> void:
	clear_dialog()
	menu_state = "upgrade_transition"
	overlay.visible = false
	var shown_level: int = progress.level - progress.pending_choices
	var needed := 10.0 + 5.0 * (shown_level - 1)
	exp_bar.max_value = needed
	exp_bar.value = 0.0
	left_label.text = "%s  %d / %d    %s  %d\n%s  %.1f / %.0f" % [tr("hp"), player.hp, player.max_hp, tr("level"), shown_level, tr("exp"), 0.0, needed]
	upgrade_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	upgrade_tween.tween_method(func(value: float):
		exp_bar.value = value
		left_label.text = "%s  %d / %d    %s  %d\n%s  %.1f / %.0f" % [tr("hp"), player.hp, player.max_hp, tr("level"), shown_level, tr("exp"), value, needed], 0.0, needed, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	upgrade_tween.tween_interval(0.15)
	upgrade_tween.tween_callback(func(): upgrade_transition_finished.emit())
func show_choices(ids: Array, progress: RefCounted) -> void:
	clear_dialog()
	menu_state = "choices"
	overlay.visible = true
	var title := make_label(dialog, 30)
	title.text = tr("level_up")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := make_label(dialog, 15)
	hint.text = tr("skill_color_hint") + "\n" + tr("skill_combo_hint")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cards := HBoxContainer.new()
	cards.name = "SkillCards"
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 14)
	dialog.add_child(cards)
	for id in ids:
		var button := Button.new()
		button.name = "Card_" + id
		button.custom_minimum_size = Vector2(230, 260)
		button.tooltip_text = tr(id + "_desc")
		var rank: int = 0
		var maximum := 5
		if id in progress.SPECIAL:
			var info: Dictionary = progress.SPECIAL[id]
			rank = progress.special_ranks[id]
			maximum = info.max
		elif id != "heal":
			rank = progress.ranks[id]
		var card_color: Color = SKILL_UNRANKED_COLOR if id == "heal" else (Color("ffe375") if id in progress.SPECIAL and progress.SPECIAL[id].has("map") else SKILL_RANK_COLORS[clampi(rank, 0, 4)])
		style_skill_card(button, card_color)
		cards.add_child(button)
		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			margin.add_theme_constant_override(side, 16)
		button.add_child(margin)
		var content := VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_theme_constant_override("separation", 12)
		margin.add_child(content)
		var category := make_label(content, 15)
		if id in progress.SPECIAL:
			category.text = "★ " + tr("stage_special" if progress.SPECIAL[id].has("map") else "special")
		elif id == "heal":
			category.text = tr("skill_healing")
		else:
			category.text = tr("skill_normal")
		category.add_theme_color_override("font_color", card_color)
		var name_label := make_label(content, 21)
		name_label.text = tr(id)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var rank_label := make_label(content, 17)
		rank_label.text = tr("unlimited") if id == "heal" else "Lv.%d → Lv.%d / %d" % [rank, rank + 1, maximum]
		rank_label.add_theme_color_override("font_color", card_color)
		var description := make_label(content, 16)
		description.text = tr(id + "_desc")
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var values := make_label(content, 15)
		values.text = skill_values(id, rank)
		values.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		values.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
		for child in content.get_children():
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.pressed.connect(func(): upgrade_selected.emit(id))
func style_skill_card(button: Button, color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.06, 0.08, 0.13, 0.98)
	normal.border_color = color
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.13, 0.16, 0.22, 1.0)
	hover.set_border_width_all(4)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", hover)
func skill_values(id: String, rank: int) -> String:
	var game = get_parent()
	match id:
		"speed": return "%.1f → %.1f px/s" % [game.base_speed * (1.0 + 0.08 * (rank + game.progress.special_ranks.grass_stride)), game.base_speed * (1.0 + 0.08 * (rank + 1 + game.progress.special_ranks.grass_stride))]
		"radius": return "%.0f → %.0f px" % [game.base_radius * (1.0 + 0.1 * (rank + game.progress.special_ranks.desert_wave)), game.base_radius * (1.0 + 0.1 * (rank + 1 + game.progress.special_ranks.desert_wave))]
		"cooldown": return "%.2f → %.2f s" % [game.base_cooldown * (1.0 - 0.08 * rank), game.base_cooldown * (1.0 - 0.08 * (rank + 1))]
		"vitality": return "%d → %d HP" % [game.player.max_hp, game.player.max_hp + 20]
		"heal": return "%d → %d HP" % [game.player.hp, mini(game.player.max_hp, game.player.hp + 20)]
		"experience": return "%.0f%% → %.0f%%" % [100.0 + 10.0 * rank, 110.0 + 10.0 * rank]
		"chain_master": return "%.0f → %.0f px" % [100.0 * (1.0 + 0.15 * rank), 100.0 * (1.0 + 0.15 * (rank + 1))]
		"magnet": return "%d → %d px" % [20 * rank, 20 * (rank + 1)]
		"blood": return "%d → %d HP" % [5 * rank, 5 * (rank + 1)]
		"momentum": return "%.1f → %.1f s" % [0.5 * rank, 0.5 * (rank + 1)]
	return ""
func menu_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(500, 42)
	button.add_theme_font_size_override("font_size", 19)
	dialog.add_child(button)
	button.pressed.connect(play_menu_select)
	return button
func play_menu_select() -> void:
	if menu_state in ["title", "character_selection", "map_selection", "how_to", "achievements"]:
		get_parent().sound.play_sound("menu_select")
func style_title_button(button: Button, primary: bool = false) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.05, 0.025, 0.16, 0.84)
	normal.border_color = Color(0.10, 0.90, 1.0, 0.8) if primary else Color(0.52, 0.32, 0.75, 0.65)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.19, 0.06, 0.32, 0.98)
	hover.border_color = Color(1.0, 0.29, 0.75)
	hover.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_color_override("font_color", Color(0.47, 0.96, 1.0) if primary else Color(0.89, 0.83, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
func show_title(best: int) -> void:
	menu_state = "title"
	gameplay_root.visible = false
	clear_dialog()
	overlay.visible = true
	title_background.visible = true
	var title := make_label(dialog, 54)
	title.text = "HORDE HUNTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.55, 1.0, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.65, 0.12, 0.79, 0.85))
	title.add_theme_constant_override("outline_size", 3)
	title.add_theme_color_override("font_shadow_color", Color(0.91, 0.10, 0.75, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	var record := make_label(dialog, 21)
	record.text = "%s  %d" % [tr("best"), best]
	record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var start := menu_button(tr("start"))
	style_title_button(start, true)
	start.pressed.connect(func(): character_selection_requested.emit())
	var how_to := menu_button(tr("how_to"))
	style_title_button(how_to)
	how_to.pressed.connect(show_how_to)
	var achievements_button := menu_button("%s  %d / %d" % [tr("achievements"), get_parent().achievements.unlocked.size(), get_parent().achievements.IDS.size()])
	style_title_button(achievements_button)
	achievements_button.pressed.connect(func(): show_achievements("title"))
	var settings_button := menu_button(tr("settings"))
	style_title_button(settings_button)
	settings_button.pressed.connect(func(): settings_origin = "title"; show_settings())
	var language_button := menu_button(tr("language") + ": " + ("日本語" if settings.language == "ja" else "English"))
	style_title_button(language_button)
	language_button.pressed.connect(func():
		settings.language = "en" if settings.language == "ja" else "ja"
		settings.apply()
		settings.save_settings()
		show_title(best))
func show_character_selection(unlocked: Dictionary) -> void:
	menu_state = "character_selection"
	gameplay_root.visible = false
	clear_dialog()
	overlay.visible = true
	title_background.visible = true
	var roster: Array = preload("res://scripts/characters.gd").ROSTER
	var available: Array = preload("res://scripts/characters.gd").unlocked_indices(unlocked)
	var title := make_label(dialog, 30)
	title.text = tr("choose_character")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cards := GridContainer.new()
	cards.name = "CharacterCards"
	cards.columns = 3
	cards.add_theme_constant_override("h_separation", 12)
	cards.add_theme_constant_override("v_separation", 12)
	dialog.add_child(cards)
	for i in roster.size():
		var data: Dictionary = roster[i]
		var is_locked := i not in available
		var button := Button.new()
		button.name = "CharacterCard%d" % i
		button.custom_minimum_size = Vector2(190, 200)
		style_skill_card(button, Color("60596b") if is_locked else data.color)
		cards.add_child(button)
		var portrait := preload("res://scripts/character_portrait.gd").new()
		portrait.character_index = i
		portrait.locked = is_locked
		portrait.position = Vector2(40, 4)
		portrait.size = Vector2(110, 100)
		button.add_child(portrait)
		var label := make_label(button, 17)
		label.position = Vector2(5, 103)
		label.size = Vector2(180, 26)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.text = "???" if is_locked else tr("character_" + str(data.id))
		var detail := make_label(button, 13)
		detail.position = Vector2(6, 130)
		detail.size = Vector2(178, 64)
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.text = (tr("character_unlock") % tr("achievement_" + str(data.unlock))) if is_locked else (tr("attack_" + str(data.id)) + "\n" + (tr("character_radius") % data.radius) + "\n" + (tr("character_speed") % data.speed))
		button.disabled = is_locked
		if not is_locked:
			button.tooltip_text = tr("character_skill_" + str(data.id))
		button.pressed.connect(play_menu_select)
		button.pressed.connect(func(): character_selected.emit(i))
	var random_button := Button.new()
	random_button.name = "RandomCard"
	random_button.custom_minimum_size = Vector2(190, 200)
	style_skill_card(random_button, Color("ffe375"))
	random_button.text = "?\n" + tr("character_random")
	random_button.tooltip_text = tr("character_random_desc")
	random_button.disabled = available.size() < 2
	random_button.pressed.connect(play_menu_select)
	random_button.pressed.connect(func(): character_selected.emit(-1))
	cards.add_child(random_button)
	var selected_label := make_label(dialog, 17)
	selected_label.name = "SelectedCharacter"
	selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selected_label.text = tr("character_select_hint")
	if get_parent().achievements.all_completed():
		var toggle := CheckButton.new()
		toggle.name = "NoCooldownToggle"
		toggle.text = tr("zero_cooldown") + "  ON / OFF"
		toggle.button_pressed = get_parent().no_cooldown_enabled
		toggle.toggled.connect(func(enabled): play_menu_select(); no_cooldown_toggled.emit(enabled))
		dialog.add_child(toggle)
	var stage_button := menu_button(tr("go_stage"))
	stage_button.name = "StageButton"
	stage_button.disabled = true
	stage_button.pressed.connect(func(): map_selection_requested.emit())
	if get_parent().character_selection_ready:
		update_character_selection(-1 if get_parent().random_character_selected else get_parent().selected_character)
	menu_button(tr("back")).pressed.connect(func(): title_requested.emit())
func update_character_selection(index: int) -> void:
	var roster: Array = preload("res://scripts/characters.gd").ROSTER
	var cards: GridContainer = dialog.get_node("CharacterCards")
	for i in roster.size():
		var button: Button = cards.get_node("CharacterCard%d" % i)
		var color: Color = Color("ffe375") if i == index else (Color("60596b") if button.disabled else roster[i].color)
		style_skill_card(button, color)
	var random_button: Button = cards.get_node("RandomCard")
	style_skill_card(random_button, Color("ffffff") if index == -1 else Color("ffe375"))
	var label: Label = dialog.get_node("SelectedCharacter")
	label.text = tr("character_selected") % (tr("character_random") if index == -1 else tr("character_" + str(roster[index].id)))
	if index >= 0:
		label.text += "\n" + tr("character_skill_" + str(roster[index].id))
	var stage_button: Button = dialog.get_node("StageButton")
	stage_button.disabled = false
func show_map_selection() -> void:
	menu_state = "map_selection"
	gameplay_root.visible = false
	clear_dialog()
	overlay.visible = true
	title_background.visible = true
	var title := make_label(dialog, 30)
	title.text = tr("choose_map")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cards := HBoxContainer.new()
	cards.name = "MapCards"
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 14)
	dialog.add_child(cards)
	var info := Label.new()
	info.name = "MapDescription"
	info.custom_minimum_size = Vector2(0, 58)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 17)
	var names := ["map_grassland", "map_desert", "map_snow"]
	var descriptions := ["map_grassland_desc", "map_desert_desc", "map_snow_desc"]
	for i in range(3):
		var button := Button.new()
		button.name = "MapCard%d" % i
		button.custom_minimum_size = Vector2(220, 185)
		style_skill_card(button, [Color("72d988"), Color("f6a44e"), Color("68b6ff")][i])
		cards.add_child(button)
		var preview := preload("res://scripts/map_preview.gd").new()
		preview.map_index = i
		preview.position = Vector2(10, 10)
		preview.size = Vector2(200, 120)
		button.add_child(preview)
		if get_parent().achievements.cleared_maps.has(i):
			var crown := preload("res://scripts/stage_crown.gd").new()
			crown.name = "ClearCrown"
			crown.position = Vector2(185, 8)
			crown.size = Vector2(24, 22)
			button.add_child(crown)
		var card_name := make_label(button, 19)
		card_name.text = tr(names[i])
		card_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_name.position = Vector2(8, 140)
		card_name.size = Vector2(204, 30)
		card_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var description_key: String = descriptions[i]
		button.mouse_entered.connect(func(): info.text = tr(description_key))
		button.focus_entered.connect(func(): info.text = tr(description_key))
		button.pressed.connect(play_menu_select)
		button.pressed.connect(func(): map_selected.emit(i))
	dialog.add_child(info)
	info.text = tr("map_hover_hint")
	menu_button(tr("back")).pressed.connect(func(): character_selection_requested.emit())
func show_how_to() -> void:
	guide_page = 0
	show_guide_page()
func show_guide_page() -> void:
	menu_state = "how_to"
	gameplay_root.visible = false
	clear_dialog()
	var title := make_label(dialog, 30)
	var page_titles := ["guide_page_move", "guide_page_characters", "guide_page_score", "guide_page_upgrade", "guide_page_enemies", "guide_page_timer", "guide_page_result"]
	title.text = "%s  ·  %s" % [tr("how_to"), tr(page_titles[guide_page])]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.48, 0.95, 1.0))
	var illustration := preload("res://scripts/how_to_diagram.gd").new()
	illustration.page = guide_page
	dialog.add_child(illustration)
	var page_text := ["guide_controls", "guide_characters", "guide_score_example", "guide_upgrade_detail", "guide_enemies", "guide_timer", "guide_result_detail"]
	var label := make_label(dialog, 20)
	label.text = tr(page_text[guide_page])
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("line_spacing", 9)
	var indicator := make_label(dialog, 17)
	indicator.text = "%d / %d" % [guide_page + 1, GUIDE_PAGE_COUNT]
	indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var navigation := HBoxContainer.new()
	navigation.alignment = BoxContainer.ALIGNMENT_CENTER
	navigation.add_theme_constant_override("separation", 12)
	dialog.add_child(navigation)
	var previous := Button.new()
	previous.text = tr("guide_previous")
	previous.custom_minimum_size = Vector2(150, 42)
	previous.disabled = guide_page == 0
	navigation.add_child(previous)
	previous.pressed.connect(func(): guide_page -= 1; show_guide_page())
	var next := Button.new()
	next.text = tr("guide_next")
	next.custom_minimum_size = Vector2(150, 42)
	next.disabled = guide_page == GUIDE_PAGE_COUNT - 1
	navigation.add_child(next)
	next.pressed.connect(func(): guide_page += 1; show_guide_page())
	var back := Button.new()
	back.text = tr("back")
	back.custom_minimum_size = Vector2(150, 42)
	navigation.add_child(back)
	back.pressed.connect(func(): title_requested.emit())
func show_countdown() -> void:
	menu_state = "countdown"
	gameplay_root.visible = true
	clear_dialog()
	overlay.visible = true
	countdown_remaining = 3.0
	countdown_label = make_label(dialog, 80)
	countdown_label.text = "3"
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
func show_pause() -> void:
	menu_state = "pause"
	pause_shown.emit()
	clear_dialog()
	overlay.visible = true
	var title := make_label(dialog, 30)
	title.text = tr("pause")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var controls := make_label(dialog, 16)
	controls.text = tr("controls")
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_button(tr("resume")).pressed.connect(func(): resume_requested.emit())
	menu_button(tr("retry")).pressed.connect(func(): retry_requested.emit())
	menu_button(tr("title")).pressed.connect(func(): title_requested.emit())
	menu_button(tr("settings")).pressed.connect(func(): settings_origin = "pause"; show_settings())
func show_settings() -> void:
	menu_state = "settings"
	settings_opened.emit()
	clear_dialog()
	overlay.visible = true
	var title := make_label(dialog, 26)
	title.text = tr("settings")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var language_label := make_label(dialog, 17)
	language_label.text = tr("language")
	var lang := OptionButton.new()
	lang.add_item("English")
	lang.add_item("日本語")
	lang.selected = 1 if settings.language == "ja" else 0
	dialog.add_child(lang)
	lang.item_selected.connect(func(index):
		settings.language = "ja" if index == 1 else "en"
		settings.apply()
		settings.save_settings()
		show_settings())
	add_volume_slider("master", settings.master)
	add_volume_slider("sfx", settings.sfx)
	add_volume_slider("bgm", settings.bgm)
	var shake_toggle := CheckButton.new()
	shake_toggle.text = tr("shake")
	shake_toggle.button_pressed = settings.shake
	dialog.add_child(shake_toggle)
	shake_toggle.toggled.connect(func(value): settings.shake = value; settings.apply(); settings.save_settings())
	var hitstop_toggle := CheckButton.new()
	hitstop_toggle.text = tr("hitstop")
	hitstop_toggle.button_pressed = settings.hitstop
	dialog.add_child(hitstop_toggle)
	hitstop_toggle.toggled.connect(func(value): settings.hitstop = value; settings.save_settings())
	var intensity_label := make_label(dialog, 17)
	intensity_label.text = tr("intensity")
	var intensity := OptionButton.new()
	for key in ["low", "standard", "high"]:
		intensity.add_item(tr(key))
	intensity.selected = settings.intensity
	dialog.add_child(intensity)
	intensity.item_selected.connect(func(index): settings.intensity = index; settings.save_settings())
	var quality_label := make_label(dialog, 17)
	quality_label.text = tr("quality")
	var quality := OptionButton.new()
	for key in ["low", "standard", "high"]:
		quality.add_item(tr(key))
	quality.selected = settings.quality
	quality.tooltip_text = tr("quality")
	dialog.add_child(quality)
	quality.item_selected.connect(func(index): settings.quality = index; settings.apply(); settings.save_settings())
	menu_button(tr("back")).pressed.connect(func():
		if settings_origin == "title":
			title_requested.emit()
		else:
			show_pause())
func add_volume_slider(key: String, value: float) -> void:
	var label := make_label(dialog, 17)
	label.text = "%s  %d%%" % [tr(key), roundi(value * 100)]
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.01
	slider.value = value
	slider.custom_minimum_size.y = 24
	dialog.add_child(slider)
	slider.value_changed.connect(func(current):
		settings.set(key, current)
		label.text = "%s  %d%%" % [tr(key), roundi(current * 100)]
		settings.apply()
		settings.save_settings())
func clear_unlock_celebration() -> void:
	if unlock_tween and unlock_tween.is_valid():
		unlock_tween.kill()
	unlock_tween = null
	if is_instance_valid(unlock_celebration):
		unlock_celebration.queue_free()
		unlock_celebration = null
func show_unlock_celebration(character_ids: Array, reward: bool) -> void:
	clear_unlock_celebration()
	unlock_celebration = ColorRect.new()
	unlock_celebration.name = "UnlockCelebration"
	unlock_celebration.color = Color(0.015, 0.01, 0.05, 0.94)
	unlock_celebration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	unlock_celebration.mouse_filter = Control.MOUSE_FILTER_STOP
	get_child(0).add_child(unlock_celebration)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	unlock_celebration.add_child(center)
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(460, 0)
	content.add_theme_constant_override("separation", 14)
	center.add_child(content)
	for id in character_ids:
		var label := make_label(content, 30)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color("ffe375"))
		label.text = tr("character_unlocked") + "\n" + tr("character_" + str(id))
	if reward:
		var label := make_label(content, 27)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color("ffe375"))
		label.text = tr("reward_unlocked") + "\n" + tr("zero_cooldown") + "\n" + tr("reward_hint")
	var button := Button.new()
	button.text = tr("continue")
	button.custom_minimum_size = Vector2(300, 54)
	button.pressed.connect(clear_unlock_celebration)
	content.add_child(button)
	unlock_celebration.modulate.a = 0.0
	unlock_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	unlock_tween.tween_property(unlock_celebration, "modulate:a", 1.0, 0.35)
	button.grab_focus()
func show_result(reason: String, score: int, best: int, kills: int, maximum: int, chain: int, level: int, seconds: float) -> void:
	result_data = [reason, score, best, kills, maximum, chain, level, seconds]
	clear_dialog()
	menu_state = "result"
	overlay.visible = true
	var title := make_label(dialog, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "%s\n\n%s  %d\n%s  %d\n%s  %d\n%s  %d\n%s  %d\n%s  %d\n%s  %02d:%02d" % [tr("game_over" if reason == "GAME OVER" else "time_up"), tr("score"), score, tr("best"), best, tr("total_kills"), kills, tr("max_kills"), maximum, tr("max_explosions"), chain, tr("level"), level, tr("time"), int(seconds) / 60, int(seconds) % 60]
	var new_ids: Array = get_parent().recent_achievements
	if not new_ids.is_empty():
		var new_label := make_label(dialog, 17)
		var names: Array = []
		for id in new_ids:
			names.append(tr("achievement_" + id))
		new_label.text = tr("achievement_new") + "\n" + "  ·  ".join(names)
		new_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		new_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		new_label.add_theme_color_override("font_color", Color("ffe375"))
	var retry := Button.new()
	retry.text = tr("retry")
	retry.custom_minimum_size = Vector2(400, 54)
	retry.pressed.connect(func(): retry_requested.emit())
	dialog.add_child(retry)
	menu_button("%s  %d / %d" % [tr("achievements"), get_parent().achievements.unlocked.size(), get_parent().achievements.IDS.size()]).pressed.connect(func(): show_achievements("result"))
	menu_button(tr("title")).pressed.connect(func(): title_requested.emit())
func show_achievements(origin: String) -> void:
	clear_dialog()
	menu_state = "achievements"
	overlay.visible = true
	title_background.visible = origin == "title"
	var title := make_label(dialog, 30)
	title.text = "%s  %d / %d" % [tr("achievements"), get_parent().achievements.unlocked.size(), get_parent().achievements.IDS.size()]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var listing := RichTextLabel.new()
	listing.bbcode_enabled = true
	listing.scroll_active = false
	listing.custom_minimum_size = Vector2(600, 330)
	listing.add_theme_font_size_override("normal_font_size", 19)
	var rows: Array = []
	for id in get_parent().achievements.IDS:
		var done: bool = get_parent().achievements.unlocked.has(id)
		var color := "ffe375" if done else "a5b9c9"
		rows.append("[color=#%s]%s  ·  %s[/color]" % [color, tr("achievement_unlocked") if done else tr("achievement_locked"), tr("achievement_" + id)])
	listing.text = "\n".join(rows)
	dialog.add_child(listing)
	menu_button(tr("back")).pressed.connect(func():
		if origin == "title":
			title_requested.emit()
		elif result_data.size() == 8:
			show_result(result_data[0], result_data[1], result_data[2], result_data[3], result_data[4], result_data[5], result_data[6], result_data[7]))
func hide_overlay() -> void:
	menu_state = ""
	gameplay_root.visible = true
	overlay.visible = false
	clear_dialog()
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_game"):
		retry_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		pause_requested.emit()
		get_viewport().set_input_as_handled()
