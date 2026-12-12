# Crediti e licenze degli asset

Ogni asset di terze parti usato nel gioco va annotato qui: **cosa**, **autore**, **fonte** e **licenza**.
Si usano solo asset con licenza libera anche per uso commerciale (preferibilmente CC0).

## Grafica

| Asset | Autore | Fonte | Licenza |
|---|---|---|---|
| Cacciatore (sprite composto) | Autori LPC vari (elenco completo nel file crediti LPC) | [Universal LPC Spritesheet Character Generator](https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator) | CC-BY-SA 3.0 / GPL 3.0 (+ OGA-BY 3.0) |
| Gruvak (`assets/sprites/gruvak/`), pixel art ricavata da render del modello 3D "War Boar, rigged four-legged walk cycle" (modificato: corazza ricolorata, strati per parte, pose) | almighty3d (modello generato con Tripo AI) | [Sketchfab](https://sketchfab.com/3d-models/fff2f96a046e4938931eee8ea897775a) | CC BY 4.0 |
| Vecchio Gruvak placeholder ("LPC Wild Boar" con armatura, `assets/sprites/lpc/gruvak/`, non più usato in gioco) | Benjamin K. Smith (BenCreating), Daniel Eddeland (daneeklu), Lanea Zimmerman (Sharm); commissionato da Castelonia | [OpenGameArt](https://opengameart.org/content/lpc-wild-boar) | CC-BY-SA 3.0 / GPL 3.0 |
| Erba, terra, rocce, alberi, cespugli ("LPC Tile Atlas") | Casper Nilsson e autori LPC vari (`assets/sprites/lpc/terrain/Attribution.txt`) | [OpenGameArt](https://opengameart.org/content/lpc-tile-atlas) | CC-BY-SA 3.0 / GPL 3.0 |
| Effetti, telegrafi, lama dello spadone, interfaccia | Progetto (disegnati da codice con `_draw()`) | `scripts/` | Del progetto |

Gli sprite LPC sono **placeholder**: autori e licenze di ogni strato sono in [`assets/sprites/lpc/CREDITS_LPC.md`](assets/sprites/lpc/CREDITS_LPC.md).
Si rigenerano con `python3 tools/build_lpc_sprites.py`. La licenza CC-BY-SA permette l'uso commerciale ma obbliga a
citare gli autori e a distribuire con la stessa licenza le modifiche a quelle immagini: per questo li sostituiremo con l'arte definitiva.

**Contenuti generati con IA:** il modello 3D del Gruvak è stato generato con Tripo AI e la sua
conversione in pixel art è fatta con script (Codixel). Su Steam va dichiarato nel questionario sui contenuti IA.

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
