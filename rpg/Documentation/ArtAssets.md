# Art Assets

How the art files are named and laid out, so an artist can replace any of them without breaking the game (owner, 2026-12-12). Read this before adding, renaming or replacing any art file.

## Naming

Every art file is named **`<type>_<subject>[_<variant>].png`**, all lower case with underscores (snake_case). The name alone says what the file is, even outside its folder (in a zip, in an email, on an artist's desktop).

| Prefix | Type | Folder | Example |
|---|---|---|---|
| `char_` | Character sprites and customization parts. Parts are `char_<slot>_<style>` | `assets/sprites/characters/` (parts in `parts/<slot>/`) | `char_hair_spiky.png`, `char_tops_tee.png`, `char_body.png` |
| `fx_` | Effects | `assets/sprites/effects/` | `fx_dust_puff.png` |
| `item_` | Item icons. The subject is the item's id (its `.tres` name) | `assets/sprites/items/` | `item_iron_sword.png` ↔ `data/items/iron_sword.tres` |
| `skill_` | Skill icons. The subject is the skill's id (its `.tres` name). *Working choice, to confirm (2026-12-14)* | `assets/sprites/skills/` | `skill_kick.png` ↔ `data/skills/kick.tres` |
| `tile_` | Tile sheets for the ground and terrain | `assets/sprites/tiles/` | `tile_cliff.png` |
| `prop_` | World props (trees, buildings, fences) | `assets/sprites/world/` | `prop_house.png` |

A new kind of art (UI, portraits, enemies…) gets a new prefix: add it to this table first (ask the owner), then use it.

Rules:
- **A file's name never changes once the game uses it.** Replacing art means saving over the same file, with the same name.
- **Keep the size and grid.** Code reads frames by position, so a replacement must have the same pixel size and the same frame layout as the table below. If the art needs a bigger frame or more frames, that's a code change: ask first.
- One subject per file: a sheet holds every frame of one thing, never two unrelated things.
- Every art file is listed in `ArtManifest.md`. Adding one means adding its row there.

## Replacing a file (for the artist)

1. Find the file in the table below and check its size and layout (the linked doc section has the frame-by-frame map).
2. Draw over a copy of the current file so the grid stays put. Keep the transparent background, the navy outline `#23233d` (ArtStyle.md) and, for character parts, the grey colour keys (CharacterArt.md → Grey keys).
3. Save it as PNG over the original file, same name, same folder.
4. Add its path to `tools/sprite_gen/hand_made.txt`. From then on the generator scripts skip that file, so nobody can overwrite the hand-made version by rerunning them.
5. Open the Godot editor so it reimports the file. Don't rename or move art outside the Godot editor: Godot keeps a `.import` file next to each image, and the editor moves both together.

## Every art file

The full list (size, layout, generator of every file) is in `ArtManifest.md`. Add every new art file there; search it with grep rather than reading it whole.

## Generated art and the lock

Until an artist takes over, the art is drawn by the Python scripts in `tools/sprite_gen/` (README there). Each script saves through `art_lock.py`, which skips every file listed in `tools/sprite_gen/hand_made.txt` and says so in its output. So generated and hand-made art can live side by side: rerunning a generator only refreshes the files nobody has replaced.
