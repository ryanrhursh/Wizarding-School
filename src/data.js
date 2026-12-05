// All names here are original placeholders. No Harry Potter IP.
export const HOUSES = [
  { id: 'moth',  name: 'Moth',  blurb: 'Curious. Drawn to any light.',        color: 0xd9a441 },
  { id: 'fox',   name: 'Fox',   blurb: 'Quick-witted. Never quite lost.',     color: 0xc4673a },
  { id: 'heron', name: 'Heron', blurb: 'Patient. Notices everything.',        color: 0x5d8fa6 },
  { id: 'toad',  name: 'Toad',  blurb: 'Steady. Best snacks in the castle.',  color: 0x6f9a55 },
];
export const ROBES = [0x6b4f8a, 0x3f6b5e, 0x8a4f4f, 0x3f5a8a];

export const SLOTS = ['Morning', 'Afternoon', 'Evening', 'Night'];

// Tags are what the player "brings" to a moment. Each friend loves one tag.
export const TAGS = { focus: 'focus', treats: 'treats', jokes: 'jokes', kindness: 'kindness', daring: 'daring' };

export const FRIENDS = {
  wren: {
    name: 'Wren', house: 'moth', color: 0xe8b86a, loves: 'treats',
    bio: 'Baker’s kid. Hums while she works. Terrified of owls.',
    tiers: [
      'Wren smiles shyly and tucks a crumb-dusted sleeve out of the way.',
      'Wren leans in. “I saved you the good end of the loaf.”',
      'Wren hums your song back to you without noticing. “I’m glad it’s you I sit with.”',
    ],
  },
  bram: {
    name: 'Bram', house: 'toad', color: 0x7fa86a, loves: 'kindness',
    bio: 'Gentle giant of the lanternball team. Names every moth.',
    tiers: [
      'Bram nods, a little stiff, like a tall door that hasn’t learned to swing.',
      'Bram grins. “You’re all right, you know that?”',
      'Bram bumps your shoulder, very carefully. “I’d pick you for my team every time.”',
    ],
  },
  odalys: {
    name: 'Odalys', house: 'heron', color: 0x6fa1b8, loves: 'jokes',
    bio: 'Keeps a notebook of the castle’s secrets. Mostly fabricated.',
    tiers: [
      'Odalys studies you like a particularly interesting stain on the ceiling.',
      'Odalys snorts. “Okay, you can stay. Don’t tell the notebook.”',
      'Odalys slides the notebook over. Your name is on the first page. “All true. Mostly.”',
    ],
  },
};

export const TIER_NAMES = ['Acquaintance', 'Friend', 'Close friend'];
export const tierOf = (bond) => (bond >= 7 ? 2 : bond >= 3 ? 1 : 0);

// Afternoon / evening activities. Each has three choices, one per tag.
export const ACTIVITIES = {
  library: {
    label: 'Study in the library', slot: 'Afternoon', backdrop: 'library', skill: 'study',
    intro: (f) => `Dust floats in a long slant of light. ${f} pulls out the chair across from yours.`,
    solo: 'You find a quiet corner and read until the words go soft at the edges.',
    choices: [
      { tag: 'focus',    text: 'Quiz each other',        out: 'You trade questions until you both know the whole chapter.' },
      { tag: 'treats',   text: 'Share a pocket of toffee', out: 'Toffee wrappers crackle. A librarian’s shadow looms, then moves on.' },
      { tag: 'jokes',    text: 'Make up silly mnemonics', out: 'You learn the planets via a very rude hedgehog. It sticks.' },
    ],
  },
  lanternball: {
    label: 'Lanternball practice', slot: 'Afternoon', backdrop: 'grounds', skill: 'sport',
    intro: (f) => `Lanterns bob over the pitch like slow fireflies. ${f} tosses you a leather glove.`,
    solo: 'You practice catches alone until the lanterns come on by themselves.',
    choices: [
      { tag: 'daring',   text: 'Try the risky spin-catch', out: 'You miss spectacularly, then land it on the third try. Everyone cheers.' },
      { tag: 'kindness', text: 'Help a new player',       out: 'You show a first-year how to hold the lantern pole. Their grin is worth the missed practice.' },
      { tag: 'jokes',    text: 'Narrate it like a gala',  out: '“And she goes for the glove— and the glove goes for her!” You laugh until you wheeze.' },
    ],
  },
  wander: {
    label: 'Wander the grounds', slot: 'Afternoon', backdrop: 'grounds', skill: 'wonder',
    intro: (f) => `The path bends toward the old orchard. ${f} points at something moving in the hedge.`,
    solo: 'You walk the long way round, collecting acorns and ideas.',
    choices: [
      { tag: 'daring',   text: 'Follow it into the hedge', out: 'It’s a hedgehog wearing a fallen leaf. It regards you with deep suspicion.' },
      { tag: 'kindness', text: 'Leave out a snack',        out: 'You set down an apple core. Something small and grateful rustles away.' },
      { tag: 'treats',   text: 'Picnic under the oak',     out: 'You eat plums until the sky turns the color of one.' },
    ],
  },
  dinner: {
    label: 'Dinner in the Great Hall', slot: 'Evening', backdrop: 'hall', skill: null,
    intro: (f) => `Candles drift under the vaulted ceiling. ${f} saves you the seat by the warm end of the table.`,
    solo: 'You eat quietly by the fire and listen to the hall hum.',
    choices: [
      { tag: 'treats',   text: 'Split the last pudding',   out: 'You cut it exactly in half with a spoon and a lot of ceremony.' },
      { tag: 'jokes',    text: 'Tell the soup story',      out: 'You tell the one about the soup that wouldn’t stop whispering. They laugh milk out of their nose.' },
      { tag: 'kindness', text: 'Ask about their day',      out: 'You listen properly. It comes out slowly, then all at once.' },
    ],
  },
};
