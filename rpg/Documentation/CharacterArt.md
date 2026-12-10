# Character Art

Everything needed to change or extend character sprites: the base body, the 8 facing directions, walk and run animation, the layered customization parts, the generator that draws them, and how Godot turns them into animations. General colour and style rules are in [ArtStyle.md](ArtStyle.md); read that first.

Anything marked **TBD** is open; ask the owner before deciding it.

## Quick reference

| Thing | Value |
|---|---|
| Frame size | 32×32 px |
| Directions | 8: S, SE, E, NE, N drawn; NW, W, SW mirrored in code |
| Animations | idle 1 frame, walk 4 frames at 8 fps, run 6 frames at 18 fps |
| Part sheet | 11 columns × 5 rows = 352×160 px |
| Baked sheet | 11 columns × 8 rows = 352×256 px |
| Parts folder | `assets/sprites/characters/parts/<slot>/<id>.png` |
| Generator | `tools/sprite_gen/` (Python + Pillow) |
| Godot code | `scripts/characters/character_sheet.gd`, `character_sprite_baker.gd` |

## The base character

- **File:** `assets/sprites/characters/base_character.png`. **Locked**: the idle, south-facing frame of every generated body must match it pixel for pixel.
- **Look:** chunky chibi: oversized head, short body, short legs.
- **Rows on the 32×32 canvas** (outline included):
  - 0–5: empty headroom for hats, horns, tall or spiky hair
  - 6–19: head (14 rows)
  - 20–26: body (7 rows)
  - 27–30: legs and feet; the soles sit on row 30
  - 31: always empty
- **Width:** 22 px (columns 5–26), symmetrical around the line between columns 15 and 16.
- **Eyes:** 2×2 navy blocks. A cheek pixel sits under and outside each eye, and a 2 px mouth is on the centre line.
- **Arms:** separated from the torso by a 1 px column of the clothing's shadow tone. Hands are 2 px wide.

### Front pixel template

Shadow tones aren't shown; apply the shading rule.

```
................................
................................
................................
................................
................................
................................
..........oooooooooooo..........
........oohhhhhhhhhhhhoo........
.......ohhllhhhhhhhhllhho.......
......ohhhllhhhhhhhhllhhho......
......ohhhhhhhhhhhhhhhhhho......
......ohhhhhhhhhhhhhhhhhho......
......ohhhhsshhhhhhsshhhho......
......ohhsssssssssssssshho......
.....oshsssssssssssssssshso.....
.....oshsseesssssssseesshso.....
.....oshsseesssssssseesshso.....
......osksssssssssssssskso......
......ossssssssmmsssssssso......
.......oooooooooooooooooo.......
........oggggggssggggggo........
.......ogggggggssgggggggo.......
.......oggGggggggggggGggo.......
.......oggGbbbbyybbbbGggo.......
.......ossGggggggggggGsso.......
.......oooggggggggggggooo.......
........oooooooooooooooo........
.........oppppo..oppppo.........
.........oBBBBo..oBBBBo.........
........oBBBBBo..oBBBBBo........
........ooooooo..ooooooo........
................................
```

Legend: `.` transparent · `o` outline · `h` hair · `l` hair accent · `s` skin · `e` eye · `k` cheek · `m` mouth · `g` tunic · `G` arm line · `b` belt · `y` buckle · `p` trousers · `B` boots

## Directions

Only five directions are drawn. The west-facing three are flipped copies made by `CharacterSpriteBaker`:

| Row in part sheet | Facing | Baked row | Mirrored rows |
|---|---|---|---|
| 0 | S (front) | 0 | — |
| 1 | SE | 1 | SW (row 7) |
| 2 | E (side) | 2 | W (row 6) |
| 3 | NE | 3 | NW (row 5) |
| 4 | N (back) | 4 | — |

Because of mirroring, anything lopsided (a side parting, an eye patch, a sword on one hip) swaps sides when facing west, and so does the light. That's accepted. If a future item must stay on one side, it needs its own west-facing rows (**TBD**, ask first).

