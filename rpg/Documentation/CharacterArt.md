# Character Art

Everything needed to change or extend character sprites: the base body, the 8 facing directions, idle, walk and run animation, the layered customization parts, equipment shown on the character, the ground shadow and dust puffs, the generator that draws them, and how Godot turns them into animations. General colour and style rules are in [ArtStyle.md](ArtStyle.md); read that first.

Anything marked **TBD** is open; ask the owner before deciding it.

## Quick reference

| Thing | Value |
|---|---|
| Frame size | 32×32 px |
| Directions | 8, all in every sheet: NW, W, SW are flipped copies of NE, E, SE, with the weapon arm swapped in NW and SW ("Directions") |
| Animations | Loops: idle 4 frames at 4 fps (breathing), walk 8 at 16 fps, run 8 at 24 fps, climb 4 at 6 fps, ready 4 at 4 fps (the combat stance). One-shot actions: jump 8 at 12 fps, hit 3 at 10 fps, crouch 3 at 12 fps, die 6 at 8 fps, roll 6 at 20 fps. Gestures over walking: attack and attack_off 4 at 16 fps |
| Part sheet | 62 columns × 8 rows = 1984×256 px |
| Baked sheet | the same |
| Effects | `assets/sprites/effects/`: ground shadow and dust puff, shown by the `GroundShadow` and `DustPuffs` components |
| Parts folder | `assets/sprites/characters/parts/<slot>/<id>.png` |
| Equipment folder | `assets/sprites/characters/gear/char_gear_<item id>.png` (worn items, + `_grip.png`), `char_gear_<item id>_held.png` (weapons and shields) |
| Generator | `tools/sprite_gen/` (Python + Pillow) |
| Godot code | `scripts/characters/character_sheet.gd`, `character_sprite_baker.gd`, `equipment_look.gd`, `ground_shadow.gd`, `dust_puffs.gd` |

## The base character

