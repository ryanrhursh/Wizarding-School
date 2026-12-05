import Phaser from 'phaser';
import { backdrop } from '../art.js';
import { txt, card, button, frame, go } from '../ui.js';
import { FRIENDS, ACTIVITIES, tierOf, TIER_NAMES } from '../data.js';
import { store, advanceSlot, save } from '../state.js';

// Two-step vignette: choose a companion, choose how to spend the moment, see the result.
export class Pick extends Phaser.Scene {
  constructor() { super('Pick'); }
  init(d) { this.act = ACTIVITIES[d.activity]; this.actId = d.activity; this.with = null; this.portrait = null; }
  create() {
    frame(this);
    backdrop(this, this.act.backdrop, store.s.slot);
    this.ui = this.add.container(0, 0).setDepth(2);
    this.chooseCompanion();
  }

  clear() { this.ui.removeAll(true); this.portrait?.destroy(); this.portrait = null; }

  // Visual-novel style: friend portrait above the card, if real art exists (char-<id>-<expr>.png).
  showPortrait(id, expr = 'neutral') {
    const key = `char-${id}-${expr}`, fallback = `char-${id}-neutral`;
    const use = this.textures.exists(key) ? key : this.textures.exists(fallback) ? fallback : null;
    this.portrait?.destroy(); this.portrait = null;
    if (!use) return;
    const img = this.add.image(195, 380, use).setOrigin(0.5, 1);
    img.setScale(Math.min(330 / img.height, 340 / img.width)).setDepth(1);
    this.portrait = img;
  }
  put(o) { this.ui.add(o); return o; }

  chooseCompanion() {
    this.clear();
    this.put(card(this, 14, 420, 362, 410));
    this.put(txt(this, 195, 438, this.act.label, { size: 20, style: 'italic', align: 'center', ox: 0.5 }));
    this.put(txt(this, 195, 472, 'Who will you spend this with?', { size: 13, align: 'center', ox: 0.5 }));
    Object.entries(FRIENDS).forEach(([id, f], i) => {
      const t = tierOf(store.s.bonds[id]);
      this.put(button(this, 34, 506 + i * 62, 322, `${f.name}  —  ${TIER_NAMES[t]}`, () => { this.with = id; this.chooseApproach(); }, { h: 52 }));
    });
    this.put(button(this, 34, 506 + 3 * 62, 322, 'On my own', () => { this.with = null; this.finishSolo(); }, { h: 46, fill: 0xe6d8b8 }));
  }

  chooseApproach() {
    this.clear();
    const f = FRIENDS[this.with];
    this.showPortrait(this.with);
    this.put(card(this, 14, 360, 362, 470));
    this.put(txt(this, 30, 378, this.act.intro(f.name), { size: 14, style: 'italic', wrap: 330 }));
    this.put(txt(this, 195, 478, 'What do you do?', { size: 13, align: 'center', ox: 0.5 }));
    const known = store.s.seen[this.with] || [];
    this.act.choices.forEach((c, i) => {
      const star = known.includes(c.tag) ? '  ♥' : '';   // a heart marks a tag you've learned they love
      this.put(button(this, 34, 506 + i * 66, 322, c.text + star, () => this.resolve(c), { h: 54 }));
    });
    this.put(txt(this, 195, 722, `Learn what ${f.name} loves, and a ♥ will mark it next time.`, { size: 10, align: 'center', ox: 0.5, style: 'italic', color: '#5a4a3a', wrap: 320 }));
  }

  resolve(choice) {
    const s = store.s, id = this.with, f = FRIENDS[id];
    const before = tierOf(s.bonds[id]);
    const loved = f.loves === choice.tag;
    const gain = loved ? 2 : 1;
    s.bonds[id] += gain;
    if (loved) { s.seen[id] = [...new Set([...(s.seen[id] || []), choice.tag])]; }
    if (this.act.skill) s.skills[this.act.skill] = (s.skills[this.act.skill] || 0) + 1;
    const after = tierOf(s.bonds[id]);
    s.log.push(`${this.act.label} with ${f.name}${loved ? ' ♥' : ''}.`);
    this.lastExpr = loved ? 'happy' : 'neutral';
    this.show(choice.out, [
      loved ? `${f.name} lights up. That was exactly right.` : f.tiers[after],
      after > before ? `✦ ${f.name} is now a ${['', 'Friend', 'Close friend'][after]}.` : '',
    ].filter(Boolean));
  }

  finishSolo() {
    const s = store.s;
    if (this.act.skill) s.skills[this.act.skill] = (s.skills[this.act.skill] || 0) + 2;
    s.log.push(`${this.act.label}, alone.`);
    this.show(this.act.solo, [this.act.skill ? `Your ${this.act.skill} improves a little.` : 'A restful moment.']);
  }

  show(main, extra) {
    this.clear();
    if (this.with) this.showPortrait(this.with, this.lastExpr || 'neutral');
    this.put(card(this, 14, 470, 362, 360));
    this.put(txt(this, 30, 490, main, { size: 15, wrap: 330 }));
    this.put(txt(this, 30, 580, extra.join('\n\n'), { size: 14, style: 'italic', wrap: 330, color: '#4a3560' }));
    this.put(button(this, 34, 760, 322, 'Continue', () => { advanceSlot(); go(this, 'Hub'); }));
  }
}
