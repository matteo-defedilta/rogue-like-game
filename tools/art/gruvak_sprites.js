// Converte i render 3D del Gruvak (Blender) negli sprite sheet pixel art del gioco, con Codixel.
//
// Uso: node tools/art/gruvak_sprites.js <cartella render> [cartella anteprime]
//   <cartella render> contiene i PNG 640x480 {strato}_{animazione}_{direzione}_{i}.png
//   renderizzati in Blender come spiega tools/art/README.md (strati: body, snout, back).
// Scrive assets/sprites/gruvak/gruvak_{strato}_{animazione}.png e, se indicata,
// un'anteprima con tutte le animazioni nella cartella anteprime.
//
// Tutti i fotogrammi usano la stessa griglia: stesso ritaglio, stessa scala e stessa palette.
// Così gli strati si sovrappongono al pixel e il punto d'appoggio (FOOT) è uguale ovunque.
"use strict";
const path = require("path");
const fs = require("fs");
const P = require("../../.claude/skills/codixel/core/pixel.js");

const SRC = process.argv[2];
const PREVIEW = process.argv[3];
if (!SRC) {
  console.error("uso: node tools/art/gruvak_sprites.js <cartella render> [cartella anteprime]");
  process.exit(1);
}
const OUT = path.join(__dirname, "../../assets/sprites/gruvak");

// Griglia: K pixel del render per ogni pixel dello sprite, fotogrammi quadrati di lato FRAME.
// Il centro del corpo a terra (origine del modello) nel render cade in (320, 348.47):
// con questo ritaglio finisce in FOOT = (76, 115.6) dentro il fotogramma (vedi gruvak_visual.gd).
const K = 3.5;
const FRAME = 152;
const X0 = 320 - (FRAME / 2) * K; // 54
const Y0 = 476 - FRAME * K; // -56: sopra c'è solo aria, serve a tenere il fotogramma quadrato
const COLORS = 32;

const LAYERS = ["body", "snout", "back"];
// Righe come negli sheet LPC: 0 su, 1 sinistra, 2 giù, 3 destra.
const DIRS = ["up", "left", "down", "right"];
const ANIMS = { stand: 1, walk: 8, attack: 6, die: 4 };

const load = (layer, anim, dir, i) => P.load(path.join(SRC, `${layer}_${anim}_${dir}_${i}.png`));

// Ritocchi di colore prima della riduzione: un po' più di contrasto sul pelo,
// metallo meno lucido (i riflessi del render diventano macchie bianche in pixel art).
function grade(c, layer) {
  let [r, g, b] = P.unpack(c);
  if (layer === "back") {
    const l = (r + g + b) / 3;
    const k = l > 150 ? (150 + (l - 150) * 0.45) / l : 1;
    (r *= k), (g *= k), (b *= k);
  } else {
    const f = (v) => P.clamp((v - 110) * 1.15 + 110, 0, 255);
    (r = f(r)), (g = f(g)), (b = f(b));
  }
  return [r, g, b];
}

// Media dei pixel opachi di ogni cella KxK; la cella resta vuota se è coperta meno di `cover`.
// Lascia un bordo di 1 pixel libero per il contorno (selout lo aggiunge intorno).
function shrink(buf, layer, cover = 0.4) {
  const n = FRAME - 2, o = new P.Buf(n, n);
  for (let ty = 0; ty < n; ty++)
    for (let tx = 0; tx < n; tx++) {
      let cnt = 0, tot = 0, r = 0, g = 0, b = 0;
      const ya = Math.floor(Y0 + (ty + 1) * K), yb = Math.floor(Y0 + (ty + 2) * K);
      const xa = Math.floor(X0 + (tx + 1) * K), xb = Math.floor(X0 + (tx + 2) * K);
      for (let y = ya; y < yb; y++)
        for (let x = xa; x < xb; x++) {
          tot++;
          if (x < 0 || y < 0 || x >= buf.w || y >= buf.h) continue;
          const c = buf.get(x, y);
          if (c >>> 24 < 128) continue;
          const [cr, cg, cb] = grade(c, layer);
          cnt++, (r += cr), (g += cg), (b += cb);
        }
      if (!tot || cnt / tot < cover) continue;
      o.pset(tx, ty, P.col([r / cnt, g / cnt, b / cnt]));
    }
  return o;
}