- **File:** `assets/sprites/characters/char_base.png`. **Locked**: the idle, south-facing frame of every generated body must match it pixel for pixel. It is regenerated from the default look only when the owner asks for a change to the base art.
- **Look:** chunky chibi: oversized, round head, short body, short legs.
- **Revision 2026-12-11** (owner asked to enhance the art, with the Sunnyside devlog on 4/6/8-way movement as a reference): the skull and chin are rounded off (`ROUND` in `build_parts.py`), the fringe has a few hanging tips, short hair has a cowlick, idle breathes, the walk has 8 frames with head follow-through, and characters get a ground shadow and run dust. Then, on the owner's feedback that the torso looked too big, the torso was made 2 px narrower and 1 row shorter, and the head sits 1 row lower (`slim_torso()`, `HEAD_DROP`). The first short hair stays as the **classic** hair option. Colours and every other customization option are unchanged. The earlier base is in git history.
- **Rows on the 32×32 canvas** (outline included):
  - 0–6: empty headroom for hats, horns, tall or spiky hair (short hair's cowlick reaches row 4)
  - 7–20: head (14 rows)
  - 21–26: body (6 rows)
  - 27–30: legs and feet; the soles sit on row 30
  - 31: always empty
- **Width:** 22 px at the head (columns 5–26), 16 px at the body with arms (columns 8–23), symmetrical around the line between columns 15 and 16.
- **Eyes:** 2×2 navy blocks. A cheek pixel sits under and outside each eye, and a 2 px mouth is on the centre line.
- **Arms:** separated from the torso by a 1 px column of the clothing's shadow tone. Hands are 2 px wide.
- **Round head:** the outline narrows over its top four rows (10, 14, 16, 18 px across) and tucks in at the chin, so the head reads as a ball. The side view's smaller head is rounded the same way.
- **Row numbers in `build_parts.py`:** the head pieces (`HEAD`, `ROUND`, `EYES`, `hair_overlay()`) are written one row higher than drawn; `HEAD_DROP` moves them down. The torso templates (`TORSO`) are written at the old width and height; `slim_torso()` cuts two core columns (one in the side view) and the upper-chest row. Column and row numbers in the view notes below are as written in those tables.

### Front pixel template

Shadow tones aren't shown; apply the shading rule.

```
................................
................................
................................
................................
................oo..............
...............olho.............
..............ohho..............
...........oooohhoooo...........
.........oohhhhhhhhhhoo.........
........ohllhhhhhhhhllho........
.......ohhllhhhhhhhhllhho.......
......ohhhhhhhhhhhhhhhhhho......
......ohhhhhhhhhhhhhhhhhho......
......ohhhhsshhhhhhsshhhho......
......ohhsssshhssshsssshho......
.....oshsssssssssssssssshso.....
.....oshsseesssssssseesshso.....
.....oshsseesssssssseesshso.....
......osksssssssssssssskso......
.......osssssssmmssssssso.......
........oooooooooooooooo........
.........ogggggssgggggo.........
........oggGggggggggGggo........
........oggGbbbyybbbGggo........
........ossGggggggggGsso........
........oooggggggggggooo........
.........oooooooooooooo.........
..........opppo..opppo..........
..........oBBBo..oBBBo..........
.........oBBBBo..oBBBBo.........
.........oooooo..oooooo.........
................................
```

Legend: `.` transparent · `o` outline · `h` hair · `l` hair accent · `s` skin · `e` eye · `k` cheek · `m` mouth · `g` tunic · `G` arm line · `b` belt · `y` buckle · `p` trousers · `B` boots

## Directions

Every character sheet (parts, worn gear, held weapons) has all 8 rows, in `CharacterSheet.DIRECTIONS` order. Five views are drawn; the generator makes the west three from their east twins:

| Row | Facing | How it's made |
|---|---|---|
| 0 | S (front) | drawn |
| 1 | SE | drawn |
| 2 | E (side) | drawn |
| 3 | NE | drawn |
| 4 | N (back) | drawn |
| 5 | NW | NE flipped, with the hands' roles swapped first |
| 6 | W (side) | E flipped |
| 7 | SW | SE flipped, with the hands' roles swapped first |

**Why the west rows are in the sheets** (owner, 2026-12-14, after trying combat: "the weapons change hands depending on what side of the enemy we are on"). Until then the five drawn rows were mirrored by `CharacterSpriteBaker`, so the weapon jumped from the right hand to the left when the character turned west. Now NW and SW are drawn as NE and SE with the weapon in the *other* hand (the weapon arm swings in the attack and stance, the two-handed grip crosses the other way), then flipped, so the weapon stays in the right hand in every direction: left on screen in S, SE and SW, right on screen in N, NE and NW. W stays a plain flip of E: in profile the weapon points forward either way. Everything else that's lopsided (a side parting, the light) still swaps sides when facing west, as before. An artist replacing a sheet draws all 8 rows, but the west ones can be flipped copies except for the hands (`build_parts.py` `MIRROR_BASE`, `HAND_SWAPPED`).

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
  - **Round skull:** the back of the head bulges 1 px further back at rows 11–14 and tucks in toward the nape, so the profile is an arc, not a flat edge (the owner said the back looked too flat).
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
| 0–3 | idle | 4 | 4 fps |
| 4–11 | walk | 8 | 16 fps |
| 12–19 | run | 8 | 24 fps |
| 20–27 | jump | 8 | 12 fps, once |
| 28–30 | hit | 3 | 10 fps, once |
| 31–33 | crouch | 3 | 12 fps, once (last frame holds) |
| 34–37 | climb | 4 | 6 fps |
| 38–43 | die | 6 | 8 fps, once (last frame holds) |
| 44–49 | roll | 6 | 20 fps, once (added 2026-12-12 at the end, so every older column kept its place) |
| 50–53 | attack | 4 | 16 fps, once (added 2026-12-13 at the end) |
| 54–57 | ready | 4 | 4 fps, loops (added 2026-12-14 at the end) |
| 58–61 | attack_off | 4 | 16 fps, once (added 2026-12-14 at the end): the off hand's attack when dual wielding |

Two steps take 0.5 s walking and about 0.33 s running, which matches the movement speeds in [CharacterController.md](CharacterController.md). Column 0 (the first idle frame) is the still pose used for portraits and the character creator.

The generator's `ANIMS` and Godot's `CharacterSheet.ANIMATIONS` hold this layout; change them together. `CharacterSheet.STEP_FRAMES` lists the frames where a foot lands (walk 0 and 4, run 0 and 4, jump 6), the same in every view; dust uses them, and footstep sounds can later.

### Actions (added 2026-12-11)

The owner shared general animation references (an idle/walk/run/jump/hit/crouch/climb/die sheet and a contact/recoil/pass/high run-cycle guide) and asked whether 32×32 could carry fuller animation. It does, so these stay at 32×32. All are drawn in place; anything that moves the character (a real jump arc, knockback) belongs to code.

- **Run** now follows contact, recoil, pass, high for each foot (8 frames). The body never drops below idle height (the earlier rule); the high frames lift it 2 px with both feet off the ground (`legs`).
- **Jump:** anticipation, deep crouch, stretch (hands up, head lagging), rise with knees tucked, top (4 px up), fall, squash on landing, recover. Lands on frame 6.
- **Hit:** a flinch with the hands up and eyes squeezed shut, a sag, then back.
- **Crouch:** down in two steps; the last frame holds while crouching.
- **Climb:** always the back view (`VIEW_FOR`), one hand reaching up while the opposite foot steps up. Hands show above the head (`HANDS`); the arms are hidden behind it.
- **Die:** struck, knees buckle, slump, then the standing pose turned on its side with the head behind (`lie_down()`), a small bounce, and still. The last frame holds.
- **Roll** (added 2026-12-12, owner: "yes add a roll to character sheets"): squat, then a tucked ball that tumbles a full turn clockwise over three frames, a landing squat and a rise. 6 frames at 20 fps is 0.3 s, the dodge's length, and `DodgeComponent` speeds it up or slows it to fit if the duration changes. The ball is the normal tucked pose turned in quarter turns around `ROLL_PIVOT` (`roll_turn()`, a pose's `turn` field) and dropped so it rests on `GROUND_ROW`. In the front and back views a tumble can't turn sideways, so the middle frame shows the *other* view upside down (`turn="flip"`, `view`), which reads as the body going head over heels; `POSES_FOR` holds those per-direction tables. Gear and held weapons turn with the body (`held_finish` uses the same pivot).
- **Attack** (added 2026-12-13, owner: "Add some animations and a quick slash or stab effect depending on the weapon"): wind up (weapon arm back, body leaning back), strike (arm forward, leaning in; the weapon swung out), follow through (weapon down, head dipped), recover. 4 frames at 16 fps is 0.25 s. It's a *gesture*, not an action: it plays over standing or walking without stopping the character (`GridCharacter.play_gesture()`), like a WoW auto attack. The front views swing with the left-on-screen arm, the back views with the right-on-screen arm (the main hand). Each frame's `weapon` field (`held`, `out`, `down`) tells `build_gear.py` how to hold the weapon there; stabbing weapons (daggers, spears, wand, throwing daggers) thrust out instead of chopping down, and the bow stays as held while the body draws (`ATTACK_STYLES`, `ATTACK_POSE_MAPS`). Unarmed it reads as a punch. *Working choices.*
- **Ready** (added 2026-12-14, owner: "change the idle animation state into a 'combat ready' half crouch with the weapon drawn when in combat"): knees bent 2 px lower than idle, feet apart, the weapon hand raised a little, breathing low; in the side view leaning in with the weapon arm forward. It replaces idle while the weapons are in hand (`GridCharacter.is_combat_ready`, set by `EquipmentLook`), with or without a weapon. *Working choice* in look.
- **Attack, off hand** (added 2026-12-14, for dual wielding): the attack's swing with the other arm, moving the off-hand weapon (a pose's `off` field, `ATTACK_OFF_F`). In the side view that arm is behind the body, so only the body leans in. *Working choice.*
- **The bow** (added 2026-12-14, owner: "the bow ready animation should be drawing the bow and the fire should be shooting it"): in the ready stance it's drawn, an arrow nocked (from the side: the string pulled back to the cheek, the arrow along it; from the front, where the pull is toward the viewer: the string bent in and the arrow's head at the grip). The attack's strike and follow through loose it (the string straight again, the arrow gone); its recovery draws again (`build_gear.py` `BOW_POSES`).
- Crouching and landing go *below* idle height on purpose (the torso covers more of the legs, which reads as bent knees), and `spread` moves the feet out.
- Per-frame poses are `F(...)` / `S(...)` entries in `FRONT` and `SIDE`; the comment above them lists every field.

