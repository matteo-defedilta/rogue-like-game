class_name AttackData
extends Resource
## Una mossa d'attacco (del giocatore o di un mostro): tempi, area colpita e potenza.
## I tempi seguono la convenzione dei giochi d'azione:
##   startup  = caricamento prima che il colpo sia attivo (l'avversario lo "legge"),
##   active   = finestra in cui il colpo fa danno,
##   recovery = tempo in cui chi attacca è vulnerabile dopo il colpo.

## Come si muove la lama (solo disegno: l'area colpita resta quella di "Area").
##   ARC    = taglio orizzontale da un lato all'altro (fendente, spazzata).
##   SLAM   = lama alzata sopra la testa e calata a terra (colpo discendente, caricati).
##   RISING = taglio dal basso verso l'alto (montante).
##   TACKLE = spallata: la lama resta di piatto davanti al corpo e si avanza.
## Aggiungi nuovi valori solo in fondo: i .tres li salvano come numeri.
enum SwingStyle { ARC, SLAM, RISING, TACKLE }

@export var id: StringName
@export var display_name: String

@export_group("Potenza")
## Moltiplicatore sull'attacco dell'arma (1.0 = danno pieno dell'arma).
@export_range(0.0, 20.0, 0.05) var motion_value: float = 1.0
## Moltiplicatore sul danno alle parti rompibili (gli attacchi pesanti rompono meglio).
@export_range(0.0, 5.0, 0.05) var part_break_multiplier: float = 1.0
## Spinta data al bersaglio, in pixel al secondo.
@export_range(0.0, 3000.0) var knockback: float = 0.0
## Stamina consumata all'avvio della mossa.
@export_range(0.0, 100.0) var stamina_cost: float = 0.0

@export_group("Tempi (secondi)")
@export_range(0.0, 3.0, 0.01) var startup: float = 0.2
@export_range(0.01, 3.0, 0.01) var active: float = 0.1
@export_range(0.0, 3.0, 0.01) var recovery: float = 0.3

@export_group("Area")
## Raggio del settore colpito, in pixel, misurato dal centro di chi attacca.
@export_range(1.0, 2000.0) var reach: float = 100.0
## Ampiezza del settore in gradi (360 = cerchio intorno).
@export_range(1.0, 360.0) var arc_degrees: float = 90.0
## Passo in avanti durante il colpo, in pixel.
@export_range(0.0, 500.0) var lunge: float = 0.0

@export_group("Animazione")
@export var swing_style: SwingStyle = SwingStyle.ARC

@export_group("Sensazione")
## Pausa del tempo all'impatto ("hitstop"): rende il colpo pesante.
@export_range(0.0, 0.5, 0.005) var hitstop: float = 0.05
## Scuotimento della camera all'impatto (0..1).
@export_range(0.0, 1.0, 0.05) var shake: float = 0.2


func total_duration() -> float:
	return startup + active + recovery
