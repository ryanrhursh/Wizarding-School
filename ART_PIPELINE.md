# Art pipeline

The game loads real art from `public/art/` and falls back to procedural placeholders for anything missing,
so you can replace art one image at a time. After adding files run `npm run art` (rebuilds `public/art/manifest.json`).

## File naming (this is the whole contract)

| Kind | Filename | Notes |
|---|---|---|
| Backdrop | `bg-<place>-<time>.png` | place: `title` `dorm` `classroom` `library` `grounds` `hall`; time: `morning` `afternoon` `evening` `night` |
| Friend portrait | `char-<id>-<expression>.png` | id: `wren` `bram` `odalys`; expression: `neutral` `happy` (more later: `shy` `surprised` `sad`). Transparent PNG. |

Backdrops: portrait **9:16** (e.g. 1080x1920). Keep the top ~20% and bottom ~45% calm and low-detail, since UI cards sit there.
Portraits: transparent PNG, waist-up, ~1000 px tall, centered, same eye line for every character.

## First 13 images to make (everything the slice currently shows)

Backdrops (7): `bg-title-night`, `bg-dorm-morning`, `bg-dorm-night`, `bg-grounds-afternoon`, `bg-hall-evening`, `bg-classroom-morning`, `bg-library-afternoon`
Portraits (6): `char-{wren,bram,odalys}-{neutral,happy}`

## Workflow that keeps one consistent look

1. **Write a style bible once** and reuse it verbatim on every prompt. Starting point:
   > storybook illustration, soft watercolor and gouache, visible paper grain, loose ink outlines, warm muted palette,
   > cozy and slightly spooky, whimsical, children's book picture, gentle lighting
2. **Collect 3-5 reference images** you love in that style and attach them as style references on every generation.
3. **Backdrops:** generate each place once, then make the other times of day by *editing that image* ("same room, now night, lit by candles")
   rather than re-rolling from scratch. That keeps the composition identical. Add "empty center-bottom for dialogue UI" to the prompt.
4. **Characters:** generate one hero image per character (character sheet / full portrait on a plain flat background),
   then produce expressions by editing *that* image ("same character, smiling") so the face stays the same.
   Remove the background (a tool's built-in cut-out, or the open-source `rembg`) and export a transparent PNG.
5. Drop files in `public/art/`, run `npm run art`, `npm run dev`, look at it on your phone.

Known AI weak spots: text inside images (don't ask for signs or books with words), hands, and face drift between generations. Edit, don't re-roll.

## Tool options

- **Hosted tools with style/character reference** (easiest): Midjourney, Leonardo, Gemini / ChatGPT image generation. Test two or three on the same
  character brief across a few scenes and keep whichever holds the face and style best. Rankings online are mostly vendor-written; trust your own test.
- **Local ComfyUI + SDXL/Flux + a style LoRA trained on your references** (most control, most setup).
- **Hand-painted or paint-over** (Procreate/Krita): best cohesion, slowest. A hybrid (generate, then paint over) is a good middle.

Licensing: this is a non-commercial hobby project, so model licenses are not a blocker. If that ever changes (selling, ads, a store listing),
re-check each tool's terms; some open models (e.g. FLUX dev) are non-commercial only. Regenerate the art with a permissive model in that case.

## Asset packs

A search found no ready-made pack that fits: free packs are overwhelmingly pixel art, and the watercolor ones are loose scenes or 3D textures,
not a school set with matching characters. Mixing packs also produces a style clash. Packs are most useful for **sound and music**
(OpenGameArt and Kenney have CC0 sets), not for the main art.
