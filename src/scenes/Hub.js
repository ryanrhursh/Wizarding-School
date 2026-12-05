import Phaser from 'phaser';
import { backdrop } from '../art.js';
import { txt, card, button, frame, go, C } from '../ui.js';
import { SLOTS, FRIENDS, ACTIVITIES, HOUSES, TIER_NAMES, tierOf } from '../data.js';
import { store, advanceSlot, save } from '../state.js';

const SLOT_HINT = ['Potions with Professor Quill', 'Free time — pick how to spend it', 'Supper in the Great Hall', 'Lights out'];
const SLOT_BG = ['dorm', 'grounds', 'hall', 'dorm'];

export class Hub extends Phaser.Scene {
  constructor() { super('Hub'); }
  create() {
    frame(this);
    const s = store.s;
    backdrop(this, SLOT_BG[s.slot], s.slot);

    const house = HOUSES.find((h) => h.id === s.house);
    card(this, 14, 14, 362, 66);
    txt(this, 28, 22, `Day ${s.day} · ${SLOTS[s.slot]}`, { size: 20, style: 'italic' });
    txt(this, 28, 50, `${s.name}, House ${house.name}`, { size: 13 });
    // slot pips
    SLOTS.forEach((_, i) => {
      const g = this.add.graphics(); const x = 300 + i * 18;
      g.fillStyle(i < s.slot ? C.gold : i === s.slot ? 0xffffff : 0x9a8a70, 1).fillCircle(x, 40, 6).lineStyle(2, C.ink, 1).strokeCircle(x, 40, 6);
    });

    // friends strip
    const names = Object.keys(FRIENDS);
    card(this, 14, 92, 362, 84, { fill: 0xeadcb8 });
    names.forEach((id, i) => {
      const f = FRIENDS[id], x = 28 + i * 118, b = s.bonds[id], t = tierOf(b);
      const g = this.add.graphics(); g.fillStyle(f.color, 1).fillCircle(x + 14, 122, 14).lineStyle(2, C.ink, 1).strokeCircle(x + 14, 122, 14);
      txt(this, x + 14, 122, f.name[0], { size: 14, ox: 0.5, oy: 0.5, color: '#2f2236' });
      txt(this, x + 34, 108, f.name, { size: 14 });
      txt(this, x + 34, 126, TIER_NAMES[t], { size: 10, style: 'italic' });
      const pips = Math.min(3, Math.ceil(b / 3));
      for (let k = 0; k < 3; k++) { const hg = this.add.graphics(); hg.fillStyle(k < pips ? C.plum : 0xcdbb98, 1).fillCircle(x + 38 + k * 14, 154, 4.5).lineStyle(1.5, C.ink, 1).strokeCircle(x + 38 + k * 14, 154, 4.5); }
    });

    // main action card
    card(this, 14, 590, 362, 240);
    txt(this, 195, 606, SLOT_HINT[s.slot], { size: 15, style: 'italic', align: 'center', ox: 0.5, wrap: 320 });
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
    // quit-for-now: state is saved at every slot boundary
    txt(this, 195, 814, 'Progress saves automatically after each part of the day.', { size: 9, align: 'center', ox: 0.5, color: '#5a4a3a', style: 'italic' });
  }

  summary(s) {
    const lines = s.log.length ? s.log.slice(-4) : ['A quiet day.'];
    txt(this, 195, 636, lines.join('\n'), { size: 12, align: 'center', ox: 0.5, wrap: 310, color: '#3a2a3a' });
  }
}
