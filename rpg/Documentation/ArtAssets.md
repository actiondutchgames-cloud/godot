# Art Assets

How the art files are named and laid out, so an artist can replace any of them without breaking the game (owner, 2026-12-12). Read this before adding, renaming or replacing any art file.

## Naming

Every art file is named **`<type>_<subject>[_<variant>].png`**, all lower case with underscores (snake_case). The name alone says what the file is, even outside its folder (in a zip, in an email, on an artist's desktop).

| Prefix | Type | Folder | Example |
|---|---|---|---|
| `char_` | Character sprites and customization parts. Parts are `char_<slot>_<style>` | `assets/sprites/characters/` (parts in `parts/<slot>/`) | `char_hair_spiky.png`, `char_tops_tee.png`, `char_body.png` |
| `fx_` | Effects | `assets/sprites/effects/` | `fx_dust_puff.png` |
| `item_` | Item icons. The subject is the item's id (its `.tres` name) | `assets/sprites/items/` | `item_iron_sword.png` ↔ `data/items/iron_sword.tres` |
| `tile_` | Tile sheets for the ground and terrain | `assets/sprites/tiles/` | `tile_cliff.png` |
| `prop_` | World props (trees, buildings, fences) | `assets/sprites/world/` | `prop_house.png` |

A new kind of art (UI, portraits, enemies…) gets a new prefix: add it to this table first (ask the owner), then use it.

Rules:
- **A file's name never changes once the game uses it.** Replacing art means saving over the same file, with the same name.
- **Keep the size and grid.** Code reads frames by position, so a replacement must have the same pixel size and the same frame layout as the table below. If the art needs a bigger frame or more frames, that's a code change: ask first.
- One subject per file: a sheet holds every frame of one thing, never two unrelated things.
- Every art file is listed in the table below. Adding one means adding its row.

## Replacing a file (for the artist)

1. Find the file in the table below and check its size and layout (the linked doc section has the frame-by-frame map).
2. Draw over a copy of the current file so the grid stays put. Keep the transparent background, the navy outline `#23233d` (ArtStyle.md) and, for character parts, the grey colour keys (CharacterArt.md → Grey keys).
3. Save it as PNG over the original file, same name, same folder.
4. Add its path to `tools/sprite_gen/hand_made.txt`. From then on the generator scripts skip that file, so nobody can overwrite the hand-made version by rerunning them.
5. Open the Godot editor so it reimports the file. Don't rename or move art outside the Godot editor: Godot keeps a `.import` file next to each image, and the editor moves both together.

## Every art file

| File | Size (px) | Layout | Made by (`tools/sprite_gen/`) |
|---|---|---|---|
| `assets/sprites/characters/char_base.png` | 32×32 | Locked template: the idle south frame every generated body must match. Not loaded by the game. | `build_parts.py (only on request)` |
| `assets/sprites/characters/parts/body/char_body.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/body/char_body_grip.png` | 1408×160 | Same grid as `char_body.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_parts.py` |
| `assets/sprites/characters/parts/bottoms/char_bottoms_skirt.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/bottoms/char_bottoms_trousers.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/eyes/char_eyes_angry.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/eyes/char_eyes_closed.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/eyes/char_eyes_glint.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/eyes/char_eyes_lashes.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/eyes/char_eyes_plain.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/footwear/char_footwear_boots.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/footwear/char_footwear_boots_grip.png` | 1408×160 | Same grid as `char_footwear_boots.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_parts.py` |
| `assets/sprites/characters/parts/footwear/char_footwear_slippers.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/footwear/char_footwear_slippers_grip.png` | 1408×160 | Same grid as `char_footwear_slippers.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_parts.py` |
| `assets/sprites/characters/parts/footwear/char_footwear_tall_boots.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/footwear/char_footwear_tall_boots_grip.png` | 1408×160 | Same grid as `char_footwear_tall_boots.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_parts.py` |
| `assets/sprites/characters/parts/hair/char_hair_classic.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/hair/char_hair_long.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/hair/char_hair_short.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/hair/char_hair_spiky.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_dress_shirt.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_dress_shirt_grip.png` | 1408×160 | Same grid as `char_tops_dress_shirt.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_no_shirt.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_no_shirt_grip.png` | 1408×160 | Same grid as `char_tops_no_shirt.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_tank_top.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_tank_top_grip.png` | 1408×160 | Same grid as `char_tops_tank_top.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_tee.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_tee_grip.png` | 1408×160 | Same grid as `char_tops_tee.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_tunic.png` | 1408×160 | Character part sheet: 44 columns × 5 rows of 32×32 (CharacterArt.md → Sheet layout). Drawn in the four grey keys. | `build_parts.py` |
| `assets/sprites/characters/parts/tops/char_tops_tunic_grip.png` | 1408×160 | Same grid as `char_tops_tunic.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_parts.py` |
| `assets/sprites/characters/gear/char_gear_archer_cloak.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_archer_cloak_grip.png` | 1408×160 | Same grid as `char_gear_archer_cloak.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_bone_amulet.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_bow_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_chainmail.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_chainmail_grip.png` | 1408×160 | Same grid as `char_gear_chainmail.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_cloth_trousers.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_club_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_dagger_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_greatclub_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_greatmace_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_greatspear_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_greatsword_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_iron_sword_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_leather_boots.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_leather_boots_grip.png` | 1408×160 | Same grid as `char_gear_leather_boots.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_leather_cap.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_leather_gloves.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_leather_gloves_grip.png` | 1408×160 | Same grid as `char_gear_leather_gloves.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_leather_jerkin.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_leather_jerkin_grip.png` | 1408×160 | Same grid as `char_gear_leather_jerkin.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_leather_pants.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_longsword_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_mace_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_offhand_dagger_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_offhand_wand_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_padded_tunic.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_padded_tunic_grip.png` | 1408×160 | Same grid as `char_gear_padded_tunic.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_platebody.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_platebody_grip.png` | 1408×160 | Same grid as `char_gear_platebody.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_platelegs.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_polearm_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_robe_skirt.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_rusty_dagger_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_shield_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_shortsword_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_spear_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_spellbook_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_staff_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_throwing_daggers_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_wand_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_warrior_helmet.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_wizard_hat.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_wizard_robe.png` | 1408×160 | Equipment on the character: 44 columns × 5 rows of 32×32, the part sheet grid (CharacterArt.md → Sheet layout). The item's own fixed colours, not grey keys. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_wizard_robe_grip.png` | 1408×160 | Same grid as `char_gear_wizard_robe.png`, with both hands on a two-handed weapon (CharacterArt.md → Equipment on the character). Baked instead while one is out. | `build_gear.py` |
| `assets/sprites/characters/gear/char_gear_wooden_shield_held.png` | 3008×320 | Held item (weapon or shield): 47 columns × 5 rows (S, SE, E, NE, N) of 64×64, the character's 32×32 frame in the middle of each. Columns 0–43 the item in the hand in each of the character's frames, 44–46 taking it out. The item's own fixed colours. CharacterArt.md → Equipment on the character. | `build_gear.py` |
| `assets/sprites/characters/held/char_umbrella_back.png` | 480×240 | Held umbrella, the part behind the character (the shaft): 10 columns × 5 rows of 48×48, same grid as `char_umbrella_front.png`. CharacterArt.md → Held umbrella. | `build_umbrella.py` |
| `assets/sprites/characters/held/char_umbrella_front.png` | 480×240 | Held umbrella, the part over the character (canopy, handle, drip): 10 columns × 5 rows (S, SE, E, NE, N) of 48×48, the character's 32×32 frame at (8, 16) in each. Columns 0–5 pull out, 6 held, 7–9 a drop. Canopy in the grey keys. CharacterArt.md → Held umbrella. | `build_umbrella.py` |
| `assets/sprites/effects/fx_dust_puff.png` | 32×8 | 4 frames of 8×8, left to right. | `build_effects.py` |
| `assets/sprites/effects/fx_ground_shadow.png` | 18×5 | One frame. Oval under a character's feet. | `build_effects.py` |
| `assets/sprites/items/item_apple.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_archer_cloak.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_bone_amulet.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_book.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_bow.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_chainmail.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_cloth_trousers.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_club.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_copper_ring.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_dagger.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_greatclub.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_greatmace.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_greatspear.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_greatsword.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_iron_sword.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_leather_boots.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_leather_cap.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_leather_gloves.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_leather_jerkin.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_leather_pants.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_leather_pouch.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_longsword.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_mace.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_padded_tunic.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_platebody.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_platelegs.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_polearm.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_robe_skirt.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_rusty_dagger.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_shield.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_shortsword.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_spear.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_spellbook.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_staff.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_throwing_daggers.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_wand.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_warrior_helmet.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_wizard_hat.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_wizard_robe.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/items/item_wooden_shield.png` | 16×16 | One 16×16 icon. | `build_item_icons.py` |
| `assets/sprites/tiles/tile_cliff.png` | 736×96 | Cliff faces (32×16 segments) on top, then 32×32 rim overlays. WorldArt.md → Cliff faces and block tops. | `build_tiles.py` |
| `assets/sprites/tiles/tile_grass_sway.png` | 256×192 | 32×32 tiles, each decorated grass tile followed by its 4 sway frames. WorldArt.md → Swaying grass. | `build_tiles.py` |
| `assets/sprites/tiles/tile_ground.png` | 256×448 | 32×32 tiles, 8 per row: the ground terrains and their 47 edge tiles. Layout: WorldArt.md → Ground tiles. | `build_tiles.py` |
| `assets/sprites/tiles/tile_stairs.png` | 128×48 | 4 frames of 32×48: stairs going up north, south, east, west. | `build_tiles.py` |
| `assets/sprites/tiles/tile_water.png` | 256×800 | 32×32 tiles, each water tile followed by its 4 ripple frames. WorldArt.md → Water. | `build_tiles.py` |
| `assets/sprites/world/prop_bridge.png` | 96×32 | 3 frames of 32×32, left to right: an east-west bridge deck's west end, middle, east end (`GymMap.BridgePiece`). WorldArt.md → Bridges. | `build_tiles.py` |
| `assets/sprites/world/prop_fence.png` | 32×34 | Post, rails and gate panel at fixed spots. WorldArt.md → Fences and gates. | `build_tiles.py` |
| `assets/sprites/world/prop_house.png` | 160×146 | Walls, wall top, floors, roof, door at fixed spots. WorldArt.md → Houses. | `build_tiles.py` |
| `assets/sprites/world/prop_training_dummy.png` | 32×48 | One frame. The post meets the ground on row 46, middle of the frame. WorldArt.md → Training dummy. | `build_training_dummy.py` |
| `assets/sprites/world/prop_tree_shadow.png` | 40×12 | Unused since moving shadows (DayNight.md). Safe to delete with its generator code. | `build_tiles.py` |
| `assets/sprites/world/prop_trees.png` | 128×80 | 2 frames of 64×80: leafy tree, pine. Source for `prop_trees_rustle.png`. | `build_tiles.py` |
| `assets/sprites/world/prop_trees_rustle.png` | 448×160 | 64×80 frames, 7 per row: row 0 leafy tree, row 1 pine; frame 0 still, 1–6 a wave running through the leaves (`TreeProp.RUSTLE_FRAMES`). What the game shows. WorldArt.md → Trees. | `build_tree_rustle.py` (from `prop_trees.png`) |

`assets/sprites/tiles/ground_tileset.tres` is not art: it's the Godot TileSet that cuts `tile_ground.png`, `tile_water.png` and `tile_grass_sway.png` into tiles. It's written by `build_tiles.py` and expects their current layouts.

## Generated art and the lock

Until an artist takes over, the art is drawn by the Python scripts in `tools/sprite_gen/` (README there). Each script saves through `art_lock.py`, which skips every file listed in `tools/sprite_gen/hand_made.txt` and says so in its output. So generated and hand-made art can live side by side: rerunning a generator only refreshes the files nobody has replaced.