### How each view is drawn

- **S:** the front template above.
- **SE:**
  - Same head outline as S, with the face shifted right: eyes at columns 12–13 and 21–22, mouth at 17–18.
  - Left ear visible, right ear hidden, more hair on the left.
  - The right arm is 1 px wide.
  - Feet point right.
- **E (side):**
  - **Smaller head:** 16 px wide (columns 8–23), rows 7–19. The owner asked for this: a full-width head looked too big in profile.
  - One eye at columns 19–20, the ear at column 13, hair covering the back of the head.
  - Narrow torso (columns 10–20) with the near arm drawn over it. The far arm is hidden.
  - Both legs hang from the same hip, and the toes point right.
- **NE:** the back of the head, with a sliver of cheek and ear on the right. Feet point right.
- **N:**
  - The back of the head is all hair, with ears at both sides and skin at the nape.
  - No face, buttons, collar, nipples or buckle; the belt still shows.

## Animation

### Sheet layout

Every part PNG uses the same grid, so layers line up frame by frame:

| Columns | Animation | Frames | Speed |
|---|---|---|---|
| 0 | idle | 1 | — |
| 1–4 | walk | 4 | 8 fps |
| 5–10 | run | 6 | 18 fps |

Two steps take 0.5 s walking and about 0.33 s running, which matches the movement speeds in [CharacterController.md](CharacterController.md).

### Walking and running technique

These are the rules the current frames follow. Keep them when adding or redrawing parts.

**Every view**
- **Bob:** the head and body move together, 1 px up on frames where a foot is in the air. Nothing ever drops below the idle height; a downward bob made runs look squashed and hid skirts' feet.
- **Legs only show below the body.** The body is drawn over the legs, and leg pixels hidden behind the torso are removed from the trousers and footwear layers, so a lifted leg never draws trousers over a bare chest.

**Front, back and diagonal views (S, SE, NE, N)**
- **Feet:** the stepping foot lifts 1 px walking and 2 px running. In diagonal views it also moves 1 px toward the facing side.
- **Arms:** the hands go up and down **in turn, never together**. The arm opposite the lifted foot gets shorter, while the other gets 1 px longer:

  | | Shorter arm (hand up) | Other arm |
  |---|---|---|
  | Walk | 1 px | 1 px longer |
  | Run | up to 2 px (reads as a bent arm) | 1 px longer |

- Per-frame poses: `FRONT` table in `build_parts.py`, as (left lift, right lift, bob, left arm, right arm).

**Side view (E)**
- **Stride:**
  - Both legs swing from the same hip (column 14).
  - Walk: feet ±2 px from the hip, with the swinging leg lifted 1 px on the passing frames.
  - Run: feet up to ±4 px. The trailing foot kicks up 1–2 px, and two frames are airborne (both feet up, body 1 px up).
- **Arm bends, doesn't wave.** The near arm swings opposite the near leg and has five poses (`SIDE_ARM`):

  | Pose | Arm |
  |---|---|
  | −2 | Running back: elbow behind, forearm level behind it |
  | −1 | Walking back: upper arm leans back 1 px, forearm follows |
  | 0 | Hanging straight |
  | +1 | Walking forward: upper arm leans forward 1 px, forearm follows |
  | +2 | Running forward: forearm raised level in front |

- **Lean:** on every run frame the head and body sit 1 px forward of the hips.
- Per-frame poses: `SIDE` table, as (near foot x, near lift, far foot x, far lift, bob, arm pose, lean).

## Customization parts

The player is one body plus layered parts. Each part is recoloured with the player's chosen colours, then the layers are stacked by draw order. There is **one body**; long hair, lashes, skirts and so on are options anyone can pick.

