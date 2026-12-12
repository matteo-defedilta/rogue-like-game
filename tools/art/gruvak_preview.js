// Prova di stile: il Gruvak disegnato in codice con Codixel (.claude/skills/codixel).
// Uso: node tools/art/gruvak_preview.js [uscita.png]  (solo anteprima, non è ancora un asset del gioco)
const P = require("../../.claude/skills/codixel/core/pixel.js");
const W = 88, H = 64;
const plate = P.hueRamp(6, { hue: 215, shift: 40, sat: 0.16, light: [0.14, 0.8] });
const bone = P.hueRamp(5, { hue: 45, shift: 30, sat: 0.3, light: [0.4, 0.94] });
const hoof = P.hueRamp(3, { hue: 250, shift: 20, sat: 0.15, light: [0.07, 0.22] });
const snoutR = P.hueRamp(5, { hue: 8, shift: 40, sat: 0.35, light: [0.22, 0.66] });

function draw(rage = false, o = {}) {
  const b = new P.Buf(W, H);
  const F = rage ? P.hueRamp(7, { hue: 4, shift: 45, sat: 0.55, light: [0.1, 0.56] }) : P.hueRamp(7, { hue: 18, shift: 22, sat: 0.42, light: [0.09, 0.5] });
  const Ff = F.slice(0, 5);
  const C = P.col;
  // zampe lontane, tozze
  P.solid(b, [P.cap(30, 44, 31, 53, 4, 3.4)], Ff);
  P.solid(b, [P.cap(60, 44, 62, 53, 4.4, 3.6)], Ff);
  // corpo massiccio: posteriore basso, garrese alto e largo, testa bassa
  P.solid(b, [
    P.ell(24, 38, 13, 11), P.ell(38, 38, 17, 13), P.ell(52, 31, 15, 15),
    P.cap(60, 38, 73, 45, 10, 6),
  ], F, { k: 1.8 });
  // criniera scura sul collo
  for (let i = 0; i < 9; i++) { const x = 54 + i, y = 18 + Math.round(i * 0.9); for (let d = 0; d < 3; d++) b.pset(x + (d % 2), y + d, C(F[d === 0 ? 1 : 0])); }
  // grugno
  P.solid(b, [P.ell(76, 46, 5, 4.5)], snoutR, { k: 0.8 });
  // zampe vicine
  P.solid(b, [P.cap(22, 46, 21, 56, 4.8, 3.8)], F);
  P.solid(b, [P.cap(53, 46, 54, 56, 5.4, 4.2)], F);
  for (const [x, y, w] of [[31, 53, 7], [62, 53, 7], [21, 56, 8], [54, 56, 9]]) { b.rect(x - (w >> 1), y, w, 2, C(hoof[1])); b.pset(x, y, C(hoof[0])); }
  // setole: tratti scuri sul pelo
  const R = P.rng(7);
  for (let i = 0; i < 40; i++) { const x = 14 + Math.floor(R() * 52), y = 30 + Math.floor(R() * 16); const c = b.get(x, y); if (c >>> 24 && b.get(x, y + 1) >>> 24) { b.pset(x, y, C(F[1])); b.pset(x + 1, y + 1, C(F[1])); } }
  // corazza dorsale: placche separate con creste
  if (!o.backBroken) {
    const plates = [[17, 29, 6, 5, -0.5], [26, 25, 7, 6, -0.3], [35, 22, 7.5, 6.5, -0.15], [44, 20, 7.5, 6.5, 0], [52, 21, 6.5, 6, 0.2]];
    for (const [x, y, rx, ry, rot] of plates) {
      const pb = new P.Buf(W, H);
      P.solid(pb, [P.ell(x, y, rx, ry, rot)], plate, { k: 0.5, gloss: 0.4 });
      const po = P.selout(pb, C(plate[2]), C(plate[0]));
      for (let yy = 0; yy < H; yy++) for (let xx = 0; xx < W; xx++) { const c = po.get(xx + 1, yy + 1); if (c >>> 24) b.pset(xx, yy, c); }
      b.pset(x, y - ry + 1, C(plate[5])); b.pset(x, y - ry, C(plate[4])); b.pset(x - 1, y - ry + 1, C(plate[4])); b.pset(x, y - ry - 1, C(plate[3]));
    }
  } else {
    // schiena scoperta: carne viva, punto debole
    P.solid(b, [P.ell(35, 27, 18, 6, -0.25), P.ell(48, 22, 9, 6)], P.hueRamp(5, { hue: 352, shift: 30, sat: 0.5, light: [0.25, 0.7] }), { k: 0.8 });
  }
  // zanne ricurve verso l'alto
  const T = (pts, c) => pts.forEach(([x, y], i) => b.pset(x, y, C(bone[Math.min(4, 1 + (i >> 1))])));
  if (!o.snoutBroken) {
    const tusk = [[70, 49], [71, 50], [72, 50], [73, 50], [74, 49], [75, 48], [76, 47], [76, 46], [76, 45], [75, 44], [75, 43]];
    tusk.forEach(([x, y], i) => { b.pset(x, y, C(bone[i < 3 ? 2 : i < 8 ? 3 : 4])); b.pset(x, y + 1, C(bone[i < 6 ? 0 : 1])); if (i > 4) b.pset(x - 1, y, C(bone[2])); });
  } else {
    T([[71, 49], [72, 49], [73, 48]]); T([[72, 50], [73, 50], [74, 49], [75, 48]]);
  }
  b.pset(80, 45, C(snoutR[0])); b.pset(80, 47, C(snoutR[0]));
  // occhio piccolo e cattivo, sotto un'arcata
  b.pset(66, 37, C([20, 8, 10])); b.pset(67, 37, C(rage ? [255, 90, 40] : [235, 190, 70])); b.pset(66, 36, C(F[0])); b.pset(67, 36, C(F[0])); b.pset(68, 36, C(F[1]));
  // orecchio
  P.solid(b, [P.cap(60, 27, 57, 21, 2.6, 1.2)], F);
  return P.selout(P.rimLight(b, F), C(F[1]), C(F[0]));
}
module.exports = { draw, W, H };
if (require.main === module) {
  const bg = (buf) => { const g = new P.Buf(buf.w + 12, buf.h + 8); g.rect(0, 0, g.w, g.h, P.col([74, 122, 60])); for (let y = 0; y < 3; y++) for (let x = 0; x < 56; x++) if (((x - 28) / 28) ** 2 + ((y - 1) / 1.6) ** 2 < 1) g.pset(x + 16, buf.h + 1 + y, P.col([52, 92, 48])); for (let y = 0; y < buf.h; y++) for (let x = 0; x < buf.w; x++) { const c = buf.get(x, y); if (c >>> 24) g.pset(x + 6, y + 4, c); } return g; };
  const n = draw(), r = draw(true), br = draw(false, { snoutBroken: true, backBroken: true });
  // confronto opzionale col placeholder LPC (PNG 1x composto a parte)
  const fs = require("fs"), path = require("path"), lpcFile = path.join(__dirname, "gruvak_lpc_1x.png");
  const lpc = fs.existsSync(lpcFile) ? P.load(lpcFile) : new P.Buf(8, 8);
  P.save(P.sheet([{ buf: bg(n), label: "1X" }, { buf: lpc, label: "LPC 1X" }, { buf: bg(n), label: "GRUVAK 4X", scale: 4 }, { buf: lpc, label: "LPC ATTUALE 4X", scale: 4 }, { buf: bg(r), label: "RABBIA", scale: 3 }, { buf: bg(br), label: "MUSO E CORAZZA ROTTI", scale: 3 }], { cols: 2 }), process.argv[2] || require("path").join(__dirname, "gruvak_preview.png"));
  console.log(P.colorCount(n).length, "colori", JSON.stringify(P.edgeCheck(n)));
}
