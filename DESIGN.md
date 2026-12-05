# Hollowmere Academy — design notes

Working title. A cozy, spooky, whimsical wizarding-school life-sim for phones. Solo project.
The fantasy is *belonging*: a timetable, a friend group, a favorite seat in the hall — not saving the world.

> **IP rule:** everything is original. No Hogwarts, no house names, no canon spells/characters.
> Genre conventions (castle school, owls, moving stairs, a sorting ritual) are fine. Names below are placeholders.

## Decisions so far

| Question | Decision |
|---|---|
| Platform | Mobile, portrait. Built as a web game (Phaser + Vite) and wrapped with Capacitor for iOS/Android later. |
| Player | Customizable student (name, house, robe; more later) |
| Tone | Gentle, whimsical, a little spooky, cozy. Failure is funny, never punishing. |
| Relationships | The core system. Friends are the reason to come back. **Romance is in** (friendship-first; romance arcs layered on bond tiers). |
| Scope | Nail the *school* experience first (daily life, classes, friends, clubs, romance). Endgame/graduation is deferred. |
| Release | Personal/hobby project, not for sale. Relaxes art-license constraints (see ART_PIPELINE.md). |
| Characters | Full-body standing sprites placed *in* the scene (transparent PNG), with an optional expression variant. Cheap to make, and they stand in rooms with you. |
| Session length | Both. The day is 4 slots; autosave at every slot. Quick = 1 slot (~3 min). Long = a whole day or more. |
| Art | **Cozy pixel art** (switched from storybook watercolor: pixel art is far easier to generate consistently). AI-generated; see ART_PIPELINE.md. |

## The day loop

`Morning (class)` → `Afternoon (free: study / sport / club / wander)` → `Evening (supper, common room)` → `Night (recap, sleep)`

Each slot is self-contained and saves on exit, so the same game is a 3-minute commute session or a long evening.
Later: weekend days with a different shape (town trip, club day, free exploring).

## Systems

**Classes** (one mini-game family per subject; short, forgiving, graded 0–3 stars):
Potions (stir rhythm — built), Charms (gesture trace), Herbology (tend/prune), Transfiguration (shape puzzle),
Creatures (care/trust), Astronomy (constellations tied to the real calendar).

**Relationships** (the depth layer):
- Each friend has a bond level with tiers (Acquaintance → Friend → Close friend → more), a schedule, a house, a bio, and a **loved tag** (treats / jokes / kindness / focus / daring).
- Every shared activity asks "what do you bring?" Choosing the loved tag doubles the gain and reveals a ♥ so the player *learns* the friend over time. (Built.)
- Tier-up unlocks: new dialogue, new activities together (study partners, team sports, club roles), friend-specific side stories, and gifts/keepsakes.
- Friends should have their own lives: moods, bad days, exams, rivalries, each other. Not just stats waiting for you.
- Near-term: friends also befriend *each other* depending on who you spend time with (group dynamics at the table).

**Clubs & sports:** original sport (placeholder: *lanternball*), a few clubs (gardening, astronomy, choir, cooking, mystery). Joining gives a recurring slot, a role, and a tight friend group.

**Collections:** recipes, pressed plants, creatures, constellations, dorm decor, keepsakes from friends.

**Progression:** terms with soft "showcase" milestones instead of pass/fail exams; seasonal festivals; a house-points cup that never gates anything.

**Soft spooky thread:** the castle is a little alive — staircases that rearrange, portraits with opinions, a ghost librarian. Mystery as texture, not threat.

## Art direction

Cozy pixel art: warm palette shifting by time of day (morning peach, afternoon sage, evening apricot to plum, night indigo), chunky readable sprites,
soft magical glows, parchment-cream UI with a pixel font (Pixelify Sans). Reference point: the first real assets (Professor Quill and the potions classroom).

- Backdrops are portrait 9:16 scenes with a clear floor line around 62-68% down where characters stand; top ~20% and bottom ~30% stay calm for UI.
- Characters are standing full-body sprites on transparent backgrounds, placed over the scene by the game.
- The procedural placeholders in `src/art.js` / `src/sprites.js` are deliberately rough. They keep the game playable and are replaced file by file.
- Budget rule: a small set of beautiful locations (dorm, classroom, library, hall, grounds, common room) beats many mediocre ones.

## Tech notes

- Phaser 4 + Vite. Logical layout is 390×844; the canvas is 780×1688 with camera zoom 2 for crisp hi-dpi text (`ui.frame`).
- All story/content is data (`src/data.js`) so writing and balancing don't need code changes.
- Saves are `localStorage` JSON (`src/state.js`), versioned by key. Capacitor builds will want a native store later.
- Run: `npm install && npm run dev` (open on a phone via the LAN URL). Build: `npm run build`.

## What exists now (vertical slice v0.1)

Pixel-art restyle: title + character creator → hub with day/time + friend bonds → Potions stir mini-game (with a real-art Professor Quill intro) → afternoon & evening activities with 3 friends (companion pick, "what do you bring?" choice, loved-tag discovery, tier-ups) → night recap → next day. Autosaves each slot; Continue resumes.

## Next up

1. Decide the art pipeline (ART_PIPELINE.md) and produce one real location + one real character cutout in the target style (the single biggest unknown).
2. Second class + more variety so a week feels different (timetable by weekday).
3. Friend depth: per-friend schedules, moods, tier-3+ story beats, gifts.
4. Clubs and a first sports match.
5. Audio: ambient room loops, soft UI sounds, a gentle theme.
6. Capacitor wrap + on-device test.

## Open questions

- Ending/endpoint (graduation after N years, or endless)? Deferred until the school loop is solid.
- Romance shape: who is romanceable, can you pursue several, how explicit/timed are arcs? Needs a pass once there are more than three characters.
- Player customization in pixel art (layered hair/skin/robe parts vs a few preset sprites).
