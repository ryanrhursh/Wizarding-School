# Hollowmere Academy: Godot project (character spike)

Stage 1 of the roadmap in `../DESIGN.md`: Meshy characters in one cozy room with a visual-novel dialogue UI and the friendship core.
Godot **4.7**, **Compatibility** renderer (runs on software GL), 1920x1080 landscape, `canvas_items` stretch.

## Run
1. Open `godot/project.godot` in Godot 4.7 (the first open imports the models; wait for it to finish).
2. Press **F5**.

Command line:
```bash
godot --headless --path godot --import        # import assets
godot --headless --path godot --quit-after 60 # smoke test, must print no errors
godot --path godot                            # run the game
```

## Controls
| Action | Mouse | Keyboard | Controller |
|---|---|---|---|
| Skip typewriter / continue | left click on the box | Space / Enter | A |
| Pick a choice | click it | 1 / 2 / 3, or Up/Down then Space / Enter | D-pad / stick, then A |

A pink heart next to a choice means "this is what the character loves" (revealed the first time you pick their loved tag).

## How it fits together
```
data/characters.json   all content: scene (room + cast + camera), bond rules, characters, conversations
scripts/game_state.gd  autoload GameState: bonds, tiers, loved-tag reveal (ported from src/data.js + src/scenes/Pick.js)
scripts/character_actor.gd  loads a model from its data entry: auto-fit, unlit material, idle animation / procedural fallback
scripts/room_builder.gd     rooms built from primitives + CSG ("potting_shed" now; add a function for another room)
scripts/dialogue_ui.gd      dialogue box, typewriter, choices, expression-portrait slot
scripts/conversation.gd     runs a character's conversation graph against the UI and GameState
scripts/bond_hud.gd         small bond HUD (tier label, bar, heart + loved tag)
scripts/main.gd, scenes/main.tscn   builds everything from data
scripts/spike_capture.gd    verification harness (screenshots + scripted run through real input events)
tools/inspect_model.gd      prints mesh / triangle / skeleton / animation / bbox / texture stats for a model
tools/optimize_glb.mjs      shrinks a Meshy GLB (see below)
```

Bond mechanic: each character has one `loved_tag` (`treats / jokes / kindness / focus / daring`). A choice with a `tag` gives **+1** bond, or **+2** and reveals the heart if it is the loved tag. Tiers come from `bond.tier_thresholds` (`[3, 7]`: tier 2 at bond 3, tier 3 at 7). Tier **labels are per character** (`tier_labels`), so mentors can have their own words for the same mechanic.

## Add a character (data change only)
1. Put the model at `godot/assets/characters/<id>.opt.glb` (see "Optimize" below).
2. Add an entry under `characters` in `data/characters.json`:
   - `id`, `display_name` (`placeholder_name: true` while the name is a placeholder), `model_path`
   - `target_height` (metres), `yaw_offset` (degrees, corrects which way the model faces; 0 = faces the camera), `stage_yaw` (extra turn when placed), `position` `[x, y, z]`
   - `animations`: `{ "idle": "<anim name>", "talk": "...", "walk": "..." }`, names as listed by `tools/inspect_model.gd`. Empty string = not available, so the procedural fallback is used
   - `tier_labels` (3), `tier_lines` (what they say after a non-loved choice, per tier), `loved_tag`, `loved_line`
   - `portraits`: `{ "neutral": { "label", "color", "texture" }, ... }`. Give `texture` a `res://` PNG to replace the coloured placeholder
   - `conversation`: `{ "start", "nodes": { ... } }`, see the header of `scripts/conversation.gd` for the node types
3. Add its id to `scene.cast`. If `model_path` is empty or missing, a primitive stand-in is shown instead.

The loader needs no code changes: it scales to `target_height`, puts the feet on the floor, centres it, swaps every surface material for an **unlit** material that uses only the albedo texture, and plays the mapped idle on loop.

## Optimize a Meshy GLB
Meshy exports are huge (4096 px albedo + normal + metal/rough, ~70k triangles). `tools/optimize_glb.mjs` keeps only the base-colour texture (resized, JPEG), drops the other maps and tangents, and prunes. No Draco / Meshopt / KTX2.
```bash
mkdir -p /tmp/gltf && cd /tmp/gltf && npm i @gltf-transform/core @gltf-transform/functions sharp
node /path/to/godot/tools/optimize_glb.mjs godot/assets/characters/Foo.glb godot/assets/characters/foo.opt.glb 2048 92
```
Keep the original in the repo. It must not be imported (a `Foo.glb.import` containing `importer="skip"` does that; copy `Groundskeeper.glb.import`). Then `godot --headless --path godot --import` and `godot --headless --path godot --script tools/inspect_model.gd -- res://assets/characters/foo.opt.glb`.

## Verify (what produced `art-reference/spike/`)
```bash
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver opengl3 -- --capture=/abs/out --mode=look   # framing, idle/talk/walk motion
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver opengl3 -- --capture=/abs/out --mode=convo  # whole conversation via real input events
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver opengl3 -- --capture=/abs/out --mode=standin
```
Each prints `CHECK ok/FAIL` lines and `RESULT failures=N`. Add `--cast=<id>` for another character.
(The ALSA / `ERR_CANT_OPEN` lines on a machine with no sound card are harmless.)

## Known limitations
- **The Groundskeeper GLB has no skeleton and no animations** (Meshy static export). Idle / talk / walk are a procedural breathe-sway, nod and bob on the whole model. It reads as alive but is not real animation. Rig + animate in Meshy (or add animation GLBs) to get the real thing; the data entry's `animations` map then picks them up with no code change.
- **70k triangles** for one NPC, well over the 5-15k budget in `MESHY_PIPELINE.md`. Fine for a few characters on PC, not for a crowd; decimate (or re-export lower poly) before adding many.
- Unlit shading means no form shading beyond what is painted into the texture. A toon option is not built.
- Portraits are coloured placeholders (no art yet). Meshy faces cannot change expression, hence the 2D portraits.
- Day/time, saving, walking around, and the second character are not built yet.
- Verified under software OpenGL (Mesa llvmpipe) only; not yet seen on a real GPU or with a physical controller.