| Slot | Folder | Colour set | Draw order | Options |
|---|---|---|---|---|
| Body | `body/` | skin | 0 | body |
| Bottoms (trousers) | `bottoms/` | cloth | 10 | trousers, none (no image, bare legs) |
| Footwear | `footwear/` | leather | 20 | boots, tall boots, slippers |
| Bottoms (skirts) | `bottoms/` | cloth | 25 | skirt (covers the tops of the boots) |
| Top | `tops/` | cloth | 30 | tunic, tee, dress shirt, tank top, no shirt |
| Eyes | `eyes/` | none (fixed colours) | 40 | plain, lashes, glint, angry, closed |
| Hair | `hair/` | hair | 50 | short, long, spiky |

**Owner decisions, keep them:**
- **No trousers:** the bottoms colour picker is disabled (`uses_palette = false`). The chosen colour comes back when trousers or a skirt are picked again.
- **No shirt:** shows a navy line between arms and chest and small nipples that take the **top** colour, so changing the shirt colour changes them. They have low contrast on tan skin and are pink when the top colour is pink.
- **Eye styles:**
  - glint: one off-white pixel at the top-left of each eye
  - angry: a 3 px brow sloping down toward the nose
  - closed: only the bottom row of the eye
  - lashes: one extra pixel on the outer top corner
- **Long hair from behind** covers the back down to the belt. **Skirts** hide most of the leg motion, leaving mostly the feet visible.

### Grey keys (recolouring)

Anything that takes the player's colour is drawn in one of four pure greys. The baker swaps them for the chosen colour set:

| Grey | Hex | Becomes | Used for |
|---|---|---|---|
| 240 | `#f0f0f0` | accent | hair shine, cheeks, boot cuffs, shirt collar, slipper trim |
| 200 | `#c8c8c8` | base | main colour |
| 120 | `#787878` | shadow | right-edge shading |
| 60 | `#3c3c3c` | detail | mouth, shirt buttons |

Fixed colours (outline, eyes, glint, belt, buckle) are drawn in their real colours; see [ArtStyle.md](ArtStyle.md). Every part carries its own navy outline, and everything else is transparent.

## The sprite generator (`tools/sprite_gen/`)

All parts are **generated**, not hand-painted, so changes are made in code and every frame stays consistent. Needs Python 3.10+ and Pillow (`pip install pillow`). `tools/` has a `.gdignore`, so Godot skips it.

| Script | Purpose |
|---|---|
| `build_parts.py` | Draws every part sheet into `assets/sprites/characters/parts/`, **overwriting** them. |
| `build_options.py` | Writes `data/characters/character_options.tres` from its part list and `palettes.py`. |
| `palettes.py` | All colour sets, four tones each. |
| `preview.py` | Bakes sample looks into `tools/sprite_gen/previews/` (sheets and a walk/run GIF), the same way Godot does. Edit `LOOKS` to try combinations. |

Run them from the project folder, e.g. `python tools/sprite_gen/build_parts.py`.

### How `build_parts.py` works

Each frame is assembled from **labelled pieces**. Each piece is a 32×32 grid of letters, offset by the frame's bob and lean, and every part is then cut out of the labels.

| Piece | Code | Labels |
|---|---|---|
| Head (one per direction) | `HEAD` | `o` outline, `h` hair, `l` hair shine, `s` skin, `k` cheek, `m` mouth |
| Eye anchors | `EYES` | (x, y, width, outer side) per direction; eye styles are drawn at these spots |
| Hair styles | `hair_overlay()` | Edits on top of the head labels for long and spiky hair, per direction |
| Torso (one per direction) | `TORSO` | `c` core, `u` shoulder/upper arm, `f` forearm, `x` hand, `n` neck, `L` arm line, `b` belt, `y` buckle, `q`/`r` collar, `v` neck dip, `j` button, `P` nipple, `t` tank-top strap |
| Front arm lengths | `FRONT_ARMS`, `set_arm_length()` | Rewrites the arm columns for a shorter or longer arm |
| Side arm | `SIDE_ARM`, `side_arm()` | The five bend poses |
| Legs | `leg()` | `p` trouser, `C` cuff row (top of the boot), `F` foot. Legs are traced from the hip to the foot with an automatic outline. |
| Skirt | `skirt()` | Shape per direction, attached to the hips |
| Poses | `FRONT`, `SIDE`, `ANIMS` | Per-frame values (see Animation) |

