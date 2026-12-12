# Art Style

The overall look of Weros: palette, shading, outlines and the design choices every piece of art follows. Anything marked **TBD** is still open; ask before deciding it.

**Characters** (base body, views, animation, customization parts, the sprite generator) have their own guide: **[CharacterArt.md](CharacterArt.md)**. **World art** (ground tiles, stairs, cliffs, trees and their generator) has **[WorldArt.md](WorldArt.md)**.

## Status

| Area | Status | Where |
|---|---|---|
| Overall style (this page) | **Locked** (2026-12-09) | here |
| Base body for the player and most NPCs | **Locked** | CharacterArt.md |
| Player customization (layered, recoloured parts) | **In place** | CharacterArt.md |
| Facing directions and animation (idle, walk, run) | **In place** (enhanced 2026-12-11: rounder head, breathing idle, 8-frame walk) | CharacterArt.md |
| Ground shadow and run dust | **In place** (2026-12-11) | CharacterArt.md |
| Equipment on the character | **Rule** (owner, 2026-12-12): all worn gear shows on the character; eye toggles hide helm, torso and legs; weapons and shields only show in combat, taken out with an animation. First pass of the art **in place** for the test items | CharacterArt.md → Equipment on the character |
| More animations | Jump, hit, crouch, climb, die **in place** (2026-12-11). Attack, talk and others **TBD** | CharacterArt.md |
| NPC variations | Allowed: keep the rules here, change the details | CharacterArt.md |
| Monsters | Any size and shape; keep the outline and shading rules unless a family gets its own rule | |
| Tiles and environment art | **First pass in place** (2026-12-11): grass, dark grass, flowers and strands, dirt paths, water (sunken, rippling), stairs, grassy cliffs, a leafy tree and a pine. Claude's working choices listed there to confirm | WorldArt.md |
| UI art, icons, fonts | **TBD**. Placeholder item icons (16×16, outline and left-light shading) and a plain navy inventory screen are in place | Items.md |

## Look and feel

- **Pixel art, drawn 1:1** on a 32 px grid. Never draw small and scale up, never mix pixel sizes in one scene.
- **Chunky chibi proportions** for people: oversized head, short body and legs (details in CharacterArt.md).
- **Soft and readable:** a navy outline and two tones per colour; no dithering, no gradients, no anti-aliasing.
- **References are inspiration only.** The owner shared reference images early on with the instruction "do not copy these artists". Never trace or copy another artist's sprites, palettes or characters.

## Rules for all art

1. **Outline:** 1 px, navy `#23233d`, around the silhouette and between major shapes. Never black.
2. **Shading:** 2 tones per colour, base and shadow. Light comes from the **left**: the rightmost pixel of a colour area (next to the outline) takes the shadow tone. A third "accent" tone is allowed only for small highlights or trims (hair shine, collars, boot cuffs).
3. **Mirroring:** art that is flipped for west-facing views is lit from the right in those views. That is accepted; don't redraw to fix it.
4. **Ground line:** anything that stands (characters, NPCs, most monsters) has its feet on row 30 of its 32 px frame, so everything lines up on the same floor.
5. **Godot import:** textures use **Nearest** filtering so pixels stay sharp. Art that gets recoloured in code must import with **Compress Mode = Lossless** (the 2D default).

## Colour palette

Every colour comes as a set with up to four tones:

| Tone | Use |
|---|---|
| base | the main colour |
| shadow | right-edge shading (rule 2) |
| accent | small highlights and trims |
| detail | tiny dark marks (mouth, buttons) |

### Fixed colours

Used as-is everywhere. Never recoloured.

| Use | Hex |
|---|---|
| Outline, eyes, brows | `#23233d` |
| Eye glint | `#fffbf0` |
| Belt | `#6b4226` |
| Buckle, gold trim | `#eac45c` |

### Colour sets

The same sets drive player customization (`data/characters/character_options.tres`).

| Set | Colours (base) |
|---|---|
| Skin | light `#f4c7a1`, tan `#d9a273`, brown `#a86d47`, deep `#6e452c` |
| Hair | brown `#7a4a2a`, black `#35303d`, blonde `#e0b84f`, red `#b5482c`, silver `#c9cad6` |
| Cloth | green `#3f9a5c`, blue `#3d5a8a`, red `#a83c3c`, brown `#8a6440`, purple `#6e4a9a`, grey `#8a8f99`, pink `#e8909c` |
| Leather | brown `#5c3a22`, black `#2e2a33`, tan `#9a6a40` |

Full four-tone values for each set are in `tools/sprite_gen/palettes.py`, the source of truth that the `.tres` is generated from.

### Adding colours

- **New colours** come as a full set (base, shadow, plus accent and detail if the art uses them). The shadow is darker and slightly more saturated than the base.
- **Skin sets:** `accent` is the cheek colour and `detail` is the mouth, so they suit each tone.
- **Pure greys** (equal R, G and B) are reserved as recolour keys in character parts. Give grey-looking fixed colours a slight tint, like the navy outline or the grey cloth `#8a8f99`.

## Open questions (TBD)

- Environment palette: a first set of its own is in WorldArt.md → "Environment colours" (softer than clothes so characters stand out). Claude's working choice: confirm or change.
- Lighting: a day/night colour grade and shadows that move with the sun are in place (2026-12-11, [DayNight.md](DayNight.md)); the grade covers everything, sprites included. The art's own shading stays lit from the left. Lights at night (lanterns, windows) **TBD**.
- UI style, icon size and fonts.
- Monster families and any family-specific rules.
