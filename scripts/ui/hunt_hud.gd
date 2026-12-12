class_name HuntHud
extends CanvasLayer
## Interfaccia della caccia: barre di salute e stamina, pozioni, barra del mostro con
## le parti, messaggi a schermo, comandi, pausa e schermata finale.
## Costruita da codice per ora (placeholder); con l'arte vera diventerà una scena.

signal retry_requested
signal lab_requested

const HELP_TEXT := """[b]Comandi[/b]  (F1 nasconde)
WASD  muoviti      Mouse  mira
Clic sinistro  fendente (premi ancora: spazzata)
Clic destro  tieni premuto per caricare (3 livelli), rilascia
Spazio  schivata (all'ultimo istante: perfetta)
R  pozione      Esc  pausa"""

var _player: Player
var _monster: Monster
var _hp_bar: ProgressBar
var _hp_label: Label
var _stamina_bar: ProgressBar
var _potions_label: Label
var _boss_bar: ProgressBar
var _boss_name: Label
var _parts_box: HBoxContainer
var _part_bars: Dictionary[StringName, ProgressBar] = {}
var _part_labels: Dictionary[StringName, Label] = {}
var _announce: Label
var _announce_tween: Tween
var _help: RichTextLabel
var _bag_label: RichTextLabel
var _pause_panel: Control
var _results_panel: PanelContainer
var _timer_label: Label
var _hunt_time: float = 0.0
var _timer_running: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func bind_player(player: Player) -> void:
	_player = player
	player.health.health_changed.connect(_on_player_health)
	player.stamina.changed.connect(func(c: float, m: float) -> void: _stamina_bar.max_value = m; _stamina_bar.value = c)
	player.potions_changed.connect(_on_potions)
	_on_player_health(player.health.current, player.health.max_health)
	_stamina_bar.max_value = player.stamina.maximum
	_stamina_bar.value = player.stamina.current
	_on_potions(player.potions)


func bind_monster(monster: Monster) -> void:
	_monster = monster
	_boss_name.text = monster.data.display_name
	_boss_bar.max_value = monster.health.max_health
	_boss_bar.value = monster.health.current
	monster.health.health_changed.connect(func(c: int, m: int) -> void: _boss_bar.max_value = m; _boss_bar.value = c)
	for part in monster.data.parts:
		var box := VBoxContainer.new()
		var label := Label.new()
		label.text = part.display_name
		label.add_theme_font_size_override("font_size", 18)
		box.add_child(label)
		var bar := _make_bar(Color(0.95, 0.75, 0.3), Vector2(150, 8))
		bar.max_value = 1.0
		bar.step = 0.0
		box.add_child(bar)
		_parts_box.add_child(box)
		_part_bars[part.id] = bar
		_part_labels[part.id] = label


func set_bag(entries: Array[ItemAmount]) -> void:
	if entries.is_empty():
		_bag_label.text = ""
		return
	var lines: Array[String] = ["[b]Bottino[/b]"]
	for e in entries:
		lines.append("[color=#%s]%s[/color] × %d" % [Palette.rarity_color(e.item.rarity).to_html(false), e.item.display_name, e.amount])
	_bag_label.text = "\n".join(lines)


func announce(text: String, color: Color = Color.WHITE, duration: float = 1.4) -> void:
	_announce.text = text
	_announce.add_theme_color_override("font_color", color)
	_announce.modulate.a = 1.0
	_announce.scale = Vector2(1.3, 1.3)
	if _announce_tween != null:
		_announce_tween.kill()
	_announce_tween = create_tween()
	_announce_tween.tween_property(_announce, "scale", Vector2.ONE, 0.15)
	_announce_tween.tween_interval(duration)
	_announce_tween.tween_property(_announce, "modulate:a", 0.0, 0.4)


func stop_timer() -> void:
	_timer_running = false


func hunt_time() -> float:
	return _hunt_time


func show_results(success: bool, loot: Array[ItemAmount], stats: Dictionary[String, String]) -> void:
	_timer_running = false
	_results_panel.visible = true
	var box := _results_panel.get_child(0) as VBoxContainer
	for child in box.get_children():
		child.queue_free()
	var title := _label("Caccia completata!" if success else "Caccia fallita", 48)
	title.add_theme_color_override("font_color", Color(0.6, 1.0, 0.55) if success else Color(1.0, 0.45, 0.4))
	box.add_child(title)
	for key in stats:
		box.add_child(_label("%s: %s" % [key, stats[key]], 22))
	box.add_child(HSeparator.new())
	if success:
		box.add_child(_label("Bottino (aggiunto al magazzino):", 24))
		var loot_text := RichTextLabel.new()
		loot_text.bbcode_enabled = true
		loot_text.fit_content = true
		loot_text.custom_minimum_size = Vector2(520, 0)
		loot_text.add_theme_font_size_override("normal_font_size", 22)
		var lines: Array[String] = []
		for e in loot:
			lines.append("[color=#%s]%s[/color] × %d" % [Palette.rarity_color(e.item.rarity).to_html(false), e.item.display_name, e.amount])
		loot_text.text = "\n".join(lines) if not lines.is_empty() else "niente"
		box.add_child(loot_text)
	else:
		box.add_child(_label("Niente bottino del bersaglio. Riprova!", 22))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var retry := Button.new()
	retry.text = "Caccia di nuovo (Invio)"
	retry.add_theme_font_size_override("font_size", 24)
	retry.pressed.connect(func() -> void: retry_requested.emit())
	row.add_child(retry)
	var lab := Button.new()
	lab.text = "Laboratorio dati"
	lab.add_theme_font_size_override("font_size", 24)
	lab.pressed.connect(func() -> void: lab_requested.emit())
	row.add_child(lab)
	retry.grab_focus.call_deferred()


