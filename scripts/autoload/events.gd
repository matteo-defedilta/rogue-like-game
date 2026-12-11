extends Node
## Bus di eventi globale (autoload "Events").
## Solo per eventi che interessano sistemi lontani tra loro (UI, audio, salvataggi,
## statistiche). Tra nodi vicini usa segnali diretti: è più chiaro.

@warning_ignore_start("unused_signal")

signal run_started(seed: int)
signal run_ended(success: bool)
signal monster_killed(monster: MonsterData)
signal monster_part_broken(monster: MonsterData, part: MonsterPartData)
signal loot_collected(items: Array[ItemAmount])
signal weapon_crafted(weapon: WeaponData)

@warning_ignore_restore("unused_signal")
