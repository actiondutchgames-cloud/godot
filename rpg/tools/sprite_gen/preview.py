"""Bakes preview images of the part sheets, the same way CharacterSpriteBaker does in Godot.

Run:  python tools/sprite_gen/preview.py
Writes into tools/sprite_gen/previews/ (ignored by Godot):
  sheet_<n>.png       full 8-direction sheet per sample look, scaled up
  walk_run.gif        every sample look walking (left) and running (right) in 8 directions
Edit LOOKS below to preview other combinations.
"""
from pathlib import Path
import sys
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parent))
from palettes import HAIR, SKIN, CLOTH, LEATHER

HERE = Path(__file__).resolve().parent
PARTS = HERE.parents[1] / "assets" / "sprites" / "characters" / "parts"
OUT = HERE / "previews"
DRAW_ORDER = {"body": 0, "trousers": 10, "none": 10, "skirt": 25, "footwear": 20, "tops": 30, "eyes": 40, "hair": 50}
LOOKS = [
    dict(),
    dict(hair="long", hc="blonde", eyes="lashes", top="dress_shirt", tc="purple", bottom="skirt", bc="pink", foot="slippers", fc="tan", skin="tan"),
    dict(hair="spiky", hc="red", eyes="angry", top="tank_top", tc="grey", bottom="trousers", bc="brown", foot="tall_boots", fc="black", skin="deep"),
    dict(hair="short", hc="silver", eyes="glint", top="no_shirt", tc="pink", bottom="none", foot="boots", skin="brown"),
    dict(hair="long", hc="black", eyes="closed", top="tee", tc="red", bottom="trousers", bc="grey", foot="boots", skin="light"),
    dict(hair="spiky", hc="blonde", top="tunic", tc="blue", bottom="skirt", bc="green", foot="tall_boots", skin="tan"),
    dict(hair="short", hc="black", eyes="lashes", top="tee", tc="pink", bottom="trousers", bc="purple", foot="slippers", fc="black", skin="deep"),
]


def h2c(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
def pal(lst, pid): return next(p for p in lst if p[0] == pid)


def recolor(img, p):
    img = img.copy(); px = img.load(); slots = {240: p[4], 200: p[2], 120: p[3], 60: p[5]}
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a and r == g == b and r in slots: px[x, y] = h2c(slots[r])
    return img


def bake(hair="short", hc="brown", eyes="plain", skin="light", top="tunic", tc="green",
         bottom="trousers", bc="blue", foot="boots", fc="brown"):
    layers = [(0, "body/body", pal(SKIN, skin)), (DRAW_ORDER[bottom], f"bottoms/{bottom}", pal(CLOTH, bc)),
              (20, f"footwear/{foot}", pal(LEATHER, fc)), (30, f"tops/{top}", pal(CLOTH, tc)),
              (40, f"eyes/{eyes}", None), (50, f"hair/{hair}", pal(HAIR, hc))]
    out = None
    for _, path, p in sorted(layers, key=lambda l: l[0]):
        if path.endswith("/none"): continue
        im = Image.open(PARTS / f"{path}.png").convert("RGBA")
        if p: im = recolor(im, p)
        out = out or Image.new("RGBA", im.size, (0, 0, 0, 0))
        out.alpha_composite(im)
    return out


def full8(sheet):
    """5 drawn rows -> 8 rows (s, se, e, ne, n, nw, w, sw), mirroring like the Godot baker."""
    out = Image.new("RGBA", (sheet.width, 32 * 8), (0, 0, 0, 0))
    out.paste(sheet, (0, 0))
    for r, src in ((5, 3), (6, 2), (7, 1)):
        for c in range(sheet.width // 32):
            fr = sheet.crop((c * 32, src * 32, c * 32 + 32, src * 32 + 32)).transpose(Image.FLIP_LEFT_RIGHT)
            out.paste(fr, (c * 32, r * 32))
    return out


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    bg = (222, 226, 214, 255)
    sheets = [full8(bake(**l)) for l in LOOKS]
    for i, sh in enumerate(sheets):
        im = Image.new("RGBA", sh.size, bg); im.alpha_composite(sh)
        im.resize((sh.width * 4, sh.height * 4), Image.NEAREST).save(OUT / f"sheet_{i}.png")
    frames = []
    for t in range(12):   # 50 ms ticks: walk changes every 3 ticks (4 frames), run every 2 (6 frames)
        im = Image.new("RGBA", (32 * 16 + 8, 32 * len(sheets)), bg)
        for li, sh in enumerate(sheets):
            for k, (start, n, div) in enumerate(((1, 4, 3), (5, 6, 2))):
                c = start + (t // div) % n
                for r in range(8):
                    im.alpha_composite(sh.crop((c * 32, r * 32, c * 32 + 32, r * 32 + 32)), (k * (32 * 8 + 8) + r * 32, li * 32))
        frames.append(im.resize((im.width * 3, im.height * 3), Image.NEAREST).convert("P", palette=Image.ADAPTIVE))
    frames[0].save(OUT / "walk_run.gif", save_all=True, append_images=frames[1:], duration=50, loop=0)
    print(f"Previews written to {OUT}")
