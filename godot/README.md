# Hollowmere Academy: Godot project (character spike)

Stage 1 of the roadmap in `../DESIGN.md`: Meshy characters in cozy rooms with a visual-novel dialogue UI and the friendship core.
Two characters (the Groundskeeper and the Headmaster), two rooms (the potting shed, the Headmaster's study).
Godot **4.7**, **Compatibility** renderer (runs on software GL), 1920x1080 landscape, `canvas_items` stretch.

## Run
1. Open `godot/project.godot` in Godot 4.7 (the first open imports the models; wait for it to finish).
2. Press **F5**.

Command line:
```bash
godot --headless --path godot --import        # import assets
godot --headless --path godot --quit-after 60 # smoke test, must print no errors
godot --path godot                            # run the game (the study: Headmaster, then the two-character drop-in)
godot --path godot -- --scene=potting_shed    # the Groundskeeper alone in the potting shed
```

## Controls
| Action | Mouse | Keyboard | Controller |
|---|---|---|---|
| Skip typewriter / continue | left click on the box | Space / Enter | A |
| Pick a choice | click it | 1 / 2 / 3, or Up/Down then Space / Enter | D-pad / stick, then A |

A pink heart next to a choice means "this is what the character loves" (revealed the first time you pick their loved tag).

## How it fits together
```
data/characters.json   all content: scenes (room + cast + camera + sequence + scene conversations), bond rules, characters
scripts/game_state.gd  autoload GameState: bonds, tiers, loved-tag reveal (ported from src/data.js + src/scenes/Pick.js)
scripts/character_actor.gd  loads a model from its data entry: auto-fit, unlit material, idle animation / procedural fallback
scripts/room_builder.gd     rooms built from primitives + CSG ("potting_shed", "headmaster_study"; shared helpers for
                            shelves, plants, candles, lanterns, portraits, windows; add a function for another room)
scripts/dialogue_ui.gd      dialogue box, typewriter, choices, expression-portrait slot
scripts/conversation.gd     runs a conversation graph (a character's, or a scene's multi-speaker one) against the UI and GameState
scripts/bond_hud.gd         small bond HUD, one panel per cast member (tier label, bar with tier notches, progress, heart + loved tag)
scripts/main.gd, scenes/main.tscn   builds the chosen scene from data (`--scene=<id>`, else "start_scene")
scripts/spike_capture.gd    verification harness (screenshots + scripted run through real input events)
tools/inspect_model.gd      prints mesh / triangle / skeleton / animation / bbox / texture stats for a model
tools/optimize_glb.mjs      shrinks a Meshy GLB (see below)
```

Bond mechanic: each character has one `loved_tag` (`treats / jokes / kindness / focus / daring`). A choice with a `tag` gives **+1** bond, or **+2** and reveals the heart if it is the loved tag. Tiers come from `bond.tier_thresholds` (`[3, 7]`: tier 2 at bond 3, tier 3 at 7). Tier **labels are per character** (`tier_labels`), so mentors can have their own words for the same mechanic.
The HUD bar spans the whole track (0 to the top threshold) with a notch at each inner threshold and a readout such as `3 / 7 to Confidant`, so it never looks empty right after a tier-up; at the top tier it turns gold and reads `7 / 7  complete`.

Scenes (`scenes` in the data, `start_scene` picks the default):
- `room`: a `RoomBuilder` room id. `camera`: `position`, `look_at`, `fov`.
- `cast`: character ids, or `{ "id", "position", "stage_yaw" }` to place a character for this scene only (the character entry's own `position` is the default).
- `sequence`: what plays, in order: character ids (their own conversation) or ids from the scene's `conversations`.
- `conversations`: scene conversations, `{ "owner", "start", "nodes" }`. Any node may name a `"speaker"` (default: `owner`); that is how two characters talk in one conversation. A tagged choice changes the bond of the node's speaker.

## Add a character (data change only)
1. Put the model at `godot/assets/characters/<id>.opt.glb` (see "Optimize" below).
2. Add an entry under `characters` in `data/characters.json`:
   - `id`, `display_name` (`placeholder_name: true` while the name is a placeholder), `model_path`
   - `target_height` (metres), `yaw_offset` (degrees, corrects which way the model faces; 0 = faces the camera), `stage_yaw` (extra turn when placed), `position` `[x, y, z]`
   - `animations`: `{ "idle": "<anim name>", "talk": "...", "walk": "..." }`, names as listed by `tools/inspect_model.gd`. Empty string = not available, so the procedural fallback is used
   - `tier_labels` (3), `tier_lines` (what they say after a non-loved choice, per tier), `loved_tag`, `loved_line`
   - `portraits`: `{ "neutral": { "label", "color", "texture" }, ... }`. Give `texture` a `res://` PNG to replace the coloured placeholder
   - `conversation`: `{ "start", "nodes": { ... } }`, see the header of `scripts/conversation.gd` for the node types
3. Add its id to a scene's `cast` (and to its `sequence` to hear their conversation). If `model_path` is empty or missing, a primitive stand-in is shown instead.

The loader needs no code changes: it scales to `target_height`, puts the feet on the floor, centres it, swaps every surface material for an **unlit** material that uses only the albedo texture, and plays the mapped idle on loop.

## Optimize a Meshy GLB
Meshy exports are huge (4096 px albedo + normal + metal/rough, ~70k triangles). `tools/optimize_glb.mjs` keeps only the base-colour texture (resized, JPEG), drops the other maps and tangents, and prunes. No Draco / Meshopt / KTX2.
```bash
mkdir -p /tmp/gltf && cd /tmp/gltf && npm i @gltf-transform/core @gltf-transform/functions sharp
cp /path/to/godot/tools/optimize_glb.mjs /tmp/gltf/   # Node resolves the imports next to the script, so run the copy
cd /path/to/godot && node /tmp/gltf/optimize_glb.mjs assets/characters/Foo.glb assets/characters/foo.opt.glb 2048 92
```
Results so far: Groundskeeper 54.2 MB -> 4.1 MB, Headmaster 50.9 MB -> 3.8 MB (2048 px JPEG albedo, 70k triangles each).
Godot extracts the embedded texture next to the model on import (`foo_0.jpg`); commit it with the `.import` files.
Keep the original in the repo. It must not be imported (a `Foo.glb.import` containing `importer="skip"` does that; copy `Groundskeeper.glb.import`). Then `godot --headless --path godot --import` and `godot --headless --path godot --script tools/inspect_model.gd -- res://assets/characters/foo.opt.glb`.

## Verify (what produced `art-reference/spike/`)
```bash
G='xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver opengl3 --'
eval $G --capture=/abs/out --scene=potting_shed --mode=look                      # framing, scale, feet, texture, idle/talk/walk
eval $G --capture=/abs/out --scene=potting_shed --mode=convo                     # whole conversation via real input events
eval $G --capture=/abs/out --scene=potting_shed --mode=standin                   # missing-model fallback
eval $G --capture=/abs/out --scene=study --cast=headmaster --mode=look
eval $G --capture=/abs/out --scene=study --cast=headmaster --mode=convo
eval $G --capture=/abs/out --scene=study --mode=exchange --name=duo              # both characters: clipping + two-speaker exchange
eval $G --capture=/abs/out --scene=study --mode=hud --name=duo                   # bond HUD mid-track and top-tier states
eval $G --capture=/abs/out --scene=study --cast=headmaster --mode=standin
```
Results are in `art-reference/spike/*_verification.txt` (Groundskeeper 26 checks, Headmaster 29, two-character scene and HUD 31; all ok).
Each prints `CHECK ok/FAIL` lines and `RESULT failures=N`. `--cast=<id>` picks the character under test, `--name=` the file prefix.
`convo` follows the data: the first tagged choice is answered with the loved tag (mouse), the second with a non-loved tag (number key), a plain choice with d-pad + joypad A.
`look` also checks the measured height against `target_height`, the lowest point against the floor, and the share of near-black / near-white pixels the model covers (a missing or broken texture shows up there).
`exchange` checks the characters' bounding boxes against each other and against every piece of furniture, that the speaker is the one in the talk state while the other idles, and that the choice changes only the asking character's bond.
(The ALSA / `ERR_CANT_OPEN` lines on a machine with no sound card are harmless.)

## Known limitations
- **Neither GLB (Groundskeeper, Headmaster) has a skeleton or animations** (Meshy static exports). Idle / talk / walk are a procedural breathe-sway, nod and bob on the whole model. It reads as alive but is not real animation. Rig + animate in Meshy (or add animation GLBs) to get the real thing; the data entry's `animations` map then picks them up with no code change.
- **70k triangles each** (both models), well over the 5-15k budget in `MESHY_PIPELINE.md`. Fine for a few characters on PC, not for a crowd; decimate (or re-export lower poly) before adding many.
- Unlit shading means no form shading beyond what is painted into the texture. A toon option is not built.
- Portraits are coloured placeholders (no art yet). Meshy faces cannot change expression, hence the 2D portraits.
- Day/time, saving and walking around are not built yet. Characters stand still at authored spots; nobody turns to face the speaker.
- Verified under software OpenGL (Mesa llvmpipe) only; not yet seen on a real GPU or with a physical controller.
