# Rogue-like Hunt (titolo provvisorio)

Roguelike action 2D dall'alto in cui ogni run è una caccia: attraversi un bioma generato, rompi le parti dei mostri per ottenere materiali, abbatti il boss e forgi armi migliori per la caccia successiva. Ispirato a Hades, The Binding of Isaac e Monster Hunter. Piattaforma: PC/Steam.

- Design: [docs/GDD.md](docs/GDD.md)
- Convenzioni e architettura: [CLAUDE.md](CLAUDE.md)

## Come aprirlo

1. Scarica **Godot 4.8 stable** (versione standard, non .NET) da <https://godotengine.org/download>. È un eseguibile singolo, non serve installarlo.
2. Avvia Godot → **Importa** → seleziona `project.godot` in questa cartella.
3. Premi **F5** (o il pulsante ▶ in alto a destra).

Si apre il **Laboratorio dati**: simula cacce al Gruvak, guarda cosa droppa, prova la fortuna e forgia armi con i materiali. Il gameplay vero arriva con la milestone M1.

## Test

```bash
godot --headless --path . -s res://tests/run_tests.gd
```
