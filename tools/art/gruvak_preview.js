// Prova di stile: il Gruvak disegnato in codice con Codixel (.claude/skills/codixel).
// Design originale; ispirazione generale (non ricalco): cinghiale massiccio con gobba di setole,
// corazza a placche con spuntoni, grandi zanne.
// Uso: node tools/art/gruvak_preview.js [uscita.png]  (solo anteprima, non è ancora un asset del gioco)
const P = require("../../.claude/skills/codixel/core/pixel.js");
const W = 96, H = 72;
const C = P.col;
const plate = P.hueRamp(6, { hue: 220, shift: 35, sat: 0.14, light: [0.1, 0.56] });
const spike = P.hueRamp(4, { hue: 40, shift: 30, sat: 0.25, light: [0.3, 0.85] });
const bone = P.hueRamp(5, { hue: 45, shift: 30, sat: 0.3, light: [0.42, 0.94] });
const hoof = P.hueRamp(3, { hue: 250, shift: 20, sat: 0.15, light: [0.07, 0.22] });
const mane = P.hueRamp(4, { hue: 15, shift: 30, sat: 0.3, light: [0.06, 0.26] });

function draw(rage = false, o = {}) {
  const b = new P.Buf(W, H);
  const F = rage ? P.hueRamp(7, { hue: 4, shift: 40, sat: 0.55, light: [0.1, 0.55] }) : P.hueRamp(7, { hue: 24, shift: 22, sat: 0.42, light: [0.1, 0.52] });
  const Ff = F.slice(0, 5);
  // coda sottile con ciuffo
  for (let i = 0; i < 9; i++) { const x = 14 - i, y = 38 + Math.round(i * 0.9 + Math.sin(i * 0.5)); b.pset(x, y, C(F[2])); }
  b.rect(4, 46, 3, 3, C(mane[1]));
  // zampe lontane
  P.solid(b, [P.cap(26, 46, 28, 54, 3.4, 2.6), P.cap(28, 54, 27, 61, 2.6, 2.2)], Ff);
  P.solid(b, [P.cap(62, 46, 66, 54, 3.8, 2.8), P.cap(66, 54, 66, 61, 2.8, 2.4)], Ff);
  // corpo: posteriore più piccolo, gobba enorme sulle spalle, testa bassa in avanti
  P.solid(b, [P.ell(24, 40, 11, 10), P.ell(38, 40, 16, 12), P.ell(54, 34, 16, 16), P.cap(64, 42, 78, 50, 9, 6)], F, { k: 1.8 });
  // gobba di setole scure: ciocche a punta sul profilo superiore
  const R = P.rng(11);
  for (let x = 30; x <= 70; x++) {
    let top = -1; for (let y = 0; y < H; y++) if (b.get(x, y) >>> 24) { top = y; break; }
    if (top < 0) continue;
    const t = (x - 30) / 40, len = Math.round(4 + 10 * Math.sin(Math.PI * Math.min(1, t * 1.15)) + R() * 3);
    for (let k = 0; k < len; k++) b.pset(x - Math.round(k * 0.45), top - k + 2, C(mane[k < 2 ? 1 : k < len - 2 ? 0 : (x % 3 ? 0 : 2)]));
    for (let k = 0; k < 4; k++) b.pset(x, top + 2 + k, C(mane[k < 2 ? 1 : 2]));
  }
  // grugno
  P.solid(b, [P.ell(81, 51, 5, 4.5)], P.hueRamp(5, { hue: 10, shift: 40, sat: 0.3, light: [0.2, 0.6] }), { k: 0.8 });
  // zampe vicine: più slanciate, gomito marcato
  P.solid(b, [P.cap(22, 46, 20, 55, 4.4, 3), P.cap(20, 55, 21, 63, 3, 2.6)], F);
  P.solid(b, [P.cap(56, 46, 54, 55, 5, 3.2), P.cap(54, 55, 56, 63, 3.2, 2.8)], F);
  for (const [x, y] of [[27, 61], [66, 61], [21, 63], [56, 63]]) { b.rect(x - 3, y, 6, 2, C(hoof[1])); b.pset(x - 3, y + 1, C(hoof[0])); }
  // corazza dorsale: placche ossee sovrapposte con spuntoni
  if (!o.backBroken) {
    const plates = [[21, 33, 6, 4, -0.4], [30, 31, 7, 4.5, -0.2], [39, 30, 7, 4.5, 0], [47, 31, 6, 4, 0.25]];
    for (const [x, y, rx, ry, rot] of plates) {
      const pb = new P.Buf(W, H);
      P.solid(pb, [P.ell(x, y, rx, ry, rot)], plate, { k: 0.5, gloss: 0.35 });
      const po = P.selout(pb, C(plate[2]), C(plate[0]));
      for (let yy = 0; yy < H; yy++) for (let xx = 0; xx < W; xx++) { const c = po.get(xx + 1, yy + 1); if (c >>> 24) b.pset(xx, yy, c); }
      // spuntone curvo all'indietro
      const sp = [[x, y - ry], [x, y - ry - 1], [x, y - ry - 2], [x - 1, y - ry - 3], [x - 1, y - ry - 4], [x - 2, y - ry - 5], [x - 3, y - ry - 6]];
      sp.forEach(([sx, sy], i) => { b.pset(sx, sy, C(spike[Math.min(3, 1 + (i >> 1))])); if (i < 3) { b.pset(sx + 1, sy, C(spike[0])); b.pset(sx - 1, sy, C(spike[2])); } });
    }
  } else {
    P.solid(b, [P.ell(35, 30, 16, 6, -0.15)], P.hueRamp(5, { hue: 352, shift: 30, sat: 0.5, light: [0.25, 0.7] }), { k: 0.8 });
  }
  // zanne grandi, ricurve all'indietro e in alto
  const tusk = o.snoutBroken
    ? [[75, 55], [76, 56], [77, 56], [78, 56], [79, 55]]
    : [[74, 55], [75, 56], [76, 57], [77, 57], [78, 57], [79, 56], [80, 55], [81, 54], [82, 53], [82, 52], [82, 51], [82, 50], [81, 49], [81, 48], [80, 47], [79, 46]];
  tusk.forEach(([x, y], i) => { b.pset(x, y, C(bone[i < 3 ? 2 : i < 9 ? 3 : 4])); b.pset(x, y + 1, C(bone[i < 6 ? 0 : 1])); if (i > 4 && i < 13) b.pset(x + 1, y, C(bone[1])); if (i > 3 && i < 11) b.pset(x - 1, y, C(bone[4])); });
  b.pset(85, 50, C([30, 12, 12])); b.pset(85, 52, C([30, 12, 12]));
  // occhio sotto l'arcata
  b.pset(71, 43, C([20, 8, 10])); b.pset(72, 43, C(rage ? [255, 90, 40] : [235, 190, 70])); for (let x = 70; x < 74; x++) b.pset(x, 42, C(F[0]));
  // orecchio
  P.solid(b, [P.cap(66, 35, 62, 30, 2.4, 1.2)], F);
  return P.selout(P.rimLight(b, F), C(F[1]), C(F[0]));
}
module.exports = { draw, W, H };
if (require.main === module) {
  const bg = (buf) => {
    const g = new P.Buf(buf.w + 12, buf.h + 8); g.rect(0, 0, g.w, g.h, C([74, 122, 60]));
    for (let y = 0; y < 4; y++) for (let x = 0; x < 64; x++) if (((x - 32) / 32) ** 2 + ((y - 1.5) / 2) ** 2 < 1) g.pset(x + 18, buf.h + y, C([52, 92, 48]));
    for (let y = 0; y < buf.h; y++) for (let x = 0; x < buf.w; x++) { const c = buf.get(x, y); if (c >>> 24) g.pset(x + 6, y + 4, c); }
    return g;
  };
  const n = draw(), r = draw(true), br = draw(false, { snoutBroken: true, backBroken: true });
  P.save(P.sheet([{ buf: bg(n), label: "1X" }, { buf: bg(n), label: "GRUVAK 4X", scale: 4 }, { buf: bg(r), label: "RABBIA", scale: 3 }, { buf: bg(br), label: "MUSO E CORAZZA ROTTI", scale: 3 }], { cols: 2 }), process.argv[2] || require("path").join(__dirname, "gruvak_preview.png"));
  console.log(P.colorCount(n).length, "colori", JSON.stringify(P.edgeCheck(n)));
}
