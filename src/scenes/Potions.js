import Phaser from 'phaser';
import { backdrop } from '../art.js';
import { txt, card, button, frame, go, C, P, pip, star } from '../ui.js';
import { store, advanceSlot } from '../state.js';
import { placeChar } from '../sprites.js';

const CX = 195, CY = 470;       // centre of the brew's surface (stir centre)
const TARGET = [1.3, 4.5];      // radians/sec: a calm, steady stir
const NEED = 10;                // seconds in the sweet spot
const LIMIT = 26;               // total seconds
const SC = 5;                   // pixel scale of the cauldron art

// --- procedural pixel cauldron + brew surface -------------------------------------------------
function ellipse(c, cx, cy, rx, ry, col) {
  c.fillStyle = col;
  for (let y = -ry; y <= ry; y++) for (let x = -rx; x <= rx; x++) if ((x * x) / (rx * rx) + (y * y) / (ry * ry) <= 1) c.fillRect(cx + x, cy + y, 1, 1);
}
function makeTextures(scene) {
  if (scene.textures.exists('cauldron')) return;
  let cv = document.createElement('canvas'); cv.width = 48; cv.height = 44;
  let c = cv.getContext('2d'); const INK = '#1a1722';
  [[8, 38, 5, 6], [35, 38, 5, 6], [21, 40, 6, 4]].forEach(([x, y, w, h]) => { c.fillStyle = INK; c.fillRect(x, y, w, h); });
  ellipse(c, 24, 24, 20, 18, INK); ellipse(c, 24, 24, 19, 17, '#2d2a35');
  c.fillStyle = '#45414f'; c.fillRect(8, 19, 3, 11); c.fillRect(10, 31, 2, 3); c.fillStyle = '#1f1c27'; c.fillRect(36, 22, 4, 12);
  ellipse(c, 24, 12, 21, 8, INK); ellipse(c, 24, 12, 20, 7, '#4a4658'); ellipse(c, 24, 12, 16, 5, '#1c1a22');
  scene.textures.addCanvas('cauldron', cv); scene.textures.get('cauldron').setFilter(Phaser.Textures.FilterMode.NEAREST);
  cv = document.createElement('canvas'); cv.width = 34; cv.height = 12; c = cv.getContext('2d');
  ellipse(c, 17, 6, 16, 5, '#ffffff'); c.fillStyle = '#ffffff'; c.globalAlpha = 0.5; ellipse(c, 12, 4, 6, 1, '#ffffff'); c.globalAlpha = 1;
  scene.textures.addCanvas('brew', cv); scene.textures.get('brew').setFilter(Phaser.Textures.FilterMode.NEAREST);
}

export class Potions extends Phaser.Scene {
  constructor() { super('Potions'); }
  create() {
    frame(this);
    backdrop(this, 'classroom', 0);
    makeTextures(this);
    this.t = 0; this.good = 0; this.speed = 0; this.last = null; this.done = false; this.started = false; this.intro = true;

    txt(this, 195, 36, 'Potions', { size: 30, align: 'center', ox: 0.5, color: '#fff2c8' });
    this.add.image(CX, CY + 50, 'cauldron').setScale(SC);
    this.brew = this.add.image(CX, CY, 'brew').setScale(SC).setTint(0x7a8fb8);
    this.ladle = this.add.graphics();

    card(this, 30, 640, 330, 130);
    this.bar = this.add.graphics();
    this.msg = txt(this, 195, 654, 'Begin when you’re ready.', { size: 14, align: 'center', ox: 0.5 });
    txt(this, 40, 742, 'too slow', { size: 10 });
    txt(this, 350, 742, 'too fast', { size: 10, ox: 1 });

    this.input.on('pointerdown', (p) => {
      if (this.intro) return;                                   // first tap just dismisses Professor Quill
      this.last = Math.atan2(p.worldY - CY, p.worldX - CX); this.lastT = performance.now(); this.started = true;
    });
    this.input.on('pointermove', (p) => this.onMove(p));
    this.input.on('pointerup', () => { this.last = null; });
    this.drawBar();
    this.showIntro();
  }

  showIntro() {
    const ui = this.add.container(0, 0).setDepth(10);
    ui.add(this.add.rectangle(195, 422, 390, 844, 0x1c1626, 0.55));
    const q = placeChar(this, 'quill', 'neutral', 195, 640, 400);
    ui.add(q);
    const g = card(this, 24, 70, 342, 110); ui.add(g);
    ui.add(txt(this, 38, 82, 'Professor Quill', { size: 15, color: '#6b3a22' }));
    ui.add(txt(this, 38, 106, 'Steady hands, dears. Slow circles, no scorching. The brew wants patience, not muscle.', { size: 13, wrap: 314 }));
    const tap = txt(this, 195, 790, 'Tap to begin', { size: 16, align: 'center', ox: 0.5, color: '#fff2c8' }); ui.add(tap);
    this.tweens.add({ targets: tap, alpha: 0.25, duration: 650, yoyo: true, repeat: -1 });
    this.input.once('pointerdown', () => { this.intro = false; ui.destroy(); });
  }

