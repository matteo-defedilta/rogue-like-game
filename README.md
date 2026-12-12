# Rogue-like Hunt (titolo provvisorio)

Roguelike action 2D dall'alto in cui ogni run è una caccia: attraversi un bioma generato, rompi le parti dei mostri per ottenere materiali, abbatti il boss e forgi armi migliori per la caccia successiva. Ispirato a Hades, The Binding of Isaac e Monster Hunter. Piattaforma: PC/Steam.

- Design: [docs/GDD.md](docs/GDD.md)
- Convenzioni e architettura: [CLAUDE.md](CLAUDE.md)

## Come aprirlo

1. Scarica **Godot 4.8 stable** (versione standard, non .NET) da <https://godotengine.org/download>. È un eseguibile singolo, non serve installarlo.
2. Avvia Godot → **Importa** → seleziona `project.godot` in questa cartella.
3. Premi **F5** (o il pulsante ▶ in alto a destra).

Si apre l'**arena del prototipo (M1)**: tu con lo spadone contro il Gruvak.

| Comando | Tastiera e mouse | Gamepad |
|---|---|---|
| Muoviti | WASD o frecce | Stick sinistro |
| Mira | Mouse | Direzione di movimento |
| Fendente e combo (L-L-L, L-L-R, L-R) | Clic sinistro | X / Quadrato |
| Colpo caricato (tieni premuto, rilascia) | Clic destro | Y / Triangolo |
| Schivata | Spazio | A / Croce |
| Pozione | R | Dorsale sinistro (LB) |
| Pausa | Esc | Start |

Leggi i segnali rossi a terra, fai sbattere il Gruvak contro le rocce e punisci le aperture. A fine caccia il bottino finisce nel magazzino: dal pulsante **Laboratorio dati** puoi vederlo e forgiare armi, poi tornare a caccia.

## Test

```bash
godot --headless --path . -s res://tests/run_tests.gd
```
