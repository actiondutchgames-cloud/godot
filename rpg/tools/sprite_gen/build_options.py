"""Writes data/characters/character_options.tres from the part list below and palettes.py.

Run:  python tools/sprite_gen/build_options.py
Add a new part or palette here, then run it. See Documentation/CharacterArt.md."""
from pathlib import Path
import os, sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from palettes import *
O = str(Path(__file__).resolve().parents[2])
def col(h):
    r,g,b=(int(h[i:i+2],16)/255 for i in (1,3,5))
    return f"Color({r:.4g}, {g:.4g}, {b:.4g}, 1)"
PART="res://assets/sprites/characters/parts"
SLOT={"BODY":0,"HAIR":1,"EYES":2,"TOP":3,"BOTTOMS":4,"FOOTWEAR":5}
parts={  # list_name: [(id, name, file, slot, order)]
 "body":[("body","Body","body/char_body.png","BODY",0)],
 "hair_styles":[("short","Short","hair/char_hair_short.png","HAIR",50),("classic","Classic","hair/char_hair_classic.png","HAIR",50),("long","Long","hair/char_hair_long.png","HAIR",50),("spiky","Spiky","hair/char_hair_spiky.png","HAIR",50)],
 "eye_styles":[("plain","Plain","eyes/char_eyes_plain.png","EYES",40),("lashes","Lashes","eyes/char_eyes_lashes.png","EYES",40),("glint","Glint","eyes/char_eyes_glint.png","EYES",40),("angry","Angry","eyes/char_eyes_angry.png","EYES",40),("closed","Closed","eyes/char_eyes_closed.png","EYES",40)],
 "tops":[("tunic","Tunic","tops/char_tops_tunic.png","TOP",30),("tee","Tee","tops/char_tops_tee.png","TOP",30),("dress_shirt","Dress shirt","tops/char_tops_dress_shirt.png","TOP",30),("tank_top","Tank top","tops/char_tops_tank_top.png","TOP",30),("no_shirt","No shirt","tops/char_tops_no_shirt.png","TOP",30)],
 "bottoms":[("trousers","Trousers","bottoms/char_bottoms_trousers.png","BOTTOMS",10),("skirt","Skirt","bottoms/char_bottoms_skirt.png","BOTTOMS",25),("none","None",None,"BOTTOMS",10)],
 "footwear":[("boots","Boots","footwear/char_footwear_boots.png","FOOTWEAR",20),("tall_boots","Tall boots","footwear/char_footwear_tall_boots.png","FOOTWEAR",20),("slippers","Slippers","footwear/char_footwear_slippers.png","FOOTWEAR",20)],
}
pals={"hair_colors":("hair",HAIR),"skin_tones":("skin",SKIN),"cloth_colors":("cloth",CLOTH),"leather_colors":("leather",LEATHER)}
L=['[gd_resource type="Resource" script_class="CharacterOptions" format=3]','',
 '[ext_resource type="Script" path="res://scripts/resources/character_options.gd" id="1_options"]',
 '[ext_resource type="Script" path="res://scripts/resources/appearance_part.gd" id="2_part"]',
 '[ext_resource type="Script" path="res://scripts/resources/sprite_palette.gd" id="3_palette"]']
n=4
tex={}
for lst,items in parts.items():
    for pid,name,f,slot,order in items:
        if f is None: continue
        tid=f"{n}_{f.replace('/','_')[:-4]}"; n+=1; tex[(lst,pid)]=tid
        L.append(f'[ext_resource type="Texture2D" path="{PART}/{f}" id="{tid}"]')
L.append('')
for lst,items in parts.items():
    for pid,name,f,slot,order in items:
        L+= [f'[sub_resource type="Resource" id="part_{lst}_{pid}"]','script = ExtResource("2_part")',
             f'id = &"{pid}"',f'display_name = "{name}"',f'slot = {SLOT[slot]}',
             *( [f'texture = ExtResource("{tex[(lst,pid)]}")'] if f else [] ),f'draw_order = {order}',
             *( [] if f else ['uses_palette = false'] ),'']
for lst,(pre,items) in pals.items():
    for pid,name,b,s,a,d in items:
        L+= [f'[sub_resource type="Resource" id="pal_{pre}_{pid}"]','script = ExtResource("3_palette")',
             f'id = &"{pid}"',f'display_name = "{name}"',f'base = {col(b)}',f'shadow = {col(s)}',
             f'accent = {col(a)}',f'detail = {col(d)}','']
L+=['[resource]','script = ExtResource("1_options")','body = SubResource("part_body_body")']
for lst,items in parts.items():
    if lst=="body": continue
    refs=", ".join(f'SubResource("part_{lst}_{i[0]}")' for i in items)
    L.append(f'{lst} = Array[ExtResource("2_part")]([{refs}])')
for lst,(pre,items) in pals.items():
    refs=", ".join(f'SubResource("pal_{pre}_{i[0]}")' for i in items)
    L.append(f'{lst} = Array[ExtResource("3_palette")]([{refs}])')
os.makedirs(f"{O}/data/characters",exist_ok=True)
open(f"{O}/data/characters/character_options.tres","w").write("\n".join(L)+"\n")

print("Wrote data/characters/character_options.tres")
