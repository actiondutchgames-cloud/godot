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
| `build_tiles.py` | Draws the world art: ground, water and swaying grass tiles and their TileSet (`assets/sprites/tiles/ground.png`, `water.png`, `grass_sway.png`, `ground_tileset.tres`), `stairs.png`, `cliff.png`, and the trees, houses and fences (`assets/sprites/world/`). Overwrites them. See `Documentation/WorldArt.md` |
| `build_item_icons.py` | Draws the placeholder 16×16 item icons into `assets/sprites/items/` (outline and shading added automatically). Overwrites them. See `Documentation/Items.md` |

Run from the project folder:

```
python tools/sprite_gen/build_parts.py
python tools/sprite_gen/build_effects.py
python tools/sprite_gen/build_tiles.py
python tools/sprite_gen/preview.py
```

`tools/` has a `.gdignore`, so Godot does not import anything in here.
