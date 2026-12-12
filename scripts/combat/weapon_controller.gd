class_name WeaponController
extends Node2D
## Base di ogni arma impugnata dal giocatore. Il giocatore "chiama verso il basso"
## (press_attack, press_heavy...) e l'arma "segnala verso l'alto" (colpi, suoni).
## Ogni tipo d'arma (spadone, lame gemelle, arco) estende questa classe con il suo moveset.

signal hit_landed(hit: HitData, hurtbox: Hurtbox)
signal attack_started(attack: AttackData)
signal sound_requested(sound: StringName)
## Il colpo è rimbalzato su un ostacolo (roccia, muro).
signal deflected(at: Vector2)

## Posa del corpo di chi impugna l'arma, per scegliere il fotogramma dello sprite.
enum Pose { FREE, WINDUP, STRIKE, RECOVER }

var data: WeaponData
var rng: RandomNumberGenerator
## Stamina di chi impugna l'arma (la imposta il giocatore). Le mosse con
## `stamina_cost` la consumano; se è null le mosse sono gratis (es. nei test).
var stamina: Stamina


func setup(p_data: WeaponData, p_rng: RandomNumberGenerator) -> void:
	data = p_data
	rng = p_rng


## Direzione di mira aggiornata dal giocatore ogni frame.
func set_aim(_direction: Vector2) -> void:
	pass


func press_attack() -> void:
	pass


func press_heavy() -> void:
	pass


func release_heavy() -> void:
	pass


## True mentre l'arma sta eseguendo una mossa e il giocatore non può agire liberamente.
func is_busy() -> bool:
	return false


## True se in questo momento una schivata può interrompere la mossa.
func can_dodge_cancel() -> bool:
	return true


## Moltiplicatore della velocità di camminata (es. lento mentre carichi).
func move_speed_multiplier() -> float:
	return 1.0


## Velocità extra da applicare al giocatore (passo in avanti dei colpi).
func lunge_velocity() -> Vector2:
	return Vector2.ZERO


## Interrompe qualsiasi mossa (giocatore colpito, schivata).
func cancel() -> void:
	pass


## Vista 3/4: true se in questo momento l'arma va disegnata dietro a chi la impugna.
func is_behind_user() -> bool:
	return false


## Animazione del corpo per la mossa in corso: &"slash", &"backslash" o &"thrust".
func body_animation() -> StringName:
	return &"slash"


## Posa del corpo in questo momento (FREE = cammina o sta fermo normalmente).
func pose() -> Pose:
	return Pose.FREE


## Avanzamento (0..1) della fase corrente della posa: serve a scegliere il fotogramma giusto.
func pose_progress() -> float:
	return 0.0


## Livello di carica corrente (0 = nessuna carica). Usato dall'HUD.
func charge_level() -> int:
	return 0
