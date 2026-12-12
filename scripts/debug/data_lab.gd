extends Control
## "Laboratorio dati": schermata di debug per vedere i sistemi data-driven
## funzionare prima che esista il gameplay. Simula cacce, mostra il loot,
## il magazzino e permette di craftare armi. Verrà sostituita dal menu/hub veri.

const HUNT_COIN_REWARD := 150
const HUNT_SCENE := "res://scenes/rooms/hunt_arena.tscn"

var _rng := RandomNumberGenerator.new()
var _log: RichTextLabel
var _stash_label: RichTextLabel
var _forge_box: VBoxContainer
var _luck_slider: HSlider


func _ready() -> void:
	_rng.randomize()
	_build_ui()
	Profile.stash.changed.connect(_refresh)
	Profile.coins_changed.connect(func(_c: int) -> void: _refresh())
	_refresh()
	_print_log("[b]Database:[/b] %d oggetti, %d mostri, %d armi caricati." % [
		Database.items.size(), Database.monsters.size(), Database.weapons.size()])


func _simulate_hunt(monster: MonsterData) -> void:
	var luck := _luck_slider.value
	var loot := monster.body_loot.roll(_rng, luck) if monster.body_loot else ([] as Array[ItemAmount])
	var lines: Array[String] = []
	for part in monster.parts:
		# Simulazione: 50% di probabilità di rompere ogni parte.
		if _rng.randf() < 0.5 and part.break_loot:
			var part_loot := part.break_loot.roll(_rng, luck)
			loot.append_array(part_loot)
			lines.append("  rotto: %s → %s" % [part.display_name, _format_items(part_loot)])
	Profile.stash.add_all(loot)
	if monster.is_boss:
		Profile.coins += HUNT_COIN_REWARD
	Events.loot_collected.emit(loot)
	lines.push_front("  totale: %s" % _format_items(loot))
	_print_log("[b]Caccia: %s[/b] (fortuna %.0f)\n%s" % [monster.display_name, luck, "\n".join(lines)])


func _craft(weapon: WeaponData) -> void:
	var result := Profile.craft_weapon(weapon)
	if result == Crafting.Result.OK:
		_print_log("[color=lime]Forgiato: %s[/color]" % weapon.display_name)
	else:
		_print_log("[color=orange]Impossibile forgiare %s: %s[/color]" % [
			weapon.display_name, Crafting.Result.keys()[result]])
	_refresh()


func _refresh() -> void:
	var text := "[b]Lire:[/b] %d\n\n[b]Magazzino[/b]\n" % Profile.coins
	if Profile.stash.is_empty():
		text += "  (vuoto: simula una caccia)\n"
	for id in Profile.stash.ids():
		var item := Database.get_item(id)
		var item_name := item.display_name if item else String(id)
		text += "  %s × %d\n" % [item_name, Profile.stash.count_by_id(id)]
	text += "\n[b]Armi possedute[/b]\n"
	for id in Profile.owned_weapon_ids:
		var weapon := Database.get_weapon(id)
		text += "  %s\n" % (weapon.display_name if weapon else String(id))
	_stash_label.text = text

	for child in _forge_box.get_children():
		child.queue_free()
	for weapon: WeaponData in Database.weapons.values():
		if weapon.recipe == null:
			continue
		var status := Crafting.check(weapon, Profile.stash, Profile.owned_weapon_ids, Profile.coins)
		var button := Button.new()
		button.text = "%s  ←  %s + %d lire" % [
			weapon.display_name, _format_items(weapon.recipe.ingredients), weapon.recipe.coin_cost]
		button.disabled = status != Crafting.Result.OK
		button.tooltip_text = Crafting.Result.keys()[status]
		button.pressed.connect(_craft.bind(weapon))
		_forge_box.add_child(button)


func _format_items(items: Array[ItemAmount]) -> String:
	if items.is_empty():
		return "niente"
	return ", ".join(items.map(func(e: ItemAmount) -> String:
		return "%s×%d" % [e.item.display_name, e.amount]))


func _print_log(line: String) -> void:
	_log.append_text(line + "\n")


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 32)
	margin.add_child(columns)

	# Colonna sinistra: azioni
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 520
	columns.add_child(left)
	left.add_child(_title("Laboratorio dati"))
	var hunt := Button.new()
	hunt.text = "▶ Vai a caccia nell'arena (prototipo M1)"
	hunt.pressed.connect(func() -> void: get_tree().change_scene_to_file(HUNT_SCENE))
	left.add_child(hunt)
	for monster: MonsterData in Database.monsters.values():
		var button := Button.new()
		button.text = "Simula caccia: %s%s" % [monster.display_name, " (boss)" if monster.is_boss else ""]
		button.pressed.connect(_simulate_hunt.bind(monster))
		left.add_child(button)
	var luck_label := Label.new()
	luck_label.text = "Fortuna: 0"
	left.add_child(luck_label)
	_luck_slider = HSlider.new()
	_luck_slider.max_value = 10
	_luck_slider.value_changed.connect(func(v: float) -> void: luck_label.text = "Fortuna: %.0f" % v)
	left.add_child(_luck_slider)

	left.add_child(_title("Fucina"))
	_forge_box = VBoxContainer.new()
	left.add_child(_forge_box)

	var row := HBoxContainer.new()
	left.add_child(row)
	var save := Button.new()
	save.text = "Salva profilo"
	save.pressed.connect(func() -> void:
		_print_log("Salvato." if Profile.save_game() else "[color=red]Salvataggio fallito[/color]"))
	row.add_child(save)
	var reset := Button.new()
	reset.text = "Reset profilo"
	reset.pressed.connect(func() -> void:
		Profile.reset()
		_refresh()
		_print_log("Profilo azzerato."))
	row.add_child(reset)

	# Colonna centrale: stato del profilo
	_stash_label = RichTextLabel.new()
	_stash_label.bbcode_enabled = true
	_stash_label.custom_minimum_size.x = 420
	columns.add_child(_stash_label)

	# Colonna destra: log
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(_log)


func _title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 28)
	return label
