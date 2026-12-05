import Phaser from 'phaser';
import { backdrop } from '../art.js';
import { txt, card, button, frame, go, pip, C } from '../ui.js';
import { SLOTS, FRIENDS, ACTIVITIES, HOUSES, TIER_NAMES, tierOf } from '../data.js';
import { store, advanceSlot } from '../state.js';
import { placeChar, hex } from '../sprites.js';
import { ROBES } from '../data.js';

const SLOT_HINT = ['Potions with Professor Quill', 'Free time. Pick how to spend it.', 'Supper in the Great Hall', 'Lights out'];
const SLOT_BG = ['dorm', 'grounds', 'hall', 'dorm'];

export class Hub extends Phaser.Scene {
  constructor() { super('Hub'); }
  create() {
    frame(this);
    const s = store.s;
    backdrop(this, SLOT_BG[s.slot], s.slot);

    // the player, standing in the scene
    const me = { hair: '#4a3328', skin: '#e8bd94', robe: hex(ROBES[s.robe]), accent: '#f1dfb6', size: 1 };
    placeChar(this, `player${s.robe}`, 'neutral', 195, 578, 190, me);

    const house = HOUSES.find((h) => h.id === s.house);
    card(this, 14, 14, 362, 66);
    txt(this, 28, 22, `Day ${s.day} · ${SLOTS[s.slot]}`, { size: 20 });
    txt(this, 28, 50, `${s.name}, House ${house.name}`, { size: 13 });
    const pg = this.add.graphics();
    SLOTS.forEach((_, i) => pip(pg, 296 + i * 17, 36, i <= s.slot, 12, i === s.slot ? 0xffffff : C.gold));

    card(this, 14, 92, 362, 84, { fill: C.creamDark });
    Object.keys(FRIENDS).forEach((id, i) => {
      const f = FRIENDS[id], x = 28 + i * 118, b = s.bonds[id], t = tierOf(b);
      const g = this.add.graphics();
      g.fillStyle(C.ink, 1).fillRect(x, 106, 30, 30); g.fillStyle(f.color, 1).fillRect(x + 2, 108, 26, 26);
      txt(this, x + 15, 121, f.name[0], { size: 16, ox: 0.5, oy: 0.5 });
      txt(this, x + 36, 104, f.name, { size: 14 });
      txt(this, x + 36, 122, TIER_NAMES[t], { size: 10 });
      const pips = Math.min(3, Math.ceil(b / 3));
      for (let k = 0; k < 3; k++) pip(g, x + 4 + k * 14, 148, k < pips, 10);
    });

    card(this, 14, 590, 362, 240);
    txt(this, 195, 604, SLOT_HINT[s.slot], { size: 15, align: 'center', ox: 0.5, wrap: 320 });
    this.buildActions(s);
  }

  buildActions(s) {
    const y0 = 640;
    if (s.slot === 0) {
      button(this, 34, y0 + 20, 322, 'Go to Potions class', () => go(this, 'Potions'));
      txt(this, 195, y0 + 90, 'Stir the cauldron to the right rhythm.\nYour Potions skill: ' + s.skills.potions, { size: 12, align: 'center', ox: 0.5, color: '#5a4a3a' });
    } else if (s.slot === 1) {
      ['library', 'lanternball', 'wander'].forEach((id, i) =>
        button(this, 34, y0 + i * 54, 322, ACTIVITIES[id].label, () => go(this, 'Pick', { activity: id })));
    } else if (s.slot === 2) {
      button(this, 34, y0 + 20, 322, ACTIVITIES.dinner.label, () => go(this, 'Pick', { activity: 'dinner' }));
    } else {
      this.summary(s);
      button(this, 34, y0 + 100, 322, 'Sleep', () => { advanceSlot(); go(this, 'Hub'); });
    }
    txt(this, 195, 812, 'Autosaves after each part of the day.', { size: 10, align: 'center', ox: 0.5, color: '#5a4a3a' });
  }

  summary(s) {
    const lines = s.log.length ? s.log.slice(-4) : ['A quiet day.'];
    txt(this, 195, 634, lines.join('\n'), { size: 12, align: 'center', ox: 0.5, wrap: 310, color: '#3a2a3a' });
  }
}
