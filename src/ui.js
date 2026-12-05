// Pixel-art UI kit: notched panels, hard shadows, square pips. One "pixel" = 2 logical units.
export const FONT = '"Pixelify Sans", monospace';
export const C = { ink: 0x2f2236, cream: 0xf1dfb6, creamDark: 0xd9c394, creamLight: 0xfff3d6, gold: 0xc9a24a, plum: 0x6b4f8a, wood: 0x6b4a32 };
export const P = 2;

const shade = (c, f) => (((c >> 16 & 255) * f) << 16) | (((c >> 8 & 255) * f) << 8) | ((c & 255) * f);
const notch = (g, x, y, w, h, n) => { g.fillRect(x + n, y, w - 2 * n, h); g.fillRect(x, y + n, w, h - 2 * n); };

export function pixPanel(g, x, y, w, h, { fill = C.cream, pressed = false, shadow = true } = {}) {
  const n = P * 2;
  if (shadow && !pressed) { g.fillStyle(0x000000, 0.32); notch(g, x + P * 2, y + P * 2, w, h, n); }
  g.fillStyle(C.ink, 1); notch(g, x, y, w, h, n);
  g.fillStyle(fill, 1); notch(g, x + P, y + P, w - 2 * P, h - 2 * P, n - P);
  g.fillStyle(0xffffff, 0.35); g.fillRect(x + n, y + P, w - 2 * n, P);                 // top highlight
  g.fillStyle(shade(fill, 0.82), 1); g.fillRect(x + n, y + h - 2 * P, w - 2 * n, P);    // bottom shade
}

// Pixel text. Italic is ignored (pixel fonts have none). Rendered at 2x for the 2x camera zoom.
export function txt(scene, x, y, str, o = {}) {
  return scene.add.text(x, y, str, {
    fontFamily: FONT, fontSize: o.size || 16, color: o.color || '#2f2236',
    align: o.align || 'left', wordWrap: o.wrap ? { width: o.wrap } : undefined, lineSpacing: o.lineSpacing ?? 3,
    resolution: 2,
  }).setOrigin(o.ox ?? 0, o.oy ?? 0);
}

export function card(scene, x, y, w, h, o = {}) {
  const g = scene.add.graphics(); pixPanel(g, x, y, w, h, o); return g;
}

export function button(scene, x, y, w, label, onClick, o = {}) {
  const h = o.h || 46, c = scene.add.container(x, y), g = scene.add.graphics();
  const draw = (down) => { g.clear(); pixPanel(g, 0, down ? P : 0, w, h, { fill: o.fill ?? C.cream, pressed: down }); };
  draw(false);
  const t = txt(scene, w / 2, h / 2 - 1, label, { size: o.size || 16, align: 'center', ox: 0.5, oy: 0.5, wrap: w - 24 });
  const zone = scene.add.zone(0, 0, w, h).setOrigin(0).setInteractive({ useHandCursor: true });
  c.add([g, t, zone]);
  zone.on('pointerdown', () => { draw(true); t.y += P; });
  zone.on('pointerout', () => { draw(false); t.y = h / 2 - 1; });
  zone.on('pointerup', () => { draw(false); t.y = h / 2 - 1; onClick(); });
  c.setSize(w, h); c.label = t;
  return c;
}

// Square pip (filled or empty) for slot / bond indicators.
export function pip(g, x, y, filled, size = 8, color = C.plum) {
  g.fillStyle(C.ink, 1).fillRect(x, y, size, size);
  g.fillStyle(filled ? color : C.creamDark, 1).fillRect(x + P, y + P, size - 2 * P, size - 2 * P);
}

const STAR = ['..X..', '.XXX.', 'XXXXX', '.XXX.', '.X.X.'];
export function star(g, x, y, filled, s = 5) {
  STAR.forEach((row, j) => [...row].forEach((ch, i) => {
    if (ch === 'X') g.fillStyle(filled ? 0xe0a82e : C.creamDark, 1).fillRect(x + i * s, y + j * s, s, s);
  }));
}

export function frame(scene) {
  const cam = scene.cameras.main;
  cam.setZoom(2).setScroll(-195, -422).setBackgroundColor('#1c1626');
  cam.fadeIn(350, 28, 22, 38);
}
export function go(scene, key, data) {
  scene.cameras.main.fadeOut(250, 28, 22, 38);
  scene.cameras.main.once('camerafadeoutcomplete', () => scene.scene.start(key, data));
}
