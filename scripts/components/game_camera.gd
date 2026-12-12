class_name GameCamera
extends Camera2D
## Camera che segue un bersaglio con un po' di ritardo e sa "tremare" (screen shake).
## Lo scuotimento usa il modello a "trauma": ogni impatto aggiunge trauma, che cala da solo.

@export var follow_speed: float = 8.0
@export var max_shake_offset: float = 26.0
@export var trauma_decay: float = 1.8
## Quanto la camera si sporge verso il mouse (aiuta a vedere dove miri).
@export var look_ahead: float = 0.12

var target: Node2D
var trauma: float = 0.0

var _last_ticks: int = 0


func _ready() -> void:
	_last_ticks = Time.get_ticks_usec()


func add_trauma(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)


func snap_to_target() -> void:
	if target != null:
		global_position = target.global_position
		reset_smoothing()


func _process(_delta: float) -> void:
	# Tempo reale: lo shake continua anche durante l'hitstop (quando il gioco è quasi fermo).
	var now := Time.get_ticks_usec()
	var real_delta := minf((now - _last_ticks) / 1_000_000.0, 0.1)
	_last_ticks = now
	if target != null:
		var wanted := target.global_position
		wanted += (get_global_mouse_position() - target.global_position).limit_length(600.0) * look_ahead
		global_position = global_position.lerp(wanted, 1.0 - exp(-follow_speed * real_delta))
	trauma = maxf(trauma - trauma_decay * real_delta, 0.0)
	var power := trauma * trauma
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * max_shake_offset * power
