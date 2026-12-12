# Combat

Combat so far is only its first step: **engaging**. The player walks up to a target and engages it; their weapon and shield come out. They back away and disengage; the weapons are put away. Attacks, damage and health aren't designed yet.

Anything marked **TBD** is open; ask the owner before deciding it. Choices marked *working choice* are Claude's; change them if wanted.

## Rules (owner, 2026-12-12)

- **Engage by walking up to a target, disengage by backing away.** No key press.
- **Weapons and shields don't show outside combat.** When the player engages, the main hand and off hand appear on the character with an animation of them being taken out; when they disengage they're put away. Everything else the player wears always shows (unless hidden with the eye toggles). Art rules: CharacterArt.md → "Equipment on the character".

## How it works

- **`CombatComponent`** (`scripts/components/combat/combat_component.gd`), a `CharacterComponent` on the player as `Combat`. The level gives it targets (`add_target()`; a target leaving the tree is removed by itself). While it has targets it checks, every frame, the distance from the character to the nearest one:
  - within `engage_distance` (48 px, a cell and a half) it engages;
  - once every target is beyond `disengage_distance` (80 px, two and a half cells) it disengages.

  The gap between the two keeps it from flickering at the edge (*working choice*: the distances; placeholders to tune). Distances are between positions, which for characters and props is a fixed height above where they stand, so it's the distance on the ground. Signal `engaged_changed(is_engaged)`; `is_engaged()`.
- **`EquipmentLook`** (CharacterArt.md → "Equipment on the character") listens to it: on engaging it plays each weapon's taking-out animation (0.3 s) and then shows the weapons in hand, following every frame (a two-handed weapon in both hands); on disengaging it plays it backwards. With nothing in the main or off hand, engaging changes nothing on screen.
- **Height** doesn't count yet: a target on a ledge above is engaged like one beside you (TBD, CLAUDE.md → "Known open questions").
- **Performance:** the check loops over the targets every frame; fine for a few, a TODO in the code for many enemies (look only at nearby ones).

## The training dummy

`scenes/world/training_dummy.tscn` (`TrainingDummy`), a straw dummy on a post (art: WorldArt.md → "Training dummy"). In the Gym one stands in the yard added north of the room, at cell (24, 4) on a dirt patch, with a path leading to it from the west. The Gym snaps it to its cell, makes its foot solid and lets it cast a shadow (`_set_up_props()`); the `Combat` mechanic makes every dummy under the Map one of the player's targets. It doesn't react to anything yet.

To try it: pick up the sword and shield (the row of items south of the yard), equip them (right-click in the inventory), walk north to the dummy, and back away. The second row of items (Gym.md) has more weapons: a greatsword, staff or bow (two-handed: the off hand stays empty), a longsword, spear or mace with the shield, spellbook or off-hand dagger.

## Open questions (TBD)

- Attacks: keys or buttons, an attack animation, how weapons swing, hit detection.
- Damage, health and death for targets and the player (`ItemData.damage` and `armor` are already on items).
- Enemies: what makes something a target (any hostile within range, or only one you've attacked?), and whether enemies engage you.
- Engage and disengage distances: per weapon, per target, or one each for everything.
- Whether the player can draw or sheathe by hand too, and whether moving is slower while engaged.
- Whether the game pauses in menus during combat (Items.md → "Open questions").