  onMove(p) {
    if (!p.isDown || this.done || this.intro) return;
    const a = Math.atan2(p.worldY - CY, p.worldX - CX);
    if (this.last !== null) {
      let d = a - this.last; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI;
      const now = performance.now(), dt = Math.max(now - this.lastT, 4) / 1000;
      this.speed = Phaser.Math.Linear(this.speed, Math.abs(d) / dt, 0.25);
      this.lastT = now;
    }
    this.last = a; this.ang = a;
  }

  update(_, deltaMs) {
    if (this.done || this.intro) return;
    const dt = deltaMs / 1000;
    if (this.started) this.t += dt;
    if (!this.input.activePointer.isDown) this.speed *= 0.9;
    const inBand = this.speed >= TARGET[0] && this.speed <= TARGET[1];
    if (inBand) this.good += dt;
    this.msg.setText(!this.started ? 'Begin when you’re ready.' : inBand ? 'Lovely. Steady...' : this.speed < TARGET[0] ? 'The brew is cooling... a bit faster.' : 'Too fast! Slow down...');
    this.drawBrew(inBand); this.drawBar();
    if (this.good >= NEED || this.t >= LIMIT) this.finish();
  }

  drawBrew(inBand) {
    const hue = inBand ? 0x6fd18a : this.speed > TARGET[1] ? 0xd17a5a : 0x7a8fb8;
    this.brew.setTint(hue);
    // blocky ladle: a line of 4px squares from above the cauldron down to the stir point
    const a = this.ang ?? 0, x = CX + Math.cos(a) * 52, y = CY + Math.sin(a) * 18, sx = CX + Math.cos(a) * 14, sy = CY - 130;
    const g = this.ladle; g.clear();
    const n = 26; g.fillStyle(C.wood, 1);
    for (let i = 0; i <= n; i++) { const u = i / n; g.fillRect(Math.round((sx + (x - sx) * u) / 4) * 4 - 4, Math.round((sy + (y - sy) * u) / 4) * 4 - 4, 8, 8); }
    g.fillStyle(0x4a321f, 1).fillRect(Math.round(x / 4) * 4 - 8, Math.round(y / 4) * 4 - 8, 16, 16);
    if (Math.random() < Math.min(0.5, this.speed * 0.07)) this.bubble();
  }

  bubble() {
    const s = Phaser.Math.RND.pick([4, 6, 8]);
    const x = CX + Phaser.Math.Between(-60, 60), y = CY + Phaser.Math.Between(-12, 12);
    const c = this.add.rectangle(x, y, s, s, 0xffffff, 0.8).setStrokeStyle(2, C.ink, 0.7);
    this.tweens.add({ targets: c, y: y - Phaser.Math.Between(40, 110), alpha: 0, duration: 900, onComplete: () => c.destroy() });
  }

  drawBar() {
    const g = this.bar; g.clear();
    const box = (x, y, w, h, fill, frac) => {
      g.fillStyle(C.ink, 1).fillRect(x, y, w, h); g.fillStyle(C.creamDark, 1).fillRect(x + P, y + P, w - 2 * P, h - 2 * P);
      if (fill) g.fillStyle(fill, 1).fillRect(x + P, y + P, Math.max(0, (w - 2 * P) * frac), h - 2 * P);
    };
    box(40, 686, 310, 18, 0x6fd18a, Math.min(1, this.good / NEED));
    const max = 6, gx = 40, gw = 310;
    box(gx, 714, gw, 16, 0, 0);
    const sx = gx + gw * (TARGET[0] / max), ex = gx + gw * (TARGET[1] / max);
    g.fillStyle(0x8fd18a, 1).fillRect(sx, 716, ex - sx, 12);
    const px = gx + gw * Math.min(1, this.speed / max);
    g.fillStyle(C.ink, 1).fillRect(px - 6, 710, 12, 24); g.fillStyle(C.plum, 1).fillRect(px - 4, 712, 8, 20);
  }

  finish() {
    this.done = true;
    const q = this.good / NEED, grade = q >= 1 ? 3 : q >= 0.6 ? 2 : q >= 0.25 ? 1 : 0;
    const names = ['a sad grey puddle', 'a lumpy Sleepy Draught', 'a decent Sleepy Draught', 'a perfect, shimmering Sleepy Draught'];
    const s = store.s; s.skills.potions += grade; s.log.push(`Potions: brewed ${names[grade]}.`);
    this.add.rectangle(195, 422, 390, 844, 0x1c1626, 0.55).setDepth(10);
    const g = this.add.graphics().setDepth(11);
    const out = [card(this, 30, 250, 330, 270).setDepth(11)];
    for (let i = 0; i < 3; i++) star(g, 118 + i * 52, 310, i < grade, 8);
    txt(this, 195, 268, 'Class dismissed', { size: 22, align: 'center', ox: 0.5 }).setDepth(11);
    txt(this, 195, 372, `You brewed ${names[grade]}.\nPotions skill +${grade}`, { size: 14, align: 'center', ox: 0.5, wrap: 290 }).setDepth(11);
    button(this, 55, 450, 280, 'To the corridor', () => { advanceSlot(); go(this, 'Hub'); }).setDepth(11);
  }
}
