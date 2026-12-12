class_name TrenchEruption
extends Node2D
## Un punto della trincea del Gruvak: prima un cerchio d'avviso, poi il terreno esplode.

signal erupted
signal hit_landed(hit: HitData)

var attack: AttackData
var hit: HitData
var delay: float = 0.0

var _time: float = 0.0
var _erupted: bool = false

@onready var _hitbox: Hitbox = $Hitbox


func setup(p_attack: AttackData, p_hit: HitData, p_delay: float) -> void:
	attack = p_attack
	hit = p_hit
	delay = p_delay


func _ready() -> void:
	_hitbox.set_sector(attack.reach, 360.0)
	# Il terreno erutta sotto i piedi: le rocce non riparano.
	_hitbox.blocked_by_world = false
	_hitbox.hit_landed.connect(func(h: HitData, _hb: Hurtbox) -> void: hit_landed.emit(h))


func _physics_process(delta: float) -> void:
	_time += delta
	var warn := delay + attack.startup
	if not _erupted and _time >= warn:
		_erupted = true
		_hitbox.activate(hit)
		erupted.emit()
	if _erupted and _time >= warn + attack.active:
		_hitbox.deactivate()
	if _time >= warn + attack.active + 0.5:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var r := attack.reach
	var warn := delay + attack.startup
	if _time < delay:
		return
	if not _erupted:
		var p := clampf((_time - delay) / attack.startup, 0.0, 1.0)
		draw_circle(Vector2.ZERO, r, Color(1, 0.2, 0.15, 0.12))
		draw_circle(Vector2.ZERO, r * p, Color(1, 0.2, 0.15, 0.3))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(1, 0.2, 0.15, 0.7), 3.0)
	else:
		var t := clampf((_time - warn) / 0.5, 0.0, 1.0)
		var alpha := 1.0 - t
		# Spuntoni di terra
		for i in 7:
			var a := TAU * i / 7.0 + 0.3
			var tip := Vector2.from_angle(a) * r * (0.6 + 0.5 * (1.0 - t))
			var side := Vector2.from_angle(a).orthogonal() * 12.0
			draw_colored_polygon(PackedVector2Array([side, tip, -side]), Color(0.45, 0.32, 0.2, alpha))
		draw_circle(Vector2.ZERO, r * 0.55, Color(0.3, 0.2, 0.12, alpha))
