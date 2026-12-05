import { FRIENDS, SLOTS } from './data.js';

const KEY = 'hollowmere-save-v1';

export function freshState() {
  return {
    name: 'Student', house: 'moth', robe: 0,
    day: 1, slot: 0,
    bonds: Object.fromEntries(Object.keys(FRIENDS).map((k) => [k, 0])),
    skills: { potions: 0, study: 0, sport: 0, wonder: 0 },
    seen: {},                // friend id -> set of tags the player has learned they like
    log: [],                 // today's summary lines
  };
}

export const store = { s: freshState() };

export function save() { try { localStorage.setItem(KEY, JSON.stringify(store.s)); } catch {} }
export function hasSave() { try { return !!localStorage.getItem(KEY); } catch { return false; } }
export function load() {
  try { const raw = localStorage.getItem(KEY); if (raw) { store.s = { ...freshState(), ...JSON.parse(raw) }; return true; } } catch {}
  return false;
}
export function newGame(partial) { store.s = { ...freshState(), ...partial }; save(); }

export function advanceSlot() {
  const s = store.s;
  s.slot += 1;
  if (s.slot >= SLOTS.length) { s.slot = 0; s.day += 1; s.log = []; }
  save();
}
