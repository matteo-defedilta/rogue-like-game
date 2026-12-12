class_name Stamina
extends RefCounted
## Barra della stamina: si consuma con schivate e scatti e si ricarica da sola
## dopo una breve pausa. Logica pura, senza nodi: si testa facilmente.

signal changed(current: float, maximum: float)

var maximum: float
var current: float
## Punti recuperati al secondo.
var regen_rate: float
## Secondi di attesa dopo un consumo prima che riparta la ricarica.
var regen_delay: float

var _delay_left: float = 0.0


func _init(p_maximum: float = 100.0, p_regen_rate: float = 20.0, p_regen_delay: float = 0.9) -> void:
	maximum = p_maximum
	current = p_maximum
	regen_rate = p_regen_rate
	regen_delay = p_regen_delay


func can_spend(amount: float) -> bool:
	# Serve avere tutta la stamina richiesta: dopo il feedback di Matteo la barra
	# deve contare davvero (prima bastava metà del costo ed era quasi impossibile finirla).
	return amount <= 0.0 or current >= minf(amount, maximum)


## Consuma stamina. Restituisce false (senza consumare) se non basta.
func spend(amount: float) -> bool:
	if not can_spend(amount):
		return false
	current = maxf(current - amount, 0.0)
	_delay_left = regen_delay
	changed.emit(current, maximum)
	return true


func restore(amount: float) -> void:
	current = minf(current + amount, maximum)
	changed.emit(current, maximum)


func tick(delta: float) -> void:
	if _delay_left > 0.0:
		_delay_left -= delta
		return
	if current < maximum:
		current = minf(current + regen_rate * delta, maximum)
		changed.emit(current, maximum)


func ratio() -> float:
	return current / maximum if maximum > 0.0 else 0.0
