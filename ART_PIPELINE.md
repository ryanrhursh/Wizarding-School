# Art pipeline (pixel art)

The game loads real art from `public/art/` and falls back to procedural pixel placeholders for anything missing,
so you can replace art one image at a time. After adding files run `npm run art` (rebuilds `public/art/manifest.json`), then reload.

## File naming (this is the whole contract)

| Kind | Filename | Notes |
|---|---|---|
| Backdrop | `bg-<place>-<time>.png` | place: `title` `dorm` `classroom` `library` `grounds` `hall`; time: `morning` `afternoon` `evening` `night` |
| Character sprite | `char-<id>-<expression>.png` | id: `wren` `bram` `odalys` `quill`; expression: `neutral` (required) and optionally `happy`. **Full body, standing, transparent background.** |
| Player sprite (optional) | `char-player<0-3>-neutral.png` | one per robe colour in the creator (0 purple, 1 green, 2 red, 3 blue) |

**Backdrops:** portrait **9:16** (e.g. 1080x1920). Landscape images do not work: the game is portrait, and cropping a landscape scene loses most of it.
Composition: keep the top ~20% calm (HUD sits there), put the **floor line about 62-68% down** (characters stand there), keep the bottom ~30% calm (dialogue cards sit there).
**Sprites:** transparent PNG, one character, full body, centered, feet at the bottom edge, ~600+ px tall. Same scale/proportions for every character so they look like one cast.

## Already in
- `char-quill-neutral.png` (Professor Quill, shown in the Potions intro)

## Next 12 to make
Backdrops (7): `bg-title-night`, `bg-dorm-morning`, `bg-dorm-night`, `bg-grounds-afternoon`, `bg-hall-evening`, `bg-classroom-morning`, `bg-library-afternoon`
Sprites (5): `char-wren-neutral`, `char-bram-neutral`, `char-odalys-neutral`, plus `char-wren-happy` / `char-bram-happy` (optional)

## Workflow that keeps one consistent look

1. **Reuse your style references.** Attach the Professor Quill sprite and the potions-classroom scene to every generation as the style reference, and reuse the same style wording.
2. **Backdrops:** ask explicitly for "tall portrait, 9:16 orientation", and describe where the floor is and that the top and bottom are calm/empty.
   Make other times of day by *editing* the same image ("same room, now night, candlelight") so the layout stays identical.
3. **Characters:** one hero image per character in the same tool, full body, standing, flat plain background (a single solid colour).
   Make the expression variant by editing that image ("same character, same pose, smiling").
4. **Cut out the background** (`rembg`, your tool's cut-out, or flood-fill if the background is one flat colour). Check for halos around hair and hats.
5. Keep recurring characters in **one tool**. The same professor drew differently in two tools (hat, glasses, apron), so edit from a base image rather than re-rolling.
6. Drop files in `public/art/`, `npm run art`, `npm run dev`, look on your phone.

Known AI weak spots: text in images (don't ask for signs or readable book titles), hands, and face drift between generations. Edit, don't re-roll.

## Licensing
Hobby project, not for sale, so model/tool licenses are not a blocker. If that ever changes, re-check the terms of the tools you used.