### Walking and running technique

These are the rules the current frames follow. Keep them when adding or redrawing parts.

**Every view**
- **Bob:** the body moves 1 px up on frames where a foot is in the air. Nothing ever drops below the idle height; a downward bob made runs look squashed and hid skirts' feet.
- **Head follow-through:** the head may lag the body by a frame on the way up: the body rises, the head sinks 1 px into the collar for that frame, then catches up. It comes down with the body. The head is never higher than the body's bob. Each pose has its own `head_bob` value for this.
- **Idle breathing:** two still frames, then the shoulders rise 1 px (the head lagging a frame, the hands staying where they are), then back.
- **Legs only show below the body.** The body is drawn over the legs, and leg pixels hidden behind the torso are removed from the trousers and footwear layers, so a lifted leg never draws trousers over a bare chest.

**Front, back and diagonal views (S, SE, NE, N)**
- **Legs (changed 2026-12-11):** each leg is 3 px wide with a 2 px gap, the toe pointing outward (to the right in diagonal views). The owner said the front walk and run legs looked weird: the old 4 px legs with wide toes read as flippers.
- **Feet:** the stepping foot lifts 1 px walking, and up to 2 px running. A lifted foot is foreshortened: one row tall instead of two, no toe, and 1 px in toward the body, so it reads as a knee coming forward rather than a foot sliding up. On the run's high frames the landing leg reaches down while the other tucks. In diagonal views the lifted foot also moves 1 px toward the facing side.
- **Arms:** the hands go up and down **in turn, never together**. The arm opposite the lifted foot gets shorter, while the other gets 1 px longer:

  | | Shorter arm (hand up) | Other arm |
  |---|---|---|
  | Walk | 1 px | 1 px longer |
  | Run | up to 2 px (reads as a bent arm) | 1 px longer |

