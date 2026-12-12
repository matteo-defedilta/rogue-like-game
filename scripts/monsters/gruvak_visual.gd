class_name GruvakVisual
extends Node2D
## Disegno placeholder del Gruvak (vista dall'alto, muso verso +X).
## Forme semplici ma leggibili: corpo, corazza dorsale, muso con zanne.

const HIDE := Color(0.47, 0.32, 0.2)
const HIDE_DARK := Color(0.33, 0.21, 0.13)
const PLATE := Color(0.55, 0.58, 0.62)
const SNOUT := Color(0.62, 0.42, 0.33)
const TUSK := Color(0.96, 0.93, 0.82)
const OUTLINE := Color(0.12, 0.08, 0.05)
const WOUND := Color(0.75, 0.2, 0.22)

var _snout_broken: bool = false
var _plate_broken: bool = false
var _flash_left: float = 0.0
var _state: Gruvak.State = Gruvak.State.INTRO
var _enraged: bool = false
var _time: float = 0.0


func flash() -> void:
	_flash_left = 0.08


func break_part(part_id: StringName) -> void:
	match part_id:
		&"snout":
			_snout_broken = true
		&"back_plate":
			_plate_broken = true
	_flash_left = 0.2


func update_state(gruvak: Gruvak) -> void:
	var delta := get_physics_process_delta_time()
	_time += delta
	_flash_left = maxf(_flash_left - delta, 0.0)
	_state = gruvak.state
	_enraged = gruvak.enraged
	queue_redraw()


func _draw() -> void:
	var dead := _state == Gruvak.State.DEAD
	var shake := Vector2.ZERO
	# Il corpo trema quando si prepara a un attacco: un altro "telegrafo".
	if _state in [Gruvak.State.CHARGE_WINDUP, Gruvak.State.SWIPE_WINDUP, Gruvak.State.TRENCH_WINDUP]:
		shake = Vector2(sin(_time * 70.0), cos(_time * 53.0)) * 3.0
	if _state == Gruvak.State.ROAR:
		shake = Vector2(sin(_time * 90.0), cos(_time * 77.0)) * 6.0
	var squash := Vector2.ONE
	if _state == Gruvak.State.SWIPE_WINDUP:
		squash = Vector2(0.92, 1.05)
	if dead:
		squash = Vector2(1.0, 1.15)

	# Ombra
	draw_set_transform(Vector2(0, 30), 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 120.0, Color(0, 0, 0, 0.28))
	draw_set_transform(shake, 0.0, squash)

	var hide := HIDE
	if _enraged:
		hide = HIDE.lerp(Color(0.7, 0.2, 0.15), 0.35 + 0.1 * sin(_time * 6.0))
	if dead:
		hide = Color(0.32, 0.28, 0.25)
	if _flash_left > 0.0:
		hide = Color(1, 1, 1)

	# Zampe
	for p: Vector2 in [Vector2(55, -62), Vector2(55, 62), Vector2(-60, -60), Vector2(-60, 60)]:
		var step := sin(_time * 12.0 + p.x) * 6.0 if _state in [Gruvak.State.CHASE, Gruvak.State.CHARGING] else 0.0
		draw_circle(p + Vector2(step, 0), 18.0, HIDE_DARK)
	# Coda
	draw_line(Vector2(-118, 0), Vector2(-150, 10 * sin(_time * 8.0)), HIDE_DARK, 8.0)
	# Corpo (ellisse)
	var body := _ellipse(Vector2(5, 0), 125.0, 72.0)
	draw_colored_polygon(body, hide)
	draw_polyline(body, OUTLINE, 4.0)
	# Corazza dorsale (sul retro): placche sovrapposte
	if not _plate_broken:
		for i in 3:
			var x := -85.0 + i * 32.0
			var plate := PackedVector2Array([Vector2(x - 18, -44), Vector2(x + 22, -50), Vector2(x + 30, 0), Vector2(x + 22, 50), Vector2(x - 18, 44), Vector2(x - 26, 0)])
			draw_colored_polygon(plate, PLATE if _flash_left <= 0.0 else Color.WHITE)
			draw_polyline(plate + PackedVector2Array([plate[0]]), OUTLINE, 3.0)
	else:
		# Schiena scoperta: punto debole
		var wound := _ellipse(Vector2(-55, 0), 55.0, 36.0)
		draw_colored_polygon(wound, WOUND)
		draw_polyline(wound, OUTLINE, 2.0)
	# Testa e muso
	var head := _ellipse(Vector2(105, 0), 48.0, 46.0)
	draw_colored_polygon(head, hide)
	draw_polyline(head, OUTLINE, 3.0)
	var snout := _ellipse(Vector2(148, 0), 24.0, 28.0)
	draw_colored_polygon(snout, SNOUT if not _snout_broken else WOUND)
	draw_polyline(snout, OUTLINE, 3.0)
	draw_circle(Vector2(158, -9), 4.0, OUTLINE)
	draw_circle(Vector2(158, 9), 4.0, OUTLINE)
	# Zanne (spezzate se il muso è rotto)
	var tusk_len := 18.0 if _snout_broken else 44.0
	for side: float in [-1.0, 1.0]:
		var base := Vector2(140, 26 * side)
		var tusk := PackedVector2Array([base + Vector2(-6, -7 * side), base + Vector2(tusk_len, 20 * side), base + Vector2(4, 8 * side)])
		draw_colored_polygon(tusk, TUSK)
		draw_polyline(tusk + PackedVector2Array([tusk[0]]), OUTLINE, 2.0)
	# Occhi
	var eye_color := Color(1, 0.85, 0.2) if not _enraged else Color(1, 0.2, 0.1)
	if dead:
		eye_color = OUTLINE
	draw_circle(Vector2(112, -24), 6.0, eye_color)
	draw_circle(Vector2(112, 24), 6.0, eye_color)
	# Stelline di stordimento
	if _state in [Gruvak.State.CRASHED, Gruvak.State.STAGGER]:
		for i in 3:
			var a := _time * 4.0 + i * TAU / 3.0
			draw_circle(Vector2(105, 0) + Vector2.from_angle(a) * Vector2(40, 55), 7.0, Color(1, 0.95, 0.4))
	draw_set_transform(Vector2.ZERO)


static func _ellipse(center: Vector2, rx: float, ry: float, steps: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		var a := TAU * i / steps
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
