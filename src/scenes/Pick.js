import Phaser from 'phaser';
import { backdrop } from '../art.js';
import { txt, card, button, frame, go, C } from '../ui.js';
import { FRIENDS, ACTIVITIES, tierOf, TIER_NAMES } from '../data.js';
import { store, advanceSlot } from '../state.js';
import { placeChar } from '../sprites.js';

// Choose a companion, choose what to bring, see the result. The friend stands in the scene with you.
export class Pick extends Phaser.Scene {
  constructor() { super('Pick'); }
  init(d) { this.act = ACTIVITIES[d.activity]; this.actId = d.activity; this.with = null; this.sprite = null; }
  create() {
    frame(this);
    backdrop(this, this.act.backdrop, store.s.slot);
    this.ui = this.add.container(0, 0).setDepth(2);
    this.chooseCompanion();
  }

  clear() { this.ui.removeAll(true); this.sprite?.destroy(); this.sprite = null; }
  put(o) { this.ui.add(o); return o; }

  stand(id, expr, feetY) {
    this.sprite?.destroy();
    this.sprite = placeChar(this, id, expr, 195, feetY, 330).setDepth(1);
  }

  chooseCompanion() {
    this.clear();
    this.put(card(this, 14, 420, 362, 410));
    this.put(txt(this, 195, 438, this.act.label, { size: 20, align: 'center', ox: 0.5 }));
    this.put(txt(this, 195, 472, 'Who will you spend this with?', { size: 13, align: 'center', ox: 0.5 }));
    Object.entries(FRIENDS).forEach(([id, f], i) => {
      const t = tierOf(store.s.bonds[id]);
      this.put(button(this, 34, 506 + i * 62, 322, `${f.name}  -  ${TIER_NAMES[t]}`, () => { this.with = id; this.chooseApproach(); }, { h: 52 }));
    });
    this.put(button(this, 34, 506 + 3 * 62, 322, 'On my own', () => { this.with = null; this.finishSolo(); }, { h: 46, fill: C.creamDark }));
  }

  chooseApproach() {
    this.clear();
    const f = FRIENDS[this.with];
    this.stand(this.with, 'neutral', 520);
    this.put(card(this, 14, 520, 362, 310));
    this.put(txt(this, 28, 534, this.act.intro(f.name), { size: 13, wrap: 334 }));
    const known = store.s.seen[this.with] || [];
    this.act.choices.forEach((c, i) => {
      const mark = known.includes(c.tag) ? '  <3' : '';      // learned what they love
      this.put(button(this, 34, 584 + i * 56, 322, c.text + mark, () => this.resolve(c), { h: 50 }));
    });
    this.put(txt(this, 195, 756, `Learn what ${f.name} loves. A <3 will mark it next time.`, { size: 10, align: 'center', ox: 0.5, color: '#5a4a3a', wrap: 330 }));
  }

  resolve(choice) {
    const s = store.s, id = this.with, f = FRIENDS[id];
    const before = tierOf(s.bonds[id]);
    const loved = f.loves === choice.tag;
    s.bonds[id] += loved ? 2 : 1;
    if (loved) s.seen[id] = [...new Set([...(s.seen[id] || []), choice.tag])];
    if (this.act.skill) s.skills[this.act.skill] = (s.skills[this.act.skill] || 0) + 1;
    const after = tierOf(s.bonds[id]);
    s.log.push(`${this.act.label} with ${f.name}${loved ? ' <3' : ''}.`);
    this.show(choice.out, [
      loved ? `${f.name} lights up. That was exactly right.` : f.tiers[after],
      after > before ? `* ${f.name} is now a ${['', 'Friend', 'Close friend'][after]}.` : '',
    ].filter(Boolean), loved ? 'happy' : 'neutral');
  }

  finishSolo() {
    const s = store.s;
    if (this.act.skill) s.skills[this.act.skill] = (s.skills[this.act.skill] || 0) + 2;
    s.log.push(`${this.act.label}, alone.`);
    this.show(this.act.solo, [this.act.skill ? `Your ${this.act.skill} improves a little.` : 'A restful moment.']);
  }

  show(main, extra, expr = 'neutral') {
    this.clear();
    if (this.with) this.stand(this.with, expr, 500);
    this.put(card(this, 14, 500, 362, 330));
    this.put(txt(this, 28, 516, main, { size: 14, wrap: 334 }));
    this.put(txt(this, 28, 596, extra.join('\n\n'), { size: 13, wrap: 334, color: '#4a3560' }));
    this.put(button(this, 34, 760, 322, 'Continue', () => { advanceSlot(); go(this, 'Hub'); }));
  }
}
