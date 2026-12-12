# CLAUDE.md

Guida per Claude (e per chiunque sviluppi questo progetto). Leggila prima di ogni modifica.

## Il progetto

Roguelike action 2D dall'alto (stile Hades / The Binding of Isaac) fuso con il ciclo di Monster Hunter: cacce a mostri, materiali, forgia di armi, progressione permanente e alta rigiocabilità. Solo PC/Steam.

- Design completo: [`docs/GDD.md`](docs/GDD.md). È la fonte di verità sul **cosa**; questo file spiega il **come**.
- Matteo (proprietario) è uno sviluppatore web esperto ma nuovo al game dev. Spiega le scelte specifiche dei giochi o di Godot in modo semplice, con paragoni al web quando aiutano.
- Claude scrive la maggior parte del codice. Matteo prova le build in Godot e dà feedback sul feeling di gioco.

## Stack

- **Godot 4.8 stable**, linguaggio **GDScript** con tipizzazione statica.
- Renderer **Compatibility** (OpenGL): il più leggero e compatibile per un gioco 2D. Si può passare a Forward+ se serviranno effetti avanzati.
- Risoluzione di base 1920×1080, stretch `canvas_items`, aspect `expand`.
- Nessun plugin esterno per ora.

## Comandi

```bash
# Importa il progetto (genera la cache .godot/ e i file .uid)
godot --headless --path . --import

# Test (uscita 1 se qualcosa fallisce)
godot --headless --path . -s res://tests/run_tests.gd

# Avvio rapido senza finestra per scovare errori di caricamento
godot --headless --path . --quit-after 30

# Prova di fumo del combattimento: un bot gioca una caccia intera e stampa un resoconto
# argomenti: secondi massimi, seed della caccia
godot --headless --path . --fixed-fps 60 -s res://tests/smoke/combat_bot.gd -- 240 1

# Rigenera gli effetti sonori placeholder (serve numpy)
python3 tools/generate_sfx.py

# Sprite del Gruvak: converte i render di Blender in pixel art (serve Node; procedura in tools/art/README.md)
node tools/art/gruvak_sprites.js <cartella render> [cartella anteprime]

# Riscarica e ricompone gli sprite placeholder LPC (serve Pillow; rete verso github.com e opengameart.org)
python3 tools/build_lpc_sprites.py
```

Prima di aprire una PR: i test passano e l'avvio headless non stampa `ERROR` o `SCRIPT ERROR`.

## Struttura delle cartelle

```
data/                 Contenuti del gioco come Resource .tres (solo dati, niente logica)
  items/              un file per oggetto/materiale (ItemData)
  monsters/           un file per mostro (MonsterData, con loot e parti)
  weapons/            un file per arma (WeaponData, con ricetta)
  attacks/            un file per mossa (AttackData: tempi, area, potenza), del giocatore o dei mostri
scripts/
  core/               enum e costanti condivise (GameEnums, Palette)
  data/               classi Resource che descrivono i contenuti
  autoload/           singleton globali (Events, Database, Profile)
  systems/            logica pura e testabile (Inventory, Crafting, Stamina, DamageCalc, PartTracker...)
  components/         nodi riutilizzabili da comporre nelle scene (Health, Hitbox, Hurtbox, camera, suoni...)
  combat/             armi impugnate (WeaponController e sottoclassi) e HitData
  player/ monsters/   script delle entità (Player, Monster, Gruvak) e dei loro disegni
  rooms/ ui/ pickups/ script di arena, interfaccia e oggetti a terra
  debug/              strumenti di sviluppo
scenes/
  player/ monsters/ weapons/ rooms/ ui/ pickups/ hub/ debug/
assets/
  sprites/ audio/ fonts/ shaders/
tests/
  run_tests.gd        runner minimale
  unit/test_*.gd      test (estendono TestCase)
  smoke/              bot che gioca una caccia (prova di fumo, non fa parte dei test unitari)
tools/                script di supporto fuori da Godot (es. generatore di suoni)
  art/                script Node che disegnano sprite con Codixel (e README della pipeline Blender)
.claude/skills/codixel/  skill Codixel (MIT): pixel art scritta in codice, vedi UPSTREAM.md
docs/                 GDD e altri documenti di design
CREDITS.md            fonti e licenze di ogni asset
```

## Architettura

