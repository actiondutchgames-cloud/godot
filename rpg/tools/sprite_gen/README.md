# Sprite generators

Python scripts that build the player customization parts (guide: `Documentation/CharacterArt.md`), the item icons and the world tiles and trees (guide: `Documentation/WorldArt.md`).

**Needs:** Python 3.10+ and Pillow (`pip install pillow`).

| Script | What it does |
|---|---|
| `build_parts.py` | Draws every part as a 50×5 animation sheet (idle, walk, run, jump, hit, crouch, climb, die, roll) into `assets/sprites/characters/parts/`. Overwrites them. |
| `build_effects.py` | Draws the ground shadow and dust puff into `assets/sprites/effects/`. Overwrites them. |
| `build_umbrella.py` | Draws the umbrella characters hold in the rain (pull out, hold, drip) into `assets/sprites/characters/held/` (`char_umbrella_front.png`, `char_umbrella_back.png`). Overwrites them. See `Documentation/CharacterArt.md` → "Held umbrella" |
| `build_options.py` | Writes `data/characters/character_options.tres` (parts and palettes) |
| `palettes.py` | The colour palettes, used by the two scripts above and the preview |
| `preview.py` | Bakes sample looks into `previews/` (sheets + an idle/walk/run GIF with shadow and dust) to check the art |
| `build_tiles.py` | Draws the world art: ground, water and swaying grass tiles and their TileSet (`assets/sprites/tiles/tile_ground.png`, `tile_water.png`, `tile_grass_sway.png`, `ground_tileset.tres`), `tile_stairs.png`, `tile_cliff.png`, and the trees, houses and fences (`assets/sprites/world/`). Overwrites them. See `Documentation/WorldArt.md` |
| `build_tree_rustle.py` | Makes `assets/sprites/world/prop_trees_rustle.png` (the trees with their leaf-rustle frames) from `prop_trees.png`. Rerun after `build_tiles.py`. See `Documentation/WorldArt.md` → "Trees" |
| `build_gear.py` | Draws equipment on the character into `assets/sprites/characters/gear/`: a part-sheet-sized sheet per wearable item and a 3-column draw sheet per weapon and shield. Uses `build_parts.py`'s pieces. Overwrites them. See `Documentation/CharacterArt.md` → "Equipment on the character" |
| `build_training_dummy.py` | Draws `assets/sprites/world/prop_training_dummy.png`. Overwrites it. See `Documentation/WorldArt.md` → "Training dummy" |
| `build_item_icons.py` | Draws the placeholder 16×16 item icons into `assets/sprites/items/` (outline and shading added automatically). Overwrites them. See `Documentation/Items.md` |
| `build_skill_icons.py` | Draws the placeholder 16×16 skill icons into `assets/sprites/skills/` (`skill_<id>.png`), with the item icons' outline and shading. Overwrites them. See `Documentation/Skills.md` |

Run from the project folder:

```
python tools/sprite_gen/build_parts.py
python tools/sprite_gen/build_effects.py
python tools/sprite_gen/build_umbrella.py
python tools/sprite_gen/build_gear.py
python tools/sprite_gen/build_training_dummy.py
python tools/sprite_gen/build_tiles.py
python tools/sprite_gen/build_tree_rustle.py
python tools/sprite_gen/preview.py
```

`tools/` has a `.gdignore`, so Godot does not import anything in here.

## Hand-made art is never overwritten

Every generator saves through `art_lock.py`. Any file listed in `hand_made.txt` (one project-relative path per line, such as `assets/sprites/tiles/tile_cliff.png`) is skipped, with a note in the output. When an artist's sheet replaces a generated one, add its path there. Naming and layouts of every art file: `Documentation/ArtAssets.md`.
