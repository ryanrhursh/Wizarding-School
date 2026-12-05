import Phaser from 'phaser';

// Full-body characters. Real art (public/art/char-<id>-<expression>.png, transparent, standing) wins;
// otherwise a tiny procedural pixel sprite stands in. Placeholders are 32x46 px, scaled by whole numbers.
const INK = '#2f2236';

export const CAST = {
  wren:   { hair: '#7a3b22', skin: '#f2cfa6', robe: '#b9822f', accent: '#f1dfb6', long: true, size: 0.95 },
  bram:   { hair: '#3a2a22', skin: '#d9a67a', robe: '#4f7a3f', accent: '#c9a24a', size: 1.12 },
  odalys: { hair: '#1f1a2e', skin: '#e8bd94', robe: '#4a7a92', accent: '#f1dfb6', long: true, size: 1.0 },
  quill:  { hair: '#c4452a', skin: '#f2cfa6', robe: '#3d5a3a', accent: '#e0c88a', hat: true, size: 1.05 },
};
export const hex = (n) => '#' + n.toString(16).padStart(6, '0');

function drawSprite(scene, key, cfg, expr) {
  const cv = document.createElement('canvas'); cv.width = 32; cv.height = 46;
  const c = cv.getContext('2d');
  const R = (x, y, w, h, col) => { c.fillStyle = col; c.fillRect(x, y, w, h); };
  const S = (x, y, w, h, col) => { R(x - 1, y - 1, w + 2, h + 2, INK); R(x, y, w, h, col); };   // inked shape
  if (cfg.long) S(9, 9, 14, 17, cfg.hair);                                   // long hair behind
  S(7, 21, 3, 10, cfg.robe); S(22, 21, 3, 10, cfg.robe);                      // arms
  S(8, 25, 16, 8, cfg.robe); S(7, 33, 18, 8, cfg.robe); S(9, 19, 14, 6, cfg.robe); // robe
  R(9, 28, 14, 1, cfg.accent);                                                // belt
  R(7, 31, 3, 2, cfg.skin); R(22, 31, 3, 2, cfg.skin);                        // hands
  S(10, 41, 5, 3, '#5a3a28'); S(17, 41, 5, 3, '#5a3a28');                     // boots
  S(10, 7, 12, 12, cfg.skin);                                                 // head
  R(10, 7, 12, 3, cfg.hair); R(10, 10, 2, 5, cfg.hair); R(20, 10, 2, 5, cfg.hair); // hair
  R(13, 12, 2, 2, INK); R(18, 12, 2, 2, INK);                                 // eyes
  if (expr === 'happy') { R(14, 15, 4, 1, INK); R(13, 14, 1, 1, INK); R(18, 14, 1, 1, INK); R(11, 14, 2, 1, '#f0a0a0'); R(19, 14, 2, 1, '#f0a0a0'); }
  else R(15, 15, 2, 1, INK);
  if (cfg.hat) { S(5, 6, 22, 2, cfg.robe); S(10, 2, 12, 4, cfg.robe); S(13, 0, 6, 3, cfg.robe); R(10, 5, 12, 1, cfg.accent); }
  scene.textures.addCanvas(key, cv);
  scene.textures.get(key).setFilter(Phaser.Textures.FilterMode.NEAREST);
}

// Stand a character with their feet at (x, feetY), roughly targetH logical px tall.
export function placeChar(scene, id, expr, x, feetY, targetH, cfg = CAST[id]) {
  const real = [`char-${id}-${expr}`, `char-${id}-neutral`].find((k) => scene.textures.exists(k));
  const size = cfg?.size ?? 1;
  if (real) {
    const img = scene.add.image(x, feetY, real).setOrigin(0.5, 1);
    return img.setScale((targetH * size) / img.height);
  }
  const key = `ph-${id}-${expr}`;
  if (!scene.textures.exists(key)) drawSprite(scene, key, cfg, expr);
  const img = scene.add.image(x, feetY, key).setOrigin(0.5, 1);
  return img.setScale(Math.max(2, Math.round((targetH * size) / 46)));       // whole-number scale = crisp pixels
}
