import Phaser from 'phaser';
import { backdrop } from '../art.js';
import { txt, card, button, frame, go, C, P } from '../ui.js';
import { HOUSES, ROBES } from '../data.js';
import { newGame, load, hasSave } from '../state.js';

export class Title extends Phaser.Scene {
  constructor() { super('Title'); }
  create() {
    frame(this);
    backdrop(this, 'title', 3);
    txt(this, 197, 92, 'Hollowmere', { size: 44, color: '#2f2236', align: 'center', ox: 0.5 });   // hard shadow
    txt(this, 195, 90, 'Hollowmere', { size: 44, color: '#fff2c8', align: 'center', ox: 0.5 });
    txt(this, 195, 146, 'ACADEMY OF LESSER MAGICS', { size: 12, color: '#e9d8ff', align: 'center', ox: 0.5 });
    this.menu = this.add.container(0, 0);
    this.showMain();
  }

  showMain() {
    this.menu.removeAll(true);
    const add = (o) => { this.menu.add(o); return o; };
    if (hasSave()) {
      add(button(this, 55, 620, 280, 'Continue', () => { load(); go(this, 'Hub'); }));
      add(button(this, 55, 676, 280, 'New student', () => this.showCreator(), { fill: C.creamDark }));
    } else {
      add(button(this, 55, 650, 280, 'Begin', () => this.showCreator()));
    }
  }

  showCreator() {
    this.menu.removeAll(true);
    const draft = { name: 'Pip', house: 'moth', robe: 0 };
    const add = (o) => { this.menu.add(o); return o; };
    add(card(this, 20, 300, 350, 500));
    add(txt(this, 195, 322, 'Who are you?', { size: 24, align: 'center', ox: 0.5 }));
    const nameLabel = add(txt(this, 195, 366, `Name: ${draft.name}`, { size: 16, align: 'center', ox: 0.5 }));
    add(button(this, 115, 392, 160, 'Change name', () => {
      const n = window.prompt('What’s your name?', draft.name);
      if (n && n.trim()) { draft.name = n.trim().slice(0, 12); nameLabel.setText(`Name: ${draft.name}`); }
    }, { h: 34, size: 13, fill: C.creamDark }));

    add(txt(this, 36, 448, 'House', { size: 14 }));
    const houseBtns = HOUSES.map((h, i) => {
      const b = add(button(this, 36 + (i % 2) * 160, 470 + Math.floor(i / 2) * 52, 150, h.name, () => { draft.house = h.id; refresh(); }, { h: 42, size: 16 }));
      return [h, b];
    });
    const blurb = add(txt(this, 195, 578, HOUSES[0].blurb, { size: 13, align: 'center', ox: 0.5, wrap: 300 }));

    add(txt(this, 36, 620, 'Robe', { size: 14 }));
    const swatches = ROBES.map((c, i) => {
      const g = add(this.add.graphics()); const x = 36 + i * 62;
      add(this.add.zone(x, 644, 52, 40).setOrigin(0).setInteractive({ useHandCursor: true })).on('pointerup', () => { draft.robe = i; refresh(); });
      return [g, c, x];
    });
    const refresh = () => {
      houseBtns.forEach(([h, b]) => b.label.setText(h.id === draft.house ? `> ${h.name}` : h.name));
      blurb.setText(HOUSES.find((h) => h.id === draft.house).blurb);
      swatches.forEach(([g, c, x], i) => {
        g.clear();
        g.fillStyle(draft.robe === i ? C.gold : C.ink, 1).fillRect(x - P, 644 - P, 52 + 2 * P, 40 + 2 * P);
        g.fillStyle(C.ink, 1).fillRect(x, 644, 52, 40);
        g.fillStyle(c, 1).fillRect(x + P, 644 + P, 52 - 2 * P, 40 - 2 * P);
      });
    };
    refresh();
    add(button(this, 55, 724, 280, 'Arrive at Hollowmere', () => { newGame({ name: draft.name, house: draft.house, robe: draft.robe }); go(this, 'Hub'); }));
  }
}