- Per-frame poses: `FRONT` table in `build_parts.py`, as (left lift, right lift, bob, left arm, right arm, head bob).

**Side view (E)**
- **Stride:**
  - Both legs swing from the same hip (column 14).
  - Walk: feet ±3 px from the hip at the contact frames. The swinging leg lifts 1 px, then 2 px as it passes the standing leg (1 px in front of it, so the two legs stay readable).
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
- Per-frame poses: `SIDE` table, as (near foot x, near lift, far foot x, far lift, bob, arm pose, lean, head bob).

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
| Hair | `hair/` | hair | 50 | short (with a cowlick), classic (the first short hair: squarer top, straight fringe), long, spiky |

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

## Ground shadow and dust

Every character can stand on a soft shadow and kick up dust when it runs. These are not customization parts: they don't change with the look, and they live outside the character sheet so they stay on the ground.

| Sprite | File | Look |
|---|---|---|
| Ground shadow | `assets/sprites/effects/fx_ground_shadow.png` (18×5) | Flat navy `#23233d` at about 30% opacity, a flat oval centred on the feet (column 16, row 30 of the frame) |
| Dust puff | `assets/sprites/effects/fx_dust_puff.png` (4 frames of 8×8) | Off-white `#fffbf0` with a warm shade `#d8d0c0` on the right and bottom; grows, then breaks up. No outline, so it reads as soft. |

- Both are drawn by `tools/sprite_gen/build_effects.py`.
- **Working choices (Claude, 2026-12-11; change if wanted):** effects break the navy-outline rule (rule 1 in ArtStyle.md) on purpose, and the shadow is see-through. Dust only shows when running and when landing a hop down a ledge, not when walking.
- In Godot, the `GroundShadow` and `DustPuffs` components show them; see [CharacterController.md](CharacterController.md) → "Shadow and dust".

### Attack effects (added 2026-12-13)

A quick slash or stab for each melee auto attack (owner, 2026-12-13: "a quick slash or stab effect depending on the weapon"), shown by `AttackView` ([Combat.md](Combat.md)) in front of the attacker where the weapon sweeps (since 2026-12-14; it was on the target before). A projectile's landing shows a small stab on the target.

| Sprite | File | Look |
|---|---|---|
| Slash | `assets/sprites/effects/fx_attack_slash.png` (128×64) | A crescent arc that sweeps in, flashes brightest, then thins and fades. Blades, clubs, maces, staff. |
| Stab | `assets/sprites/effects/fx_attack_stab.png` (128×64) | A thrust line that shoots out with a cross-shaped flash at its point, then shrinks back. Daggers, spears, polearm, wand, throwing daggers, bow, and an unarmed punch. |