// Palette comune: si calcola su un campione di fotogrammi di tutti gli strati.
function buildPalette() {
  const samples = [];
  for (const layer of LAYERS) {
    for (const dir of DIRS) samples.push(shrink(load(layer, "stand", dir, 0), layer));
    samples.push(shrink(load(layer, "attack", "right", 3), layer));
    samples.push(shrink(load(layer, "die", "down", 3), layer));
  }
  const n = FRAME - 2, m = new P.Buf(n * samples.length, n);
  samples.forEach((s, k) => {
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) m.px[y * m.w + k * n + x] = s.px[y * n + x];
  });
  return P.quantize(m, COLORS).palette;
}

const pal = buildPalette();
const byLight = pal.slice().sort((a, b) => P.toHsl(a)[2] - P.toHsl(b)[2]);
const LINE_DARK = P.col(byLight[0]);
const LINE_LIT = P.col(byLight[3]);

function pixelate(layer, anim, dir, i) {
  let q = P.quantize(shrink(load(layer, anim, dir, i), layer), COLORS, { palette: pal, dither: true }).buf;
  q = P.cleanup(q, { tol: 20 });
  return P.selout(q, LINE_LIT, LINE_DARK);
}

fs.mkdirSync(OUT, { recursive: true });
const frames = {}; // frames[layer][anim][row][col]
for (const layer of LAYERS) {
  frames[layer] = {};
  for (const [anim, count] of Object.entries(ANIMS)) {
    const rows = DIRS.map((dir) => Array.from({ length: count }, (_, i) => pixelate(layer, anim, dir, i)));
    frames[layer][anim] = rows;
    // "stand" ha una sola riga con le quattro direzioni come colonne (come lo sheet LPC che sostituisce).
    const grid = anim === "stand" ? [rows.map((r) => r[0])] : rows;
    const sheet = new P.Buf(FRAME * grid[0].length, FRAME * grid.length);
    grid.forEach((row, ry) => row.forEach((f, cx) => {
      for (let y = 0; y < FRAME; y++) for (let x = 0; x < FRAME; x++) {
        const c = f.px[y * FRAME + x];
        if (c >>> 24) sheet.px[(ry * FRAME + y) * sheet.w + cx * FRAME + x] = c;
      }
    }));
    P.save(sheet, path.join(OUT, `gruvak_${layer}_${anim}.png`));
  }
}
console.log(`palette: ${pal.length} colori, fotogramma ${FRAME}x${FRAME}`);

if (PREVIEW) {
  // Anteprima: strati sovrapposti su un prato, ogni animazione nelle quattro direzioni.
  fs.mkdirSync(PREVIEW, { recursive: true });
  const stack = (anim, r, c, skip = []) => {
    const g = new P.Buf(FRAME, FRAME);
    g.rect(0, 0, FRAME, FRAME, P.col([74, 122, 60]));
    for (const layer of LAYERS) {
      if (skip.includes(layer)) continue;
      const f = frames[layer][anim][r][c];
      for (let k = 0; k < f.px.length; k++) if (f.px[k] >>> 24) g.px[k] = f.px[k];
    }
    return g;
  };
  for (const [anim, count] of Object.entries(ANIMS)) {
    const items = [];
    for (let r = 0; r < 4; r++) for (let c = 0; c < count; c++) items.push({ buf: stack(anim, r, c), label: `${DIRS[r].toUpperCase()} ${c}`, scale: 2 });
    P.save(P.sheet(items, { cols: count }), path.join(PREVIEW, `gruvak_${anim}.png`));
    if (count > 1)
      for (const r of [1, 2]) {
        const gif = P.gif(Array.from({ length: count }, (_, c) => stack(anim, r, c)), { delay: anim === "walk" ? 70 : 140, scale: 3 });
        fs.writeFileSync(path.join(PREVIEW, `gruvak_${anim}_${DIRS[r]}.gif`), gif);
      }
  }
  const broken = [
    { buf: stack("stand", 3, 0), label: "INTERO", scale: 3 },
    { buf: stack("stand", 3, 0, ["snout"]), label: "SENZA ZANNE", scale: 3 },
    { buf: stack("stand", 3, 0, ["back"]), label: "SENZA CORAZZA", scale: 3 },
  ];
  P.save(P.sheet(broken, { cols: 3 }), path.join(PREVIEW, "gruvak_parti.png"));
}