func _process(delta: float) -> void:
	if _timer_running and not get_tree().paused:
		_hunt_time += delta
	_timer_label.text = "%d:%02d" % [int(_hunt_time) / 60, int(_hunt_time) % 60]
	if _monster != null and _monster.parts != null:
		for id in _part_bars:
			_part_bars[id].value = _monster.parts.progress(id)
			if _monster.parts.is_broken(id):
				_part_labels[id].text = _monster.parts.get_part(id).display_name + " (rotto)"
				_part_labels[id].add_theme_color_override("font_color", Color(1, 0.75, 0.3))


func _unhandled_input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo and key_event.physical_keycode == KEY_F1:
		_help.visible = not _help.visible
	if event.is_action_pressed(&"pause") and not _results_panel.visible:
		get_tree().paused = not get_tree().paused
		_pause_panel.visible = get_tree().paused
		get_viewport().set_input_as_handled()


func _on_player_health(current: int, maximum: int) -> void:
	_hp_bar.max_value = maximum
	_hp_bar.value = current
	_hp_label.text = "%d / %d" % [current, maximum]


func _on_potions(count: int) -> void:
	_potions_label.text = "Pozioni: %d   [R]" % count


# --- Costruzione dell'interfaccia --------------------------------------------

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# In alto a sinistra: cacciatore
	var player_box := VBoxContainer.new()
	player_box.position = Vector2(32, 28)
	root.add_child(player_box)
	var hp_row := HBoxContainer.new()
	player_box.add_child(hp_row)
	_hp_bar = _make_bar(Color(0.35, 0.85, 0.4), Vector2(380, 26))
	hp_row.add_child(_hp_bar)
	_hp_label = _label("", 20)
	hp_row.add_child(_hp_label)
	_stamina_bar = _make_bar(Color(1.0, 0.82, 0.25), Vector2(320, 14))
	player_box.add_child(_stamina_bar)
	_potions_label = _label("", 20)
	player_box.add_child(_potions_label)

	# In alto al centro: mostro
	var boss_box := VBoxContainer.new()
	boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_box.position = Vector2(-400, 24)
	boss_box.custom_minimum_size = Vector2(800, 0)
	root.add_child(boss_box)
	_boss_name = _label("", 28)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(_boss_name)
	_boss_bar = _make_bar(Color(0.85, 0.2, 0.2), Vector2(800, 22))
	boss_box.add_child(_boss_bar)
	_parts_box = HBoxContainer.new()
	_parts_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_parts_box.add_theme_constant_override("separation", 40)
	boss_box.add_child(_parts_box)

	# In alto a destra: tempo
	_timer_label = _label("0:00", 26)
	_timer_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_timer_label.position = Vector2(-120, 28)
	root.add_child(_timer_label)

	# Messaggi centrali
	_announce = _label("", 44)
	_announce.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_announce.position = Vector2(-500, 200)
	_announce.custom_minimum_size = Vector2(1000, 0)
	_announce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announce.pivot_offset = Vector2(500, 30)
	_announce.modulate.a = 0.0
	root.add_child(_announce)

	# In basso a sinistra: comandi
	_help = RichTextLabel.new()
	_help.bbcode_enabled = true
	_help.text = HELP_TEXT
	_help.fit_content = true
	_help.custom_minimum_size = Vector2(560, 0)
	_help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_help.position = Vector2(32, -210)
	_help.add_theme_font_size_override("normal_font_size", 18)
	_help.add_theme_font_size_override("bold_font_size", 18)
	_help.modulate.a = 0.8
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_help)

	# In basso a destra: bottino raccolto
	_bag_label = RichTextLabel.new()
	_bag_label.bbcode_enabled = true
	_bag_label.fit_content = true
	_bag_label.custom_minimum_size = Vector2(340, 0)
	_bag_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_bag_label.position = Vector2(-372, -220)
	_bag_label.add_theme_font_size_override("normal_font_size", 20)
	_bag_label.add_theme_font_size_override("bold_font_size", 20)
	_bag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_bag_label)

	# Pausa
	_pause_panel = ColorRect.new()
	(_pause_panel as ColorRect).color = Color(0, 0, 0, 0.55)
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.visible = false
	root.add_child(_pause_panel)
	var pause_label := _label("Pausa\n[Esc] per riprendere", 48)
	pause_label.set_anchors_preset(Control.PRESET_CENTER)
	pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_label.position = Vector2(-300, -60)
	pause_label.custom_minimum_size = Vector2(600, 0)
	_pause_panel.add_child(pause_label)

	# Risultati
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	_results_panel = PanelContainer.new()
	_results_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.1, 0.92)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(36)
	style.border_color = Color(0.9, 0.75, 0.4)
	style.set_border_width_all(2)
	_results_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_results_panel)
	var results_box := VBoxContainer.new()
	results_box.add_theme_constant_override("separation", 10)
	_results_panel.add_child(results_box)


func _make_bar(color: Color, size: Vector2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = size
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.05, 0.07, 0.8)
	bg.set_corner_radius_all(4)
	bg.border_color = Color(0, 0, 0, 0.9)
	bg.set_border_width_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 6)
	return label
