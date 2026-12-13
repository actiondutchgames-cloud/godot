"""Bakes preview images of the part sheets, the same way CharacterSpriteBaker does in Godot.

Run:  python tools/sprite_gen/preview.py
Writes into tools/sprite_gen/previews/ (ignored by Godot):
  sheet_<n>.png       full 8-direction sheet per sample look, scaled up
  walk_run.gif        every sample look idling, walking and running in 8 directions,
                      with the ground shadow and run dust from build_effects.py
Edit LOOKS below to preview other combinations.
"""
from pathlib import Path
import sys
from PIL import Image
import art_lock
sys.path.insert(0, str(Path(__file__).resolve().parent))
from palettes import HAIR, SKIN, CLOTH, LEATHER
from build_parts import ANIMS, W, part_file

HERE = Path(__file__).resolve().parent
PARTS = HERE.parents[1] / "assets" / "sprites" / "characters" / "parts"
EFFECTS = HERE.parents[1] / "assets" / "sprites" / "effects"
# Must match CharacterSheet.ANIMATIONS (fps) and STEP_FRAMES in Godot.
FPS = {"idle": 4, "walk": 16, "run": 24, "jump": 12, "hit": 10, "crouch": 12, "climb": 6, "die": 8, "roll": 20}
STEP_FRAMES = [0, 4]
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
    dict(hair="classic", hc="brown", eyes="glint", top="dress_shirt", tc="blue", bottom="trousers", bc="brown", foot="boots", skin="tan"),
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
        im = Image.open(PARTS / part_file(path)).convert("RGBA")
        if p: im = recolor(im, p)
        out = out or Image.new("RGBA", im.size, (0, 0, 0, 0))
        out.alpha_composite(im)
    return out


def full8(sheet):
    """5 drawn rows -> 8 rows (s, se, e, ne, n, nw, w, sw), mirroring like the Godot baker."""
    out = Image.new("RGBA", (sheet.width, W * 8), (0, 0, 0, 0))
    out.paste(sheet, (0, 0))
    for r, src in ((5, 3), (6, 2), (7, 1)):
        for c in range(sheet.width // 32):
            fr = sheet.crop((c * 32, src * 32, c * 32 + 32, src * 32 + 32)).transpose(Image.FLIP_LEFT_RIGHT)
            out.paste(fr, (c * 32, r * 32))
    return out


def animate(sheets, bg, scale=3, tick_ms=20, length_ms=1000):
    """GIF frames: one row per look; idle, walk and run blocks of 8 directions each.
    Draws the ground shadow under every frame and a dust puff where a run step lands."""
    shadow = Image.open(EFFECTS / "fx_ground_shadow.png").convert("RGBA")
    dust = Image.open(EFFECTS / "fx_dust_puff.png").convert("RGBA")
    dust_n = dust.width // dust.height
    run_start, run_n = next((s, n) for a, s, n in ANIMS if a == "run")
    block = W * 8 + 8
    out = []
    for t in range(0, length_ms, tick_ms):
        im = Image.new("RGBA", (block * len(ANIMS), W * len(sheets)), bg)
        for li, sh in enumerate(sheets):
            for k, (anim, start, n) in enumerate(ANIMS):
                frame_ms = 1000 / FPS[anim]
                c = start + int(t // frame_ms) % n
                for r in range(8):
                    x, y = k * block + r * W, li * W
                    im.alpha_composite(shadow, (x + 16 - shadow.width // 2, y + 30 - shadow.height // 2))
                    im.alpha_composite(sh.crop((c * W, r * W, c * W + W, r * W + W)), (x, y))
                    if anim == "run":   # puff from the last landing, if it is still playing
                        since = (t / frame_ms) % run_n
                        last = max(f for f in STEP_FRAMES if f <= since)
                        age = int((since - last) * frame_ms // 70)
                        if age < dust_n:
                            fr = dust.crop((age * dust.height, 0, (age + 1) * dust.height, dust.height))
                            im.alpha_composite(fr, (x + 4 + (8 if last else 0) - age, y + 31 - dust.height - age // 2))
        out.append(im.resize((im.width * scale, im.height * scale), Image.NEAREST).convert("P", palette=Image.ADAPTIVE))
    return out


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    bg = (222, 226, 214, 255)
    sheets = [full8(bake(**l)) for l in LOOKS]
    for i, sh in enumerate(sheets):
        im = Image.new("RGBA", sh.size, bg); im.alpha_composite(sh)
        im.resize((sh.width * 4, sh.height * 4), Image.NEAREST).save(OUT / f"sheet_{i}.png")
    frames = animate(sheets, bg)
    frames[0].save(OUT / "walk_run.gif", save_all=True, append_images=frames[1:], duration=20, loop=0)
    print(f"Previews written to {OUT}")