- 4 frames of 32×32 in two rows: row 0 points east, row 1 south-east. Godot turns them by quarter turns for the other six directions, so a sheet holds all 8. Played at 16 fps (0.25 s), the length of the swing.
- Colours: core `#fffbf0` (the dust's off-white), edge `#f2d27a` warm gold, fading to see-through. No outline, like the dust (*working choices*).
- Drawn by `tools/sprite_gen/build_effects.py`.
- **Projectiles** (added 2026-12-14, owner: "an arrow that flies out for arrows. actual projectiles"): `fx_projectile_arrow.png` (red and white fletching, wooden shaft, steel head), `fx_projectile_dagger.png` (a thrown dagger, point first), `fx_projectile_bolt.png` (a wand's bolt: a bright core in a pulsing purple glow with a short trail; 4 frames). 16×16 frames in the same two rows (east, south-east), navy outline. *Working choices.*

## Held umbrella

Owner's ask (2026-12-12): NPCs pull out an umbrella when it rains, "an animation to pull it out, then they hold it, and then they put it away when the rain clears." Choices marked *working choice* are Claude's; change them if wanted.

- **Not a customization part.** It's its own pair of sheets in `assets/sprites/characters/held/`, drawn over the character by the `HeldUmbrella` component, so the part sheets didn't change. The arm stays down: the character holds the handle at its side and the shaft goes up behind the head (*working choice*; a raised-arm pose would need new columns in every part sheet).
- **Two sheets, one grid:** `char_umbrella_front.png` (drawn over the character: canopy, handle under the hand, the closed umbrella while it's pulled out, the drip) and `char_umbrella_back.png` (drawn behind: the shaft). 10 columns × 5 rows of **48×48**; the character's 32×32 frame sits at (8, 16) in each frame, leaving 16 rows above the head for the canopy. Rows are S, SE, E, NE, N like the part sheets; west views flip the east ones.
- **Columns:** 0 just pulled out, pointing down past the leg · 1 swung out and up · 2 raised past the head, still closed · 3 half open · 4 popped open (a row higher, a pixel wider each side) · 5 settled · 6 held · 7–9 a drop gathers at the canopy's right edge and falls. Putting it away plays 5 → 0 backwards. Pulling out and putting away run at 10 fps (0.6 s); a drop runs at 8 fps every 1.5–4 s while held.
- **Look:** a round canopy 28 px wide whose scalloped rim sits on the top of the hair (row 8 of the character frame, so spiky tips go under it), two ribs, a gold tip; shaft and handle in the belt brown `#6b4226`. The canopy is in the grey keys and takes a cloth colour: `NpcData.umbrella_color` (old man red, quest giver pink: *working choice*; empty picks a random cloth colour). The drop is a pale blue `#b4ccec` with no outline, like the effects. Held in the character's right hand (left on screen), the near hand in the side view.
- **When:** it comes out once the weather's `rain_amount` reaches 0.3 and goes away once it falls to 0.1 (so mid-fade it doesn't flicker), each NPC after its own random 0.3–2.5 s (*working choice*). A scene that starts in the rain starts with umbrellas up. Hidden during an action (jump, climb…).
- **Generator:** `tools/sprite_gen/build_umbrella.py` (`frames()` lists every column; `HAND` and `CANOPY_X` place it per view). Saves through `art_lock.py`.
- **In Godot:** `HeldUmbrella` (`scripts/characters/held_umbrella.gd`), a `CharacterComponent` on `npc.tscn` as `Umbrella`. It adds two `Sprite2D`s to the character's sprite (the back one with `show_behind_parent`), so they follow its height, hops and size. Recoloured sheets are shared per colour (`CharacterSpriteBaker.recolor_texture()`). The level hands NPCs the weather with `Npc.set_weather()` (the Gym does it in `_set_up_npcs()`). Not on the player yet.

## Equipment on the character

**Standing rules (owner, 2026-12-12), for every piece of gear from now on:**

1. **Any equipment the player wears shows on the player.** Every item that goes in an equipment slot gets art on the character, not just an icon.
2. **The player can hide helm, torso and legs.** On the character screen a small eye icon sits next to the helm, torso and legs slots; clicking it hides that item's look (the item stays equipped and keeps its stats) and clicking again shows it. Only those three slots have the eye.
3. **Weapons and shields don't show at first.** When the player engages in combat, the main hand and off hand appear with an animation of them being taken out; when the player disengages they're put away again (the same animation backwards). Engaging is in [Combat.md](Combat.md).

New equipment art must follow these rules. Choices below marked *working choice* are Claude's; change them if wanted.

- **Not customization parts.** Gear sheets live in `assets/sprites/characters/gear/` and are drawn in the item's own fixed colours (the colours of its 16×16 icon), not the grey keys, so an item looks the same on everyone (*working choice*). They're not in `character_options.tres`; the item points at them (`ItemData.worn_texture`, `held_texture`, Items.md → "Item data").
- **`char_gear_<item id>.png`** (worn items, not weapons or shields): exactly the part sheet grid (50 columns × 5 rows of 32×32, "Sheet layout"), so the gear follows every pose of every animation. The baker stacks it with the look's parts at its slot's draw order:

  | Slot | Draw order | Sits |
  |---|---|---|
  | Legs | 12 | over trousers, under footwear |
  | Feet | 22 | over footwear, under a skirt |
  | Torso | 35 | over the top |
  | Hands | 37 | over the torso |
  | Accessories | 38, 39 | over the hands |
  | Helm | 60 | over the hair |

  The orders are `EquipmentLook.DRAW_ORDERS`; change them there.
- **Hair under a helm.** A helm sheet may paint magenta `#ff00ff` pixels: the baker erases whatever is under them (hair sticking out past the helm) and draws nothing there (`AppearancePart.has_clear_pixels`, set for the helm slot only). The leather cap and warrior helmet clear every hair style's pixels above their rim, the wizard hat everything of the head above its brim, and the archer cloak's hood every hair pixel outside it above the face, so spiky hair and the cowlick don't poke through (`clear_hair_above()`).
- **Weapons and shields are held, not baked** (owner, 2026-12-12: "we can have slots on the normal character animations… where we slot it into their hands"). Each has **`char_gear_<item id>_held.png`**: 65 columns × 8 rows of **64×64**, with the character's 32×32 frame in the middle (16 pixels from each edge), so long weapons like the greatsword aren't cut off at the frame's edge. Columns 0–61 match the part sheet columns: the generator finds the hand in each of the character's frames and draws the item there, so it swings with the arm while walking and lies down with the body. Columns 62–64 are taking it out, over the idle pose (they were 44–46 until the roll columns were added on 2026-12-12, 50–52 until the attack on 2026-12-13, 54–56 until the ready stance and 58–60 until the off-hand attack, both on 2026-12-14). Sword and dagger: 62 pointing down at the side · 63 swung out · 64 raised with a glint. Shield: edge-on · half turned · facing out with a glint. Played at 10 fps (`EquipmentLook.frames_per_second`); putting away plays them backwards. Taking out is hidden during an action (jump, climb…).
- **Depth:** held items are drawn over the character in the S, SE and E views, and **behind it in the NE, N and NW views** (`EquipmentLook.BEHIND_ROWS`; owner, 2026-12-12: from behind, the player is in front of the shield). The main hand is the character's right hand (left on screen in S, SE and SW, the near hand in E and W, right on screen in NE, N and NW); the shield is on the left arm, seen edge-on past the chest in the side view (*working choice*). The hands stay the same facing west ("Directions"); `build_gear.py` asks `main_side()` / `off_side()` for the hand in each frame.
- **Two-handed weapons are held in both hands** (owner, 2026-12-12). The grip pose (`two_hand_grip()` in `build_parts.py`): in the front views the right arm keeps its pose and the left forearm crosses the hips under the belt, its hand next to the right one; in the back views both forearms reach forward out of sight (the weapon is held where the right one goes, behind the body); in the side view the near forearm is raised forward with the far hand just past it. Every part and worn item whose look changes in that pose (the body, tops, boots that show more under the shorter arms, torso armour, gloves, the cloak) has a **`_grip.png`** sheet next to its usual one; while a two-handed weapon is out the character is baked from those (`CharacterSpriteBaker` variant `grip`). Each two-handed weapon is held its own way (`TWO_HANDED_POSES`, *working choices*): greatsword up beside the head; greatspear levelled outward, point a little up; polearm upright at the side; staff nearly upright in front, its head above the shoulder; greatclub and greatmace low, heads down by the feet; bow upright in the fist.
- **The 2026-12-12 set** (Items.md → "Item set"), all *working choices* in look:
  - **Helmets:** wizard hat (a tall purple cone with a gold band and wide brim, its tip flopping toward the back), archer cloak (a green hood with the face open in the front views, a darker rim round the face, a see-through navy shade over the top of the face (so it works on any skin) as if the hood hides it, a point behind in the side view, a capelet over the shoulders with a gold clasp, and from behind a cloak down the back; all of it in the helm sheet, drawn over the hair), warrior helmet (a steel dome with a dark rim, cheek guards, a nose guard in front, a neck guard behind).
  - **Chest:** wizard robe (purple, long sleeves, gold trim down the front and collar, a gold sash with a blue gem), leather jerkin (sleeveless, laced, belt over it), platebody (steel with a bright ridge and pauldrons, dark rims), chainmail (light and dark links in a checker, long sleeves). All are one row longer than the shirt, like the padded tunic.
  - **Legs:** platelegs (steel with a highlight down the front edge), leather pants (tan, so they stand out from brown boots, with dark turn-ups), robe skirt (a long purple skirt from the hips to the ground with a gold hem; owner, 2026-12-12: it goes over the feet, drawn over the footwear and boots at draw order 25 (`ItemData.covers_feet`, `EquipmentLook.OVER_FEET_ORDER`), but its hem follows the feet under it in every frame: down to the ground over each foot, a row higher between them, lifting with a lifted foot).
  - **Weapons in hand:** swung weapons (daggers, swords, clubs, maces, wand, throwing daggers) are held up and out like the sword; long ones (spear, greatspear, staff, polearm) upright, leaning outward so they clear the head. In the side view everything points forward and a little up. The bow is held upright with its grip in the fist and its string on the outside in the front and back views, seen whole from the side. Two-handed weapons are held in both hands (above). The greatclub's head is 5 pixels wide, studded, so it reads from the front and back too.
  - **Off hand:** the shield (steel rim, blue field, steel boss) and the spellbook (red with a gold sigil; its spine shows past the chest from the side) take out like the wooden shield. The off-hand dagger and wand are the main-hand drawings in the off hand: nothing shows in the side view, where that hand is behind the body.
- **Items with no look yet:** the copper ring (too small to read at 32 px; *working choice*), the leather pouch (a container, no slot), apples and books. An item without `worn_texture` simply doesn't show.
- **Generator:** `tools/sprite_gen/build_gear.py`. Every frame is cut from the same labelled pieces as `build_parts.py` (`Frame`), so a cap sits on the head however it bobs and a sword stays in the hand however the arm swings. `WORN` lists each item's drawing function; `DRAW_POSES` makes an item a held one and lists its taking-out columns. Held items are drawn on a 64×64 canvas around the frame (`HELD`; the helpers take frame coordinates on either size). Most weapons are an upright pattern in `WEAPONS` (tip to butt, the row in the fist marked) that `line_weapon()` lays along the way the weapon points from the hand it finds in each frame (`SWUNG`, `UPRIGHT`, `SIDE_HELD`, `TWO_HANDED_POSES`), mirrored for the hand it's in; a new sword or spear is one line there. `shield()` draws anything held flat in the off hand from a front and back pattern. Saves through `art_lock.py`.
- **In Godot:** `EquipmentLook` (`scripts/characters/equipment_look.gd`), a `CharacterComponent` on the player as `Look`, with `equipment` and `combat` set. It bakes two sets of frames (weapons away, and weapons out: the same unless a two-handed weapon needs the `_grip` sheets) whenever the look or the gear changes, so drawing only swaps them. The held sheets play on two `Sprite2D`s added to the character's sprite (off hand under main hand), which follow the sprite's animation and frame (`frame_changed`, `animation_changed`) and go behind it (`show_behind_parent`) in the back views. Once it's there, change the look with `EquipmentLook.set_look()`, not `CharacterSpriteBaker.apply_to()`. `look_changed` fires after every swap (the character screen's portrait follows it). The eye toggles are `EyeToggle` buttons (`scripts/ui/eye_toggle.gd`); hidden slots are kept by `EquipmentComponent.set_look_shown()`.
- **Known limits (TBD):** NPCs don't wear gear yet; the bow's string is on the wrong side in the front views (reads better at this size); a main-hand weapon worn in the off hand (dual wielding, not on yet) would show in the main hand; a hidden slot isn't saved (nothing is saved yet); the shield in the back views shows its back, flat brown; the staff's head overlaps the edge of the head a little in the front views.

## The sprite generator (`tools/sprite_gen/`)

All parts are **generated**, not hand-painted, so changes are made in code and every frame stays consistent. Needs Python 3.10+ and Pillow (`pip install pillow`). `tools/` has a `.gdignore`, so Godot skips it.

| Script | Purpose |
|---|---|
| `build_parts.py` | Draws every part sheet into `assets/sprites/characters/parts/`, **overwriting** them. |
| `build_effects.py` | Draws the ground shadow and dust puff into `assets/sprites/effects/`, **overwriting** them. |
| `build_umbrella.py` | Draws the held umbrella into `assets/sprites/characters/held/`, **overwriting** it. See "Held umbrella". |
| `build_gear.py` | Draws equipment on the character into `assets/sprites/characters/gear/`, **overwriting** it. See "Equipment on the character". |
| `build_options.py` | Writes `data/characters/character_options.tres` from its part list and `palettes.py`. |
| `palettes.py` | All colour sets, four tones each. |
| `preview.py` | Bakes sample looks into `tools/sprite_gen/previews/` (sheets and an idle/walk/run GIF with the shadow and run dust), the same way Godot does. Edit `LOOKS` to try combinations. |

Run them from the project folder, e.g. `python tools/sprite_gen/build_parts.py`.

### How `build_parts.py` works

Each frame is assembled from **labelled pieces**. Each piece is a 32×32 grid of letters, offset by the frame's bob and lean, and every part is then cut out of the labels.

| Piece | Code | Labels |
|---|---|---|
| Head (one per direction) | `HEAD`, `ROUND`, `round_head()` | `o` outline, `h` hair, `l` hair shine, `s` skin, `k` cheek, `m` mouth. `ROUND` trims the corners of each head to round it and re-outlines the cut edge; the fringe tips are added after. |
| Eye anchors | `EYES` | (x, y, width, outer side) per direction; eye styles are drawn at these spots |
| Hair styles | `hair_overlay()` | Edits on top of the head labels per direction: the cowlick for short hair, the unrounded top for classic (from `HEAD_SQUARE`), long and spiky hair |
| Torso (one per direction) | `TORSO` | `c` core, `u` shoulder/upper arm, `f` forearm, `x` hand, `n` neck, `L` arm line, `b` belt, `y` buckle, `q`/`r` collar, `v` neck dip, `j` button, `P` nipple, `t` tank-top strap |
| Front arm lengths | `FRONT_ARMS`, `set_arm_length()` | Rewrites the arm columns for a shorter or longer arm |
| Side arm | `SIDE_ARM`, `side_arm()` | The five bend poses |
| Legs | `leg()` | `p` trouser, `C` cuff row (top of the boot), `F` foot. Legs are traced from the hip to the foot with an automatic outline. |
| Skirt | `skirt()` | Shape per direction, attached to the hips |
| Poses | `FRONT`, `SIDE`, `ANIMS` | Per-frame values (see Animation). `ANIMS` is the column layout: (name, first column, frame count). |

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
| Add an animation (e.g. attack) | Ask the owner what it should look like first. Add columns: new pose tables and an entry in `ANIMS` in `build_parts.py` (`COLS` follows), then add the animation to `CharacterSheet.ANIMATIONS` and `COLUMNS` in Godot, and to `FPS` in `preview.py`. Every part gets the new columns automatically. |
| Hand-touch a frame | Possible in any pixel editor, but the next `build_parts.py` run overwrites it. Prefer changing the generator. If a part must be hand-made, take it out of `PARTS` and say so here. |

### Checks before committing art

1. **Locked base:** the idle south frame of the body and default outfit still matches `char_base.png`.
2. **Preview:** run `build_effects.py` (once) and `preview.py`, and look at `walk_run.gif` for every direction.
3. **No stray pixels:** no single pixel should stick out of a silhouette. This happened once: a leftover outline pixel at the waist when an arm got shorter.
4. **In Godot:** refresh the editor, run `scenes/tests/grid_movement_test.tscn` and press R a few times to try random looks. Hold Shift to check the run dust.

## In Godot

- **`CharacterSheet`** (`scripts/characters/character_sheet.gd`): the layout in code: frame size, columns, direction order (`get_row()`; the 5-row mirrored layout is only for the umbrella), animation frame ranges and speeds, and the grid vector for each direction. Change it together with the generator.
- **`CharacterSpriteBaker`** (`scripts/characters/character_sprite_baker.gd`): recolours and stacks the parts. A full bake takes about 20 ms; bake once when a look changes.

  | Function | Returns |
  |---|---|
  | `bake_sprite_frames(appearance, options, extra_parts)` | `SpriteFrames` with 96 animations (12 × 8 directions) named `<anim>_<dir>`, e.g. `walk_ne`, `jump_w`, `idle_s`. Loops as `CharacterSheet.ANIMATIONS` says. Works on an `AnimatedSprite2D` or `AnimatedSprite3D`. `extra_parts` (optional) are stacked with the look's parts: the gear sheets (`EquipmentLook`). `variant` (optional) uses each part's `<sheet>_<variant>.png` where there is one, e.g. `grip`. |
  | `bake_sheet_image()` | The full 8-row sheet as an `Image` |
  | `bake()` / `bake_image()` | The single idle south frame (portraits, the character creator) |

- **`GridCharacter.play_gesture()`**: plays a gesture (the attack) over the gait: the character keeps moving and turning, and a turn mid-swing carries on from the same frame in the new direction. An action or a dodge roll ends it.
- **Data:**
  - `data/characters/character_options.tres` holds every part and colour. It's generated; don't hand-edit it, or the next `build_options.py` run will undo the change.
  - A player's look is a `CharacterAppearance` of option ids (`default_appearance.tres` is the starting look).
- **Import settings:** part PNGs must keep **Compress Mode = Lossless**, or the grey keys shift and recolouring breaks.

## Open questions (TBD)

- More animations: attack, talk, sit, use item…
- Should hit flash the sprite white, and should a jump really leave the ground (crossing gaps) or stay cosmetic?
- NPC sprites: hand-made, or built from these parts with fixed looks?
- Other body types (tall, large, child).
- The umbrella ("Held umbrella") is still mirrored for west, so it changes hands there; weapons don't since 2026-12-14.
- An attack animation, and how weapons swing in it.
