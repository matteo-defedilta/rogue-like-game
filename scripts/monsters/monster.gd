class_name Monster
extends CharacterBody2D
## Base dei mostri grandi: salute, parti rompibili e calcolo dei danni subiti.
## L'IA specifica (attacchi, pattern) sta nelle sottoclassi, es. Gruvak.

signal damaged(amount: int, at: Vector2, is_crit: bool, multiplier: float)
signal part_broken(part: MonsterPartData, at: Vector2)
signal died
signal sound_requested(sound: StringName)
## Il mostro vuole aggiungere qualcosa al mondo (es. eruzioni della trincea).
signal effect_spawned(node: Node2D)
## Un attacco del mostro ha colpito il giocatore.
signal attack_landed(hit: HitData)
## Messaggio da mostrare a schermo (es. "Il Gruvak è infuriato!").
signal announced(text: String)

var data: MonsterData
var target: Node2D
var rng: RandomNumberGenerator
var parts: PartTracker

@onready var health: HealthComponent = $HealthComponent


func setup(p_data: MonsterData, p_target: Node2D, p_rng: RandomNumberGenerator) -> void:
	data = p_data
	target = p_target
	rng = p_rng
	parts = PartTracker.new(data.parts)
	health.setup(data.max_health)
	health.died.connect(_on_died)
	for node in find_children("*", "Hurtbox"):
		var hurtbox := node as Hurtbox
		hurtbox.hit_received.connect(_on_hit_received)
	for node in find_children("*", "Hitbox"):
		var hitbox := node as Hitbox
		hitbox.hit_landed.connect(func(hit: HitData, _hb: Hurtbox) -> void: attack_landed.emit(hit))


func is_dead() -> bool:
	return health.is_dead()


## Moltiplicatore di danno della parte (le sottoclassi possono cambiarlo, es. dopo una rottura).
func part_damage_multiplier(part: MonsterPartData) -> float:
	return part.damage_multiplier


func _on_hit_received(hit: HitData, hurtbox: Hurtbox) -> void:
	if is_dead():
		return
	var part := parts.get_part(hurtbox.part_id)
	var multiplier := part_damage_multiplier(part) if part != null else 1.0
	var amount := DamageCalc.damage_to_monster(hit, data, multiplier)
	var at := hurtbox.global_position
	damaged.emit(amount, at, hit.is_crit, multiplier)
	sound_requested.emit(&"hit_heavy" if hit.attack != null and hit.attack.motion_value >= 2.0 else &"hit")
	if part != null:
		var broken := parts.apply(part.id, DamageCalc.part_break_damage(amount, hit))
		if broken != null:
			part_broken.emit(broken, at)
			sound_requested.emit(&"part_break")
			_on_part_broken(broken)
	_on_damaged(amount, hit)
	health.take_damage(amount)


## Hook per le sottoclassi.
func _on_damaged(_amount: int, _hit: HitData) -> void:
	pass


func _on_part_broken(_part: MonsterPartData) -> void:
	pass


func _on_died() -> void:
	died.emit()
