# Crediti e licenze degli asset

Ogni asset di terze parti usato nel gioco va annotato qui: **cosa**, **autore**, **fonte** e **licenza**.
Si usano solo asset con licenza libera anche per uso commerciale (preferibilmente CC0).

## Grafica

| Asset | Autore | Fonte | Licenza |
|---|---|---|---|
| Tutte le forme (cacciatore, Gruvak, rocce, arena, effetti) | Progetto (disegnate da codice con `_draw()`) | `scripts/` | Del progetto |

Fino alla milestone M3 la grafica è fatta di placeholder geometrici (vedi CLAUDE.md e GDD sezione 14).

## Audio

| Asset | Autore | Fonte | Licenza |
|---|---|---|---|
| Effetti sonori in `assets/audio/sfx/` | Progetto, sintesi procedurale | `tools/generate_sfx.py` | CC0 1.0 |

I suoni sono generati da zero (rumore filtrato e oscillatori), senza campioni esterni.
Per rigenerarli: `python3 tools/generate_sfx.py` (serve `numpy`).

## Fonti consigliate per asset futuri

- [Kenney](https://kenney.nl/assets): CC0, ottimi pacchetti audio (*Impact Sounds*, *RPG Audio*) e UI.
- [OpenGameArt](https://opengameart.org): filtrare per licenza CC0 (alcuni asset sono CC-BY o GPL: controllare sempre).
- [Freesound](https://freesound.org): filtrare per CC0.