### 1. Data-driven: i contenuti sono dati
Mostri, oggetti, armi (e poi armature, biomi, Istinti) sono **Resource** salvate come `.tres` in `data/`. Pensale come record JSON tipizzati e modificabili dall'Inspector di Godot.
- Aggiungere un contenuto = aggiungere un file `.tres`. Il codice non va toccato.
- La classe in `scripts/data/` definisce solo campi e piccoli metodi di calcolo (es. `LootTable.roll`).
- Le scene (sprite, animazioni, IA) sono collegate dai dati tramite campi `scene: PackedScene`.
- Ogni contenuto ha un `id: StringName` unico e stabile, usato nei salvataggi. **Non rinominare un id** già usato: si rompono i salvataggi.

### 2. Autoload (singleton globali)
Sono l'equivalente di servizi globali. Pochi e con responsabilità chiare:

| Autoload | Ruolo |
|---|---|
| `Events` | Bus di segnali tra sistemi lontani (UI, audio, statistiche). Tra nodi vicini usa segnali diretti. |
| `Database` | Carica `data/` all'avvio e fornisce lookup per id (`Database.get_item(&"gruvak_hide")`). Sola lettura. |
| `Profile` | Progressione permanente: magazzino, lire (la moneta del gioco, `coins` nel codice), armi possedute. Salva/carica JSON in `user://`. |

Non aggiungere autoload senza un motivo forte: lo stato globale rende difficile testare.

### 3. Scene e composizione
- Un'entità (giocatore, mostro) è una scena composta da **componenti** riutilizzabili (`HealthComponent`, `Hitbox`, `Hurtbox`, `StateMachine`) invece di ereditarietà profonda.
- Regola d'oro: **chiama verso il basso, segnala verso l'alto.** Un padre chiama i metodi dei figli; un figlio emette segnali e non conosce il padre.
- La logica di gioco che non ha bisogno di nodi va in `scripts/systems/` come classi `RefCounted` o funzioni statiche, così si testa senza avviare scene.

### 4. Salvataggi
- JSON in `user://profile.json`, con campo `version`. Se cambia il formato, incrementa `SAVE_VERSION` e aggiungi la migrazione in `Profile.load_dict`.
- Si salvano solo id e numeri, mai Resource intere.

### 5. Casualità
- Ogni funzione casuale riceve un `RandomNumberGenerator` come parametro. Così una run è riproducibile da un seed (utile per debug, bug report e cacce settimanali).

