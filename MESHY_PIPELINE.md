# Meshy pipeline (characters, props, set pieces)

The goal is a consistent, cozy, low-poly look. Meshy faces are painted into the texture (no blendshapes), so expressions come from 2D portraits (see DESIGN.md).

## Characters

1. **Concept image first.** Generate (or pick) one clean full-body concept image: standing, neutral pose, arms slightly away from the body, plain background. Reuse the same style wording for every character.
2. **Image-to-3D** in Meshy with the **low poly / mobile-friendly** option. Aim for roughly **5-15k triangles** (a 9.5k-triangle test model was fine on PC; full-detail exports of ~50 MB need optimizing).
3. **Rig** (Meshy auto-rig) and add **idle, talk (gesturing), walk** animations from its library. *The Groundskeeper export came without a rig or animations, so rigging has to be requested explicitly; check the result before building around it.*
4. **Export GLB** (not FBX). One file, textures embedded. Godot imports it directly.
5. **Name files** `<Id>.glb` for the original Meshy export (kept in the repo, not imported) and `<id>.opt.glb` for the optimized copy the game uses, e.g. `Groundskeeper.glb` / `groundskeeper.opt.glb`. Optimize with `godot/tools/optimize_glb.mjs` (see `godot/README.md`).
6. Keep a **2D expression portrait set** per character (neutral, happy, shy, surprised, sad) from the same concept art, for dialogue.

Pose note: a T-pose or relaxed A-pose rigs and animates more cleanly than a pose with a raised wand and a book under the arm. Hold props separately (see below), or accept that the static pose limits animation.

## Props and set pieces
- Generate props one at a time (books, lanterns, cauldron, chairs, shelves, candles) and furniture/architecture *pieces* (arch, wall segment, staircase, window), not whole rooms.
- Keep them modular: consistent scale, flat-ish bottoms, pivots at the base. Assemble rooms in Godot.
- Same texture style across everything; prefer one painted-illustration look over mixed realism.

## Technical budget (PC, but keep it light)
- NPCs: 5-15k triangles, one material, 1024-2048 px base colour.
- Props: 500-3k triangles. Set pieces: 1-5k.
- Rendering: unlit or toon so the painted textures read true. Do not rely on the normal/roughness/metal maps.

## Checklist per asset
- [ ] Scale sane (character ~1.7 units tall), feet at the origin
- [ ] Facing +Z (or note the facing)
- [ ] Texture embedded, no stray extra maps
- [ ] Triangle count recorded
- [ ] Source concept image saved
