class_name GruvakVisual
extends Node2D
## Disegno placeholder del Gruvak in vista 3/4.
## Ogni pezzo (zampe, corpo, testa, muso, placche) è un "volume" estruso dal suo ingombro
## sul pavimento e ruotato secondo lo sguardo: così il mostro è coerente da ogni direzione
## e le sue Hurtbox (sul pavimento) stanno sotto le parti disegnate.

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
var _facing: Vector2 = Vector2.LEFT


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
	_facing = gruvak.facing
	queue_redraw()


func _draw() -> void:
	var dead := _state == Gruvak.State.DEAD
	var angle := _facing.angle()
	var shake := Vector2.ZERO
	# Il corpo trema quando si prepara a un attacco: un altro "telegrafo".
	if _state in [Gruvak.State.CHARGE_WINDUP, Gruvak.State.SWIPE_WINDUP, Gruvak.State.TRENCH_WINDUP]:
		shake = Vector2(sin(_time * 70.0), cos(_time * 53.0)) * 3.0
	if _state == Gruvak.State.ROAR:
		shake = Vector2(sin(_time * 90.0), cos(_time * 77.0)) * 6.0
	# Abbassa la testa prima della zannata, si accascia da morto.
	var head_drop := 12.0 if _state == Gruvak.State.SWIPE_WINDUP else 0.0
	var sink := 30.0 if dead else 0.0

	var hide := HIDE
	if _enraged:
		hide = HIDE.lerp(Color(0.7, 0.2, 0.15), 0.35 + 0.1 * sin(_time * 6.0))
	if dead:
		hide = Color(0.32, 0.28, 0.25)
	if _flash_left > 0.0:
		hide = Color(1, 1, 1)

	Oblique.draw_shadow(self, Vector2(10, 6).rotated(angle) + shake, 165.0, 95.0, 0.3)
	draw_set_transform(shake)

	# Pezzi del corpo: [punto di ordinamento, Callable]. Si disegnano da "lontano" a "vicino"
	# (dal più alto al più basso sullo schermo), come fa lo y-sort tra entità diverse.
	var pieces: Array[Array] = []
	var walk := _state in [Gruvak.State.CHASE, Gruvak.State.CHARGING]
	if not dead:
		for leg: Vector2 in [Vector2(60, -52), Vector2(60, 52), Vector2(-62, -50), Vector2(-62, 50)]:
			var step := sin(_time * 12.0 + leg.x) * 6.0 if walk else 0.0
			var p := (leg + Vector2(step, 0)).rotated(angle)
			pieces.append([p.y, _draw_leg.bind(p)])
	var body_center := Vector2(5, 0).rotated(angle)
	pieces.append([body_center.y - 1.0, _draw_body.bind(angle, hide, sink)])
	var head_center := Vector2(112, 0).rotated(angle)
	pieces.append([head_center.y + 0.5, _draw_head.bind(angle, hide, sink + head_drop, dead)])
	pieces.sort_custom(_closer_last)
	for piece in pieces:
		var draw_piece: Callable = piece[1]
		draw_piece.call()

	# Stelline di stordimento sopra la testa
	if _state in [Gruvak.State.CRASHED, Gruvak.State.STAGGER]:
		var top := Oblique.lift(head_center, 120.0)
		for i in 3:
			var a := _time * 4.0 + i * TAU / 3.0
			draw_circle(top + Vector2(cos(a) * 45.0, sin(a) * 14.0), 7.0, Color(1, 0.95, 0.4))
	draw_set_transform(Vector2.ZERO)


static func _closer_last(a: Array, b: Array) -> bool:
	var ya: float = a[0]
	var yb: float = b[0]
	return ya < yb


func _draw_leg(at: Vector2) -> void:
	Oblique.draw_prism(self, Oblique.ellipse(at, 15.0, 15.0, 0.0, 12), 0.0, 40.0, HIDE_DARK, OUTLINE)


func _draw_body(angle: float, hide: Color, sink: float) -> void:
	var bottom := 30.0 - sink * 0.9
	var top := 105.0 - sink
	Oblique.draw_prism(self, Oblique.ellipse(Vector2(5, 0), 125.0, 72.0, angle), bottom, top, hide, OUTLINE, 3.0)
	# Coda
	var tail_base := Oblique.lift(Vector2(-118, 0).rotated(angle), top - 25.0)
	var tail_tip := Oblique.lift(Vector2(-150, 10 * sin(_time * 8.0)).rotated(angle), top - 10.0)
	draw_line(tail_base, tail_tip, HIDE_DARK, 7.0)
	if not _plate_broken:
		# Corazza dorsale: placche sul dorso, sul retro
		for i in 3:
			var x := -85.0 + i * 32.0
			var plate := PackedVector2Array([Vector2(x - 18, -44), Vector2(x + 22, -50), Vector2(x + 30, 0), Vector2(x + 22, 50), Vector2(x - 18, 44), Vector2(x - 26, 0)])
			var rotated := PackedVector2Array()
			for p in plate:
				rotated.append(p.rotated(angle))
			Oblique.draw_prism(self, rotated, top, top + 14.0 + i * 3.0, PLATE if _flash_left <= 0.0 else Color.WHITE, OUTLINE)
	else:
		# Schiena scoperta: punto debole
		draw_colored_polygon(Oblique.lift_all(Oblique.ellipse(Vector2(-55, 0), 55.0, 36.0, angle), top + 0.5), WOUND)


func _draw_head(angle: float, hide: Color, sink: float, dead: bool) -> void:
	var bottom := 40.0 - sink * 0.9
	var top := 110.0 - sink
	Oblique.draw_prism(self, Oblique.ellipse(Vector2(110, 0), 48.0, 46.0, angle), bottom, top, hide, OUTLINE, 3.0)
	# Muso: sporge davanti, un po' più basso della fronte
	var snout_color := SNOUT if not _snout_broken else WOUND
	Oblique.draw_prism(self, Oblique.ellipse(Vector2(150, 0), 24.0, 28.0, angle), bottom + 10.0, top - 25.0, snout_color, OUTLINE)
	# Narici sul tetto del muso
	for side: float in [-1.0, 1.0]:
		draw_circle(Oblique.lift(Vector2(160, 9 * side).rotated(angle), top - 25.0), 3.5, OUTLINE)
	# Zanne (spezzate se il muso è rotto): salgono verso l'alto
	var tusk_len := 16.0 if _snout_broken else 40.0
	for side: float in [-1.0, 1.0]:
		var base := Oblique.lift(Vector2(150, 24 * side).rotated(angle), top - 45.0)
		var tip := Oblique.lift(Vector2(150 + tusk_len * 0.5, (24 + tusk_len * 0.3) * side).rotated(angle), top - 45.0 + tusk_len)
		var width := (tip - base).orthogonal().normalized() * 5.0
		draw_colored_polygon(PackedVector2Array([base + width, tip, base - width]), TUSK)
		draw_polyline(PackedVector2Array([base + width, tip, base - width]), OUTLINE, 2.0)
	# Occhi sulla fronte (visibili se non ci dà le spalle)
	var eye_color := Color(1, 0.85, 0.2) if not _enraged else Color(1, 0.2, 0.1)
	if dead:
		eye_color = OUTLINE
	for side: float in [-1.0, 1.0]:
		var eye_ground := Vector2(125, 24 * side).rotated(angle)
		if eye_ground.y > -30.0:
			draw_circle(Oblique.lift(eye_ground, top), 6.0, eye_color)
