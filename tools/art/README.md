# Arte: dal modello 3D alla pixel art

Gli sprite dei mostri si ottengono da un **modello 3D di riferimento** con licenza libera:
lo si posa e lo si renderizza in Blender, poi Codixel converte i render in pixel art.
È come fare uno "screenshot" del modello da quattro lati per ogni fotogramma e poi ridurlo a pixel.

## Gruvak

**Modello:** "War Boar, rigged four-legged walk cycle" di almighty3d su Sketchfab
(UID `fff2f96a046e4938931eee8ea897775a`, CC BY 4.0, generato con Tripo AI). Vedi `CREDITS.md`.
Il modello e i render non stanno nel repo: si scaricano da Sketchfab (account gratuito) con
l'addon "MCP for Blender" (libreria Sketchfab attiva) o dal sito.

### 1. Render in Blender (5.1)

- Fotocamera **ortografica** (`ortho_scale` 2.9), inclinata di **35°** sul pavimento, distanza 6,
  puntata su (0, 0, 0.6). Render 640×480, sfondo trasparente, Eevee, vista "Standard".
- Luci: un sole principale (energia 4.5) e una luce di contorno (2.5); mondo a 0.35.
- Le quattro direzioni si ottengono ruotando fotocamera e luci attorno al modello
  (destra 0°, giù 90°, sinistra 180°, su −90°): la luce resta uguale rispetto alla vista.
- **Strati per le parti rompibili:** due attributi sui vertici della mesh marcano la corazza
  (`armor`, un box sulla schiena) e le zanne (`tusk`). Per ogni fotogramma si fanno tre render
  con materiali diversi:
  - `body`: tutto il cinghiale; la corazza diventa carne rosso scuro (il punto debole scoperto),
    le zanne sono trasparenti;
  - `snout`: solo le zanne, il resto "holdout" (buca l'immagine dove copre);
  - `back`: solo la corazza, il resto holdout.
- Animazioni (pose sullo scheletro del modello):
  - `stand`: 1 fotogramma (posa di riposo);
  - `walk`: 8 fotogrammi presi dal ciclo `walk` del modello (frame 1, 9, 16, 24, 31, 39, 47, 54);
  - `attack`: 6 pose (neutra, testa giù −30°, −45°, colpo verso l'alto +25° con torsione, +35°, ritorno);
  - `die`: 4 pose in cui il corpo rotola su un fianco (12°, 40°, 72°, 90°), ricentrato sul pavimento.
- File: `{strato}_{animazione}_{direzione}_{i}.png`, es. `body_walk_left_3.png`.

### 2. Conversione in pixel art

```bash
node tools/art/gruvak_sprites.js <cartella render> [cartella anteprime]
```

Scrive `assets/sprites/gruvak/gruvak_{body,snout,back}_{stand,walk,attack,die}.png`.
Tutti i fotogrammi usano la stessa griglia (3.5 pixel di render per pixel di sprite, fotogrammi
152×152) e la stessa palette di 32 colori, così gli strati combaciano e il punto d'appoggio
`FOOT` in `scripts/monsters/gruvak_visual.gd` vale per tutti.
