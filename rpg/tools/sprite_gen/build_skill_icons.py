"""Builds the placeholder skill icons in assets/sprites/skills/.

Drawn like the item icons (build_item_icons.py, which does the drawing): a
16x16 pixel map written as text, one letter per pixel, '.' is empty. Shading
on the right of each colour area and the 1 px navy outline are added
automatically (Documentation/ArtStyle.md). The letters are build_item_icons'
MATERIALS, plus the ones below.

TODO: placeholder art. Skill and UI icon style is still TBD (ArtStyle.md).

Run from the project root:  python tools/sprite_gen/build_skill_icons.py
Needs Pillow.
"""

from pathlib import Path

from build_item_icons import build

OUT_DIR = Path("assets/sprites/skills")

# Extra letters: the impact burst of a strike.
IMPACT = {
    "Y": ("#f6e27a", None),  # burst
    "O": ("#e8963c", None),  # burst edge
}

ICONS = {
    # A boot kicking forward into a burst, with motion lines behind it.
    "kick": (IMPACT, """
................
................
................
...TTTT.........
...LLLL.........
H..LLLL.........
...LLLL......Y..
H..LLLL....Y.YO.
...LLLLL....OYYY
...LLLLLLLL.YYYO
H..LLLLLLLLLOYY.
...LLLLLLLLLL.Y.
...DDDDDDDDDD...
................
................
................
"""),
}


def main():
    for name, (overrides, text) in ICONS.items():
        build(name, overrides, text, OUT_DIR, "skill_")
    print(f"Wrote {len(ICONS)} icons to {OUT_DIR}")


if __name__ == "__main__":
    main()
