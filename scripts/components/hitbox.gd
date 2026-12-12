class_name Hitbox
extends Area2D
## Zona che fa danno mentre è attiva. Colpisce ogni bersaglio al massimo una volta
## per attivazione, scegliendo la Hurtbox con priorità più alta (es. la parte rompibile
## invece del corpo).

signal hit_landed(hit: HitData, hurtbox: Hurtbox)

var active: bool = false
var hit: HitData

var _already_hit: Dictionary[Node, bool] = {}


func _ready() -> void:
	monitoring = true
	monitorable = false


## Attiva la hitbox con il colpo da consegnare.
func activate(p_hit: HitData) -> void:
	hit = p_hit
	active = true
	_already_hit.clear()


func deactivate() -> void:
	active = false


func _physics_process(_delta: float) -> void:
	if active:
		scan()


## Controlla le aree sovrapposte e consegna il colpo. Pubblico per poterlo forzare nei test.
func scan() -> void:
	var best: Dictionary[Node, Hurtbox] = {}
	for area in get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox == null:
			continue
		var target := hurtbox.get_target()
		if _already_hit.has(target):
			continue
		if not best.has(target) or hurtbox.hit_priority > best[target].hit_priority:
			best[target] = hurtbox
	for target in best:
		_already_hit[target] = true
		var hurtbox := best[target]
		hit.source_position = global_position
		hurtbox.receive_hit(hit)
		if not hurtbox.invulnerable:
			hit_landed.emit(hit, hurtbox)


## Imposta la forma come settore circolare (ventaglio) rivolto verso +X locale.
func set_sector(radius: float, arc_degrees: float, inner_radius: float = 0.0) -> void:
	var poly := get_node_or_null(^"Shape") as CollisionPolygon2D
	if poly == null:
		poly = CollisionPolygon2D.new()
		poly.name = "Shape"
		add_child(poly)
	poly.polygon = sector_points(radius, arc_degrees, inner_radius)


static func sector_points(radius: float, arc_degrees: float, inner_radius: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var half := deg_to_rad(minf(arc_degrees, 359.0)) * 0.5
	var steps := maxi(6, ceili(arc_degrees / 12.0))
	for i in steps + 1:
		var angle := -half + (2.0 * half) * i / steps
		points.append(Vector2.from_angle(angle) * radius)
	if inner_radius > 0.0:
		for i in range(steps, -1, -1):
			var angle := -half + (2.0 * half) * i / steps
			points.append(Vector2.from_angle(angle) * inner_radius)
	else:
		points.append(Vector2.ZERO)
	return points
