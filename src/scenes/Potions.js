import Phaser from 'phaser';
import { backdrop } from '../art.js';
import { txt, card, button, frame, go, C } from '../ui.js';
import { store, advanceSlot } from '../state.js';

const CX = 195, CY = 470, R = 78;
const TARGET = [1.3, 4.5];      // radians per second: a calm, steady stir
const NEED = 10;                // seconds in the sweet spot
const LIMIT = 26;               // total seconds

export class Potions extends Phaser.Scene {
  constructor() { super('Potions'); }
  create() {
    frame(this);
    backdrop(this, 'classroom', 0);
    this.t = 0; this.good = 0; this.speed = 0; this.last = null; this.done = false; this.started = false;

    txt(this, 195, 40, 'Potions', { size: 28, style: 'italic', align: 'center', ox: 0.5, color: '#fff2c8' });
    this.hint = txt(this, 195, 82, 'Drag around the cauldron to stir.\nKeep a calm, steady pace.', { size: 14, align: 'center', ox: 0.5, color: '#fff2c8', lineSpacing: 4 });

    // cauldron body
    const g = this.add.graphics();
    g.fillStyle(0x000000, 0.25).fillEllipse(CX + 4, CY + 118, 230, 42);
    g.fillStyle(0x2d2a35, 1).fillCircle(CX, CY + 36, 112).lineStyle(4, C.ink, 1).strokeCircle(CX, CY + 36, 112);
    g.fillStyle(0x3d3a48, 1).fillEllipse(CX, CY, 214, 100).lineStyle(4, C.ink, 1).strokeEllipse(CX, CY, 214, 100);
    this.brew = this.add.graphics();
    this.ladle = this.add.graphics();
    this.bubbles = [];

    // progress + calm gauge
    card(this, 30, 640, 330, 130);
    this.bar = this.add.graphics();
    this.msg = txt(this, 195, 658, 'Begin when you’re ready.', { size: 14, style: 'italic', align: 'center', ox: 0.5 });
    txt(this, 40, 740, 'too slow', { size: 10, style: 'italic' });
    txt(this, 350, 740, 'too fast', { size: 10, style: 'italic', ox: 1 });
    this.input.on('pointerdown', (p) => { this.last = Math.atan2(p.worldY - CY, p.worldX - CX); this.lastT = performance.now(); this.started = true; });
    this.input.on('pointermove', (p) => this.onMove(p));
    this.input.on('pointerup', () => { this.last = null; });
    this.drawBar();
  }

  onMove(p) {
    if (!p.isDown || this.done) return;
    const a = Math.atan2(p.worldY - CY, p.worldX - CX);
    if (this.last !== null) {
      let d = a - this.last; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI;
      // Speed from the real time between pointer events (not frame time), then smoothed.
      const now = performance.now(), dt = Math.max(now - this.lastT, 4) / 1000;
      this.speed = Phaser.Math.Linear(this.speed, Math.abs(d) / dt, 0.25);
      this.lastT = now;
    }
    this.last = a;
    this.ang = a;
  }

  update(_, deltaMs) {
    if (this.done) return;
    const dt = deltaMs / 1000;
    if (this.started) this.t += dt;
    if (!this.input.activePointer.isDown) this.speed *= 0.9;
    const inBand = this.speed >= TARGET[0] && this.speed <= TARGET[1];
    if (inBand) this.good += dt;
    this.msg.setText(!this.started ? 'Begin when you’re ready.' : inBand ? 'Lovely. Steady…' : this.speed < TARGET[0] ? 'The brew is cooling… a bit faster.' : 'Too fast! Slow down…');
    if (this.started) this.hint.setAlpha(Math.max(0, 1 - this.t / 3));
    this.drawBrew(inBand); this.drawBar();
    if (this.good >= NEED || this.t >= LIMIT) this.finish();
  }

  drawBrew(inBand) {
    const hue = inBand ? 0x6fd18a : this.speed > TARGET[1] ? 0xd17a5a : 0x7a8fb8;
    const b = this.brew; b.clear();
    b.fillStyle(hue, 1).fillEllipse(CX, CY, 194, 82);
    b.fillStyle(0xffffff, 0.15).fillEllipse(CX - 20, CY - 10, 90, 30);
    // ladle follows the pointer angle
    const a = this.ang ?? 0, x = CX + Math.cos(a) * 50, y = CY + Math.sin(a) * 22;
    this.ladle.clear().lineStyle(8, 0x6b4a32, 1).lineBetween(CX + 36 * Math.cos(a), CY + 16 * Math.sin(a) - 100, x, y).fillStyle(0x6b4a32, 1).fillCircle(x, y, 9);
    if (Math.random() < Math.min(0.5, this.speed * 0.07)) this.spawnBubble(hue);
  }

  spawnBubble(color) {
    const x = CX + Phaser.Math.Between(-70, 70), y = CY + Phaser.Math.Between(-18, 18);
    const c = this.add.circle(x, y, Phaser.Math.Between(3, 8), 0xffffff, 0.7).setStrokeStyle(1.5, C.ink, 0.8);
    this.tweens.add({ targets: c, y: y - Phaser.Math.Between(50, 120), alpha: 0, duration: 900, onComplete: () => c.destroy() });
  }

  drawBar() {
    const g = this.bar; g.clear();
    // progress toward a finished potion
    g.fillStyle(0xcdbb98, 1).fillRoundedRect(40, 690, 310, 18, 9).lineStyle(2, C.ink, 1).strokeRoundedRect(40, 690, 310, 18, 9);
    g.fillStyle(0x6fd18a, 1).fillRoundedRect(40, 690, Math.max(0, 310 * Math.min(1, this.good / NEED)), 18, 9);
    // speed gauge with green sweet-spot band
    const max = 6, gx = 40, gw = 310, sx = gx + gw * (TARGET[0] / max), ex = gx + gw * (TARGET[1] / max);
    g.fillStyle(0xcdbb98, 1).fillRoundedRect(gx, 716, gw, 16, 8).lineStyle(2, C.ink, 1).strokeRoundedRect(gx, 716, gw, 16, 8);
    g.fillStyle(0x8fd18a, 0.9).fillRect(sx, 718, ex - sx, 12);
    const px = gx + gw * Math.min(1, this.speed / max);
    g.fillStyle(C.plum, 1).fillCircle(px, 724, 7).lineStyle(2, C.ink, 1).strokeCircle(px, 724, 7);
  }

  finish() {
    this.done = true;
    const q = this.good / NEED;               // 0..1
    const grade = q >= 1 ? 3 : q >= 0.6 ? 2 : q >= 0.25 ? 1 : 0;
    const names = ['a sad grey puddle', 'a lumpy Sleepy Draught', 'a decent Sleepy Draught', 'a perfect, shimmering Sleepy Draught'];
    const s = store.s; s.skills.potions += grade; s.log.push(`Potions: brewed ${names[grade]}.`);
    this.add.rectangle(195, 422, 390, 844, 0x1c1626, 0.55);
    card(this, 30, 250, 330, 260);
    txt(this, 195, 270, 'Class dismissed', { size: 22, style: 'italic', align: 'center', ox: 0.5 });
    txt(this, 195, 322, '★'.repeat(grade) + '☆'.repeat(3 - grade), { size: 36, align: 'center', ox: 0.5, color: '#b88a1e' });
    txt(this, 195, 380, `You brewed ${names[grade]}.\nPotions skill +${grade}`, { size: 14, align: 'center', ox: 0.5, wrap: 290 });
    button(this, 55, 440, 280, 'To the corridor', () => { advanceSlot(); go(this, 'Hub'); });
  }
}