`Frame` turns the labels into each part:
- `body()`: everything becomes skin, with cheeks and mouth on top.
- `hair()`, `eyes()`, `top()`, `bottoms()`, `footwear()`.
- Shading is automatic: `shade_right()` gives the rightmost pixel before an outline the shadow key.

`PARTS` lists every output file.

### Common changes

| To… | Do this |
|---|---|
| Add a hair style | Add a branch in `hair_overlay()` for all 5 directions, add it to `PARTS`, add it to the `hair_styles` list in `build_options.py`. Run `build_parts.py`, then `build_options.py`, then `preview.py`. |
| Add a top / eye style / footwear | Same pattern: a branch in `Frame.top()` / `eyes()` / `footwear()`, an entry in `PARTS` and in `build_options.py`. |
| Add a "none" option | Only in `build_options.py`, with no file; it gets `uses_palette = false` automatically. |
| Add a colour | Add a row to the right list in `palettes.py`, then run `build_options.py`. No art changes. |
| Tweak a pose | Edit `FRONT`, `SIDE` or `SIDE_ARM`. All parts follow, because they're cut from the same labels. |
| Add an animation (e.g. attack) | **TBD, ask first.** Add columns: new pose tables, extend `ANIMS` and `COLS` in `build_parts.py`, and add the animation to `CharacterSheet.ANIMATIONS` and `COLUMNS` in Godot. Every part gets the new columns automatically. |
| Hand-touch a frame | Possible in any pixel editor, but the next `build_parts.py` run overwrites it. Prefer changing the generator. If a part must be hand-made, take it out of `PARTS` and say so here. |

### Checks before committing art

1. **Locked base:** the idle south frame of the body and default outfit still matches `base_character.png`.
2. **Preview:** run `preview.py` and look at `walk_run.gif` for every direction.
3. **No stray pixels:** no single pixel should stick out of a silhouette. This happened once: a leftover outline pixel at the waist when an arm got shorter.
4. **In Godot:** refresh the editor, run `scenes/tests/grid_movement_test.tscn` and press R a few times to try random looks.

## In Godot

- **`CharacterSheet`** (`scripts/characters/character_sheet.gd`): the layout in code: frame size, columns, direction order, mirrored rows, animation frame ranges and speeds, and the grid vector for each direction. Change it together with the generator.
- **`CharacterSpriteBaker`** (`scripts/characters/character_sprite_baker.gd`): recolours and stacks the parts. A full bake takes about 20 ms; bake once when a look changes.

  | Function | Returns |
  |---|---|
  | `bake_sprite_frames(appearance, options)` | `SpriteFrames` with 24 looping animations named `<anim>_<dir>`, e.g. `walk_ne`, `run_w`, `idle_s`. Works on an `AnimatedSprite2D` or `AnimatedSprite3D`. |
  | `bake_sheet_image()` | The full 8-row sheet as an `Image` |
  | `bake()` / `bake_image()` | The single idle south frame (portraits, the character creator) |

- **Data:**
  - `data/characters/character_options.tres` holds every part and colour. It's generated; don't hand-edit it, or the next `build_options.py` run will undo the change.
  - A player's look is a `CharacterAppearance` of option ids (`default_appearance.tres` is the starting look).
- **Import settings:** part PNGs must keep **Compress Mode = Lossless**, or the grey keys shift and recolouring breaks.

## Open questions (TBD)

- More animations: attack, hurt, talk, sit, death…
- NPC sprites: hand-made, or built from these parts with fixed looks?
- Other body types (tall, large, child).
- Hats and held items: their own layer, and whether they need unmirrored west views.
