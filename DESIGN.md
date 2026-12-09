# Hollowmere Academy: design notes

Working title. A cozy, spooky, whimsical wizarding-school life-sim. Solo project, **PC-first, 3D low-poly, open-world school.**
The fantasy is *belonging*: a timetable, a friend group, a favorite seat in the hall, a castle you actually wander. Not saving the world.

> **IP rule:** everything is original. No Hogwarts, no house names, no canon spells/characters.
> Genre conventions (castle school, owls, moving stairs, a sorting ritual) are fine. Names below are placeholders.

## Direction change log
1. Mobile web game, storybook watercolor (first idea)
2. Mobile web game, **pixel art** (built: Phaser slice in `src/`, playable, kept as a design reference)
3. **PC game, 3D low-poly, open-world school, models made in Meshy, built in Godot 4** (current)

## Decisions

| Question | Decision |
|---|---|
| Platform | **PC** (developed on a Mac; Godot exports Mac and Windows). Mobile is not a target. |
| Engine | **Godot 4** (GLB/FBX import, AnimationPlayer, free). |
| Art | **3D low-poly**, painted/illustrated textures, **unlit or toon shading** so the painted look survives. Characters, props and set pieces generated in **Meshy**. |
| World | **Open-world school you walk around**, built up in stages (see Roadmap). Not the whole castle at once. |
| Player | Customizable student |
| Tone | Gentle, whimsical, a little spooky, cozy. Failure is funny, never punishing. |
| Relationships | The core system. Friends are the reason to come back. **Romance is in** (friendship-first; arcs layered on bond tiers). |
| Expression | Meshy faces are painted into the texture (no blendshapes), so dialogue uses **2D expression portraits** over the 3D world. |
| Scope | Nail the *school* first (daily life, classes, friends, clubs, romance). Endgame/graduation deferred. |
| Release | Hobby project, not for sale. |

## Open world, staged (the main scope risk)

The open world is the hardest part for a solo dev, so grow it in steps and stop when it is good enough:

1. **Spike:** two Meshy characters, rigged + animated (idle, talk, walk), in one cozy room with a dialogue box. Proves the look and the animation quality.
2. **Walkable slice:** one connected area (courtyard + great hall + one classroom). Third-person walk, camera, doors, NPCs standing at "spots", dialogue + choices, day/time passing.
3. **Living slice:** NPC schedules (the day loop), two or three classes as mini-games, bonds that unlock new scenes.
4. **Grow the castle** room by room only where it adds charm.

Environment rule: build from **modular, reusable pieces** (walls, arches, stairs, shelves, props) kitbashed in Godot, not one-off giant meshes. Meshy is strong at characters and props; assemble rooms from a small kit.

## The day loop

`Morning (class)` → `Afternoon (free: study / sport / club / wander)` → `Evening (supper, common room)` → `Night (recap, sleep)`

In the open world the *clock advances as you move and act*; the four slots are the structure underneath (class bells, meals, curfew). Saves happen at slot boundaries.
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

## Tech notes

- Godot 4 project in `godot/` (see "What exists now"). Autoloads planned: `GameState` (day/slot/bonds/skills, saves), `Clock`, `Dialogue` (lines + choices + portrait expressions).
- Content is data (JSON or Godot Resources), ported from `src/data.js`: friends, activities, tiers, loved tags.
- Models: **GLB preferred** (single file, embedded textures). Keep base-colour texture at 1024 px for NPCs; drop normal/roughness/metal and use unlit or toon.
- See `MESHY_PIPELINE.md` for the character and prop workflow.

## What exists now

- **Pixel-art web prototype** (Phaser, `src/`): playable day loop, Potions mini-game, friend bonds with loved-tag discovery, autosave. Kept as a design reference; its data model ports directly. Run: `npm install && npm run dev`.
- **Godot 4.7 project** (`godot/`, see `godot/README.md`): Compatibility renderer, 1920x1080. Two cozy rooms built from primitives/CSG with fixed cameras (the Groundskeeper's potting shed; the Headmaster's study: arched night window, desk with an orrery, fireplace, floating candles, a portrait whose eyes glow), sharing one set of room helpers; scenes are data (room, cast with per-scene placement, camera, which conversations play); a data-driven character loader (`data/characters.json`: model path, height, yaw, position, animation map, tier labels, portraits, loved tag, conversation; swapping a model is a data change); unlit painted-texture materials; visual-novel dialogue UI (typewriter, 2-3 choices, mouse / number keys / Space-Enter / controller, expression-portrait slot as coloured placeholders); the friendship core ported from `src/` (bond, tiers, loved tag = +2 and a heart marker, else +1) in the `GameState` autoload, with a small bond HUD (one panel per character; the bar spans all tiers with notches and reads e.g. "3 / 7 to Confidant", gold "complete" at the top tier). Conversations can have several speakers (a node names its `speaker`), which gives two-character exchanges.
- **Spike character 1/2, the Groundskeeper** (placeholder name "Mr. Mossgrove", loved tag kindness, tiers Acquaintance / Trusted / Confidant): `groundskeeper.opt.glb` (4.1 MB, from the 54.2 MB original), in the room, with a short authored conversation. The Meshy export is unrigged (no skeleton, no animations, 70k triangles), so idle / talk / walk are procedural. Screenshots in `art-reference/spike/`.
- **Spike character 2/2, the Headmaster** (placeholder name "Headmaster Gloamwell", loved tag focus, tiers Acquaintance / Trusted Pupil / Confidant): `headmaster.opt.glb` (3.8 MB, from the 50.9 MB original; also unrigged, 70k triangles, procedural idle / talk / walk). Precise, dryly funny, a little uncanny (clocks that are each right somewhere, a staircase shaped like a question mark, the Lady in Lace portrait). In his study with his own conversation, then a short two-character scene: the Groundskeeper drops in about a whistling moonmint, and his question to the player moves *his* bond. Both are mentor-type adults, so no romance arcs for them. The earlier Charms Professor test model was dropped.

## Next up

1. Rig + animate both spike characters in Meshy (idle/talk/walk) and drop the GLBs in; the data entries already have the animation map. Decide on a lower-poly export (70k triangles each is heavy). Real 2D expression portraits.
2. Small staging touches: the listener turns toward the speaker; per-scene lighting / ambient colour in the data.
3. If the spike looks right, build the walkable slice.
4. Move the web prototype into `prototype-web/` once the Godot project settles.

## Open questions

- Final names for the Groundskeeper ("Mr. Mossgrove") and the Headmaster ("Gloamwell"); both are placeholders. Who are the first friend and the first love interest?
- Does Meshy's auto-rig + animation output look good enough for idle/talk/walk? (The spike answers this.)
- Player character: a fixed look, or customization (layered parts vs presets)?
- Ending/endpoint (graduation, or endless)? Deferred.
- Romance shape: who is romanceable, can you pursue several? Needs a pass once there are more characters.
