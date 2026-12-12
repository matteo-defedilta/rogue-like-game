class_name DamageNumber
extends Label
## Numero di danno che sale e svanisce. Colore: bianco normale, giallo critico,
## arancio punto debole, grigio parte corazzata.


static func spawn(parent: Node, at: Vector2, amount: int, is_crit: bool, multiplier: float) -> void:
	var label := DamageNumber.new()
	label.text = str(amount) + ("!" if is_crit else "")
	var color := Color.WHITE
	var size := 30
	if multiplier > 1.01:
		color = Color(1.0, 0.6, 0.2)
		size = 34
	elif multiplier < 0.99:
		color = Color(0.7, 0.72, 0.78)
		size = 26
	if is_crit:
		color = Color(1.0, 0.92, 0.3)
		size += 8
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 50
	parent.add_child(label)
	label.reset_size()
	label.pivot_offset = label.size * 0.5
	label.global_position = at - label.size * 0.5 + Vector2(randf_range(-25, 25), randf_range(-30, -10))
	label.scale = Vector2(1.4, 1.4)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "scale", Vector2.ONE, 0.15)
	tween.tween_property(label, "position:y", label.position.y - 60.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tween.chain().tween_callback(label.queue_free)
