# Crediti e licenze degli asset

Ogni asset di terze parti usato nel gioco va annotato qui: **cosa**, **autore**, **fonte** e **licenza**.
Si usano solo asset con licenza libera anche per uso commerciale (preferibilmente CC0).

## Grafica

| Asset | Autore | Fonte | Licenza |
|---|---|---|---|
| Cacciatore (sprite composto) | Autori LPC vari (elenco completo nel file crediti LPC) | [Universal LPC Spritesheet Character Generator](https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator) | CC-BY-SA 3.0 / GPL 3.0 (+ OGA-BY 3.0) |
| Gruvak ("LPC Wild Boar" con armatura) | Benjamin K. Smith (BenCreating), Daniel Eddeland (daneeklu), Lanea Zimmerman (Sharm); commissionato da Castelonia | [OpenGameArt](https://opengameart.org/content/lpc-wild-boar) | CC-BY-SA 3.0 / GPL 3.0 |
| Spada lunga in mano al cacciatore, con fendente, rovescio e affondo ("LPC extended weapon animations") | Johannes Sjölund (wulax), bluecarrot16; commissionato da castelonia | [OpenGameArt](https://opengameart.org/content/lpc-extended-weapon-animations) | OGA-BY 3.0 / CC-BY-SA 3.0 |
| Erba, terra, rocce, alberi, cespugli ("LPC Tile Atlas") | Casper Nilsson e autori LPC vari (`assets/sprites/lpc/terrain/Attribution.txt`) | [OpenGameArt](https://opengameart.org/content/lpc-tile-atlas) | CC-BY-SA 3.0 / GPL 3.0 |
| Effetti, telegrafi, alone della carica, onda d'urto, interfaccia | Progetto (disegnati da codice con `_draw()`) | `scripts/` | Del progetto |

Gli sprite LPC sono **placeholder**: autori e licenze di ogni strato sono in [`assets/sprites/lpc/CREDITS_LPC.md`](assets/sprites/lpc/CREDITS_LPC.md).
Si rigenerano con `python3 tools/build_lpc_sprites.py`. La licenza CC-BY-SA permette l'uso commerciale ma obbliga a
citare gli autori e a distribuire con la stessa licenza le modifiche a quelle immagini: per questo li sostituiremo con l'arte definitiva.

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