### 6. Combattimento: Hitbox e Hurtbox
- **Hitbox** = "zona che fa male" (lama, carica, eruzione). Si attiva con un `HitData` e colpisce ogni bersaglio una volta per attivazione.
- **Hurtbox** = "zona che può essere colpita". Un mostro ne ha una per il corpo e una per ogni parte rompibile (`part_id` uguale all'id in `MonsterData.parts`). Se un colpo ne tocca più di una, vince quella con `hit_priority` più alto.
- Il danno grezzo lo calcola chi attacca (`DamageCalc.weapon_hit`), i moltiplicatori di parte ed elemento li applica chi riceve (`DamageCalc.damage_to_monster`).
- I tempi delle mosse (startup, active, recovery) stanno nei `.tres` di `data/attacks/`: si tarano senza toccare il codice.
- I nodi di gioco non suonano e non scuotono la camera da soli: emettono segnali (`sound_requested`, `attack_landed`...) e l'arena li collega a `SfxPlayer`, `GameCamera` e `GameFeel`.

### 7. Vista 3/4 obliqua
- Il gioco vive sul **pavimento**: `position`, collisioni, Hitbox e Hurtbox sono tutte sul piano 2D. Non spostare mai una forma di collisione per farla "combaciare" col disegno.
- Gli sprite hanno il loro "punto d'appoggio" (i piedi) sull'origine del nodo: vedi `LpcSheet.make_sprite`. Usa il filtro `nearest` per la pixel art.
- Solo il disegno aggiunge l'altezza: `Oblique.lift(punto, quota)` sposta un punto verso l'alto dello schermo, `Oblique.draw_prism` disegna un volume estruso dal suo ingombro a terra, `Oblique.draw_shadow` l'ombra.
- L'ordine di disegno tra entità lo fa lo **y-sort** del nodo `Entities` (chi sta più in basso sullo schermo è davanti). Dentro un'entità, i pezzi si disegnano dal più lontano al più vicino.
- La mira col mouse parte dal busto (`Player.AIM_HEIGHT`), non dai piedi.

### Layer di collisione (2D physics)
| # | Nome | Uso |
|---|---|---|
| 1 | world | muri, ostacoli |
| 2 | player | corpo del giocatore |
| 3 | monsters | corpo dei mostri |
| 4 | player_hitbox | colpi del giocatore |
| 5 | monster_hitbox | colpi dei mostri |
| 6 | pickups | oggetti raccoglibili |

### Input (azioni già definite in project.godot)
`move_left/right/up/down`, `attack`, `heavy_attack`, `dodge`, `special`, `use_item`, `interact`, `pause`. Ognuna ha tastiera/mouse e gamepad. Nel codice usa sempre i nomi delle azioni, mai tasti diretti.

## Stile del codice

- Segui la [GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html).
- **Tipizzazione statica ovunque**: `var hp: int`, `func f(x: float) -> void`, `Array[ItemData]`, `Dictionary[StringName, int]`. Il progetto segnala le dichiarazioni non tipizzate.
- File e cartelle in `snake_case`, `class_name` in `PascalCase`, segnali al passato (`monster_killed`), privati con `_` iniziale.
- Indentazione con **tab** (standard Godot).
- **Lingua:** identificatori (variabili, classi, id dei contenuti) sempre in inglese; commenti e documentazione in italiano. I testi del gioco andranno in file di traduzione (IT/EN) prima della beta.
- Enum condivisi in `GameEnums`: aggiungi valori **solo in fondo** (i `.tres` salvano gli enum come numeri).

## File di Godot: cosa fare e cosa no

- Commita `project.godot`, `.tscn`, `.tres`, `.gd`, `.gd.uid`, `*.import`. Non commitare `.godot/` (è cache).
- Scrivi i `.tres` in formato testo, mai `.res` binario: devono essere leggibili nelle PR.
- Per creare molte Resource è più sicuro uno script che usa `ResourceSaver.save` che scrivere `.tres` a mano.
- Non modificare a mano i `.uid` né gli id `ExtResource`/`SubResource` dentro i file di scena.
- Dopo aver creato script nuovi, esegui `--import` per far generare i `.uid`, e commitali.

## Come aggiungere contenuti

**Nuovo materiale:** crea `data/items/<id>.tres` (ItemData) con id, nome, descrizione, rarità, valore.

**Nuovo mostro:** crea `data/monsters/<id>.tres` (MonsterData) con statistiche, moltiplicatori elementali, `body_loot` e `parts` con il loro `break_loot`. Crea prima i materiali che usa.

**Nuova arma:** crea `data/weapons/<id>.tres` (WeaponData). Se è un potenziamento, imposta `upgrades_from` (stesso `weapon_type`) e una `recipe`. Imposta `scene` sulla scena del moveset del suo tipo (es. `scenes/weapons/greatsword.tscn`).

**Nuova mossa o ritocco di una mossa:** modifica o crea `data/attacks/<id>.tres` (AttackData). Per le mosse dei mostri `motion_value` moltiplica il `contact_damage` del mostro.

**Scena di un mostro:** estende `Monster`; ogni parte in `MonsterData.parts` deve avere una `Hurtbox` con lo stesso `part_id` (lo controlla `test_game_data.gd`).

Dopo ogni contenuto: esegui i test. `tests/unit/test_game_data.gd` controlla id duplicati, riferimenti vuoti e valori incoerenti.

## Flusso di lavoro

- Branch per ogni attività, PR piccole e con uno scopo solo, descritte in italiano.
- Ogni PR spiega **come provarla** in Godot (quale scena aprire, cosa premere, cosa aspettarsi).
- Le decisioni di design vanno nel GDD nella stessa PR che le implementa.
- Non cambiare i pilastri del GDD (sezione 2) senza l'approvazione di Matteo.
- Arte: pixel art disegnata da Claude con la skill Codixel (`.claude/skills/codixel`), mostri e personaggi a partire da un riferimento di Matteo (GDD sezione 14). Prima un'anteprima approvata, poi lo sprite sheet. Per i mostri il riferimento migliore è un modello 3D con licenza libera, renderizzato in Blender (`tools/art/README.md`). Finché uno sprite non è pronto restano i placeholder LPC (`assets/sprites/lpc/`). Ogni asset o riferimento esterno va in `CREDITS.md` con autore e licenza.
- Prima di dichiarare finito un lavoro: test verdi, avvio headless pulito, e per il gameplay uno screenshot o una descrizione di cosa si vede.

## Scena di avvio attuale

`scenes/rooms/hunt_arena.tscn`, l'arena del prototipo M1: il cacciatore con lo spadone contro il Gruvak. Dalla schermata finale si va al "Laboratorio dati" (`scenes/debug/data_lab.tscn`), che simula cacce, mostra il magazzino e permette di forgiare; da lì si torna all'arena. Saranno sostituite dal menu principale e dall'accampamento (M2).

Scorciatoie di debug nell'arena (solo build di sviluppo): **F6** cura e ricarica le pozioni, **F7** toglie 300 PV al mostro, **F1** mostra/nasconde i comandi.
