# Sprite generators

Python scripts that build the player customization parts (guide: `Documentation/CharacterArt.md`), the item icons and the world tiles and trees (guide: `Documentation/WorldArt.md`).

**Needs:** Python 3.10+ and Pillow (`pip install pillow`).

| Script | What it does |
|---|---|
| `build_parts.py` | Draws every part as a 44×5 animation sheet (idle, walk, run, jump, hit, crouch, climb, die) into `assets/sprites/characters/parts/`. Overwrites them. |
| `build_effects.py` | Draws the ground shadow and dust puff into `assets/sprites/effects/`. Overwrites them. |
| `build_options.py` | Writes `data/characters/character_options.tres` (parts and palettes) |
| `palettes.py` | The colour palettes, used by the two scripts above and the preview |
| `preview.py` | Bakes sample looks into `previews/` (sheets + an idle/walk/run GIF with shadow and dust) to check the art |
| `build_tiles.py` | Draws the world art: ground, water and swaying grass tiles and their TileSet (`assets/sprites/tiles/tile_ground.png`, `tile_water.png`, `tile_grass_sway.png`, `ground_tileset.tres`), `tile_stairs.png`, `tile_cliff.png`, and the trees, houses and fences (`assets/sprites/world/`). Overwrites them. See `Documentation/WorldArt.md` |
| `build_item_icons.py` | Draws the placeholder 16×16 item icons into `assets/sprites/items/` (outline and shading added automatically). Overwrites them. See `Documentation/Items.md` |

Run from the project folder:

```
python tools/sprite_gen/build_parts.py
python tools/sprite_gen/build_effects.py
python tools/sprite_gen/build_tiles.py
python tools/sprite_gen/preview.py
```

`tools/` has a `.gdignore`, so Godot does not import anything in here.

## Hand-made art is never overwritten

Every generator saves through `art_lock.py`. Any file listed in `hand_made.txt` (one project-relative path per line, such as `assets/sprites/tiles/tile_cliff.png`) is skipped, with a note in the output. When an artist's sheet replaces a generated one, add its path there. Naming and layouts of every art file: `Documentation/ArtAssets.md`.
