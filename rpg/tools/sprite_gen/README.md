# Sprite generator

Python scripts that build the player customization parts. Full guide: `Documentation/CharacterArt.md`.

**Needs:** Python 3.10+ and Pillow (`pip install pillow`).

| Script | What it does |
|---|---|
| `build_parts.py` | Draws every part as an 11×5 animation sheet into `assets/sprites/characters/parts/`. Overwrites them. |
| `build_options.py` | Writes `data/characters/character_options.tres` (parts and palettes) |
| `palettes.py` | The colour palettes, used by the two scripts above and the preview |
| `preview.py` | Bakes sample looks into `previews/` (sheets + a walk/run GIF) to check the art |
| `build_item_icons.py` | Draws the placeholder 16×16 item icons into `assets/sprites/items/` (outline and shading added automatically). Overwrites them. See `Documentation/Items.md` |

Run from the project folder:

```
python tools/sprite_gen/build_parts.py
python tools/sprite_gen/preview.py
```

`tools/` has a `.gdignore`, so Godot does not import anything in here.
