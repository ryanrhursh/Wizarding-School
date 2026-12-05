export const FONT = 'Georgia, "Palatino Linotype", "Book Antiqua", serif';
export const C = { ink: 0x2f2236, parchment: 0xf3e6c8, parchmentDark: 0xdcc9a0, gold: 0xc9a24a, plum: 0x6b4f8a };

// Render at 2x logical size (camera zoom 2), so text must be 2x resolution to stay crisp.
export function txt(scene, x, y, str, o = {}) {
  return scene.add.text(x, y, str, {
    fontFamily: FONT, fontSize: o.size || 16, color: o.color || '#2f2236', fontStyle: o.style || '',
    align: o.align || 'left', wordWrap: o.wrap ? { width: o.wrap } : undefined, lineSpacing: o.lineSpacing ?? 4,
    resolution: 2,
  }).setOrigin(o.ox ?? 0, o.oy ?? 0);
}

export function card(scene, x, y, w, h, o = {}) {
  const g = scene.add.graphics();
  g.fillStyle(0x000000, 0.25).fillRoundedRect(x + 3, y + 4, w, h, 14);
  g.fillStyle(o.fill ?? C.parchment, 1).fillRoundedRect(x, y, w, h, 14);
  g.lineStyle(2, C.ink, 0.85).strokeRoundedRect(x, y, w, h, 14);
  g.lineStyle(1, C.gold, 0.7).strokeRoundedRect(x + 5, y + 5, w - 10, h - 10, 10);
  return g;
}

export function button(scene, x, y, w, label, onClick, o = {}) {
  const h = o.h || 46, c = scene.add.container(x, y);
  const g = scene.add.graphics();
  const draw = (down) => {
    g.clear();
    g.fillStyle(0x000000, 0.25).fillRoundedRect(2, down ? 2 : 4, w, h, 12);
    g.fillStyle(down ? C.parchmentDark : (o.fill ?? C.parchment), 1).fillRoundedRect(0, down ? 2 : 0, w, h, 12);
    g.lineStyle(2, C.ink, 0.9).strokeRoundedRect(0, down ? 2 : 0, w, h, 12);
  };
  draw(false);
  const t = txt(scene, w / 2, h / 2, label, { size: o.size || 16, align: 'center', ox: 0.5, oy: 0.5, wrap: w - 20, style: o.style });
  c.add([g, t]);
  const zone = scene.add.zone(0, 0, w, h).setOrigin(0).setInteractive({ useHandCursor: true });
  c.add(zone);
  zone.on('pointerdown', () => draw(true));
  zone.on('pointerout', () => draw(false));
  zone.on('pointerup', () => { draw(false); onClick(); });
  c.setSize(w, h);
  c.label = t;
  return c;
}

// Common setup: all scenes lay out in 390x844 logical units on a 780x1688 canvas.
export function frame(scene) {
  const cam = scene.cameras.main;
  cam.setZoom(2).setScroll(-195, -422).setBackgroundColor('#1c1626');
  cam.fadeIn(350, 28, 22, 38);
}
export function go(scene, key, data) {
  scene.cameras.main.fadeOut(250, 28, 22, 38);
  scene.cameras.main.once('camerafadeoutcomplete', () => scene.scene.start(key, data));
}
