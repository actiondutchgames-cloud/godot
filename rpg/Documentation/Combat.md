# Combat

Combat so far: **engaging** and **auto attacks**. The player walks up to a target and engages it; their weapon and shield come out. They back away and disengage; the weapons are put away. Right-clicking a target locks onto it and starts auto attacking it with the main-hand weapon, World of Warcraft style; right-clicking off it stops. The training dummy has health and reacts to hits. Enemies, the player's own health and death aren't designed yet.

Anything marked **TBD** is open; ask the owner before deciding it. Choices marked *working choice* are Claude's; change them if wanted.

## Rules (owner, 2026-12-12)

- **Engage by walking up to a target, disengage by backing away.** No key press.
- **Auto attacks (owner, 2026-12-13, "based off of World of Warcraft"):** right-click an enemy to lock onto it and start auto attacking it with your weapon. Every weapon has an **attack range**, so you can move while attacking. While locked, moving around the target turns the character to keep facing it. Right-clicking off the target unlocks it and stops the attacks. Attacks come on a timer, the weapon's **attack speed**, and **Dexterity** makes it faster.
- **Weapons and shields don't show outside combat.** When the player engages, the main hand and off hand appear on the character with an animation of them being taken out; when they disengage they're put away. Everything else the player wears always shows (unless hidden with the eye toggles). Art rules: CharacterArt.md → "Equipment on the character".

## How it works

- **`CombatComponent`** (`scripts/components/combat/combat_component.gd`), a `CharacterComponent` on the player as `Combat`. The level gives it targets (`add_target()`; a target leaving the tree is removed by itself). While it has targets it checks, every frame, the distance from the character to the nearest one:
  - within `engage_distance` (48 px, a cell and a half) it engages;
  - once every target is beyond `disengage_distance` (80 px, two and a half cells) it disengages.

  The gap between the two keeps it from flickering at the edge (*working choice*: the distances; placeholders to tune). Distances are between positions, which for characters and props is a fixed height above where they stand, so it's the distance on the ground. Signal `engaged_changed(is_engaged)`; `is_engaged()`.
- **`EquipmentLook`** (CharacterArt.md → "Equipment on the character") listens to it: on engaging it plays each weapon's taking-out animation (0.3 s) and then shows the weapons in hand, with the character standing in the **combat-ready stance** (a half crouch, `CharacterSheet.READY`, instead of idle; owner, 2026-12-14), and the weapon stays in the right hand whichever way the character faces (CharacterArt.md → "Directions"). following every frame (a two-handed weapon in both hands); on disengaging it plays it backwards. With nothing in the main or off hand, engaging changes nothing on screen.
- **`AutoAttackComponent`** (`scripts/components/combat/auto_attack_component.gd`), a `CharacterComponent` on the player as `AutoAttack` (and on other players' characters): the target lock and the attacks.
  - `request_target(target)` locks onto a `TargetableComponent` (or unlocks with null) if `can_target()`: it can be targeted, isn't the character itself, and is within `lock_distance` (320 px). Signal `target_changed(target)`; `get_target()`.
  - While locked, `GridCharacter.facing_target` is the target's body, so `GridCharacter.step()` faces it whichever way the character moves (the nearest of the 8 directions, like all facing), and the level holds the character engaged (`CombatComponent.hold()`), so the weapons stay out.
  - Every frame while locked: the swing timer counts down; when it's ready, the target is within range and the character isn't rolling, an attack lands: the target takes the weapon's `damage` (`TargetableComponent.take_hit()`), the attack is shown (`attack_shown`, below), the timer restarts and `attacked(target, damage)` is emitted. Out of range the timer waits full, so the next attack lands the moment the target is back in range. The first attack on a fresh lock lands at once.
  - Changing or dropping the target doesn't reset the timer (it keeps counting down), so switching targets can't attack faster.
  - The lock drops by itself when the target leaves, runs out of health or gets beyond `lock_distance`.
  - **Range** is measured from the character's feet to the target's edge (its ground point minus its `radius`).
- **`AttackView`** (`scripts/components/combat/attack_view.gd`), a `CharacterComponent` next to `AutoAttack` (the player's and other players' characters): shows each attack from `AutoAttackComponent.attack_shown(target, hand)`. Owner, 2026-12-13: "Add some animations and a quick slash or stab effect depending on the weapon"; 2026-12-14: "a swiping crescent visual effect when the swing happens for weapons that swing, a stabbing one for weapons that stab, and an arrow that flies out for arrows. actual projectiles and vfx".
  - The character plays the **attack swing** (the off hand's: `CharacterSheet.ATTACK_OFF` when dual wielding) (`CharacterSheet.ATTACK`, 0.25 s; CharacterArt.md → "Actions") as a *gesture* (`GridCharacter.play_gesture()`): it doesn't stop movement, so the character can swing while walking round the target, and it turns with the facing mid-swing. Skipped during a dodge roll or an action.
  - The weapon's `swing_sound` plays at the character.
  - A melee weapon: a **slash or stab** in front of the character, 14 px toward the target, where the weapon sweeps (`ItemData.attack_effect`; CharacterArt.md → "Attack effects"), pointed the way the character faces it on the ground (the nearest of 8 directions), for 0.25 s.
  - A weapon that shoots or throws (`ItemData.projectile`): the **arrow, dagger or bolt flies** from the character to the target's middle, following it if it moves, and leaves a small stab where it lands. Its flight takes `AutoAttackComponent.get_travel_time()` (distance ÷ `projectile_speed`), and the **hit lands when it arrives**, if the target is still there (a target out of reach by then still takes it). The bow is drawn in the ready stance and loosed on each attack (CharacterArt.md → "Actions").
  - Effects and projectiles are drawn in the world from a small pool (6 per character), over characters.
  - Unarmed: a punch (the same swing, the stab effect, `AttackView.UNARMED_*`, *working choice*).
- **`AttackHud`** (`scripts/components/combat/attack_hud.gd`), a `Node2D` under the local player (owner, 2026-12-14: "create a circle around the target for my attack range, and have a bar under the player for when their next attack is going to hit"). Shown only while locked:
  - A **swing timer**: a small bar under the feet that empties at each attack and fills until the next can land (that hand's interval), then stays full (bright) while waiting, for example out of range.
  - The **attack range circle** around the target: the player's reach from the target's edge (reach + `TargetableComponent.radius`, `TargetableComponent.show_range()` → `TargetMarker.set_range()`), faint white out of range, green within it.
  - Local only, like the selection ring. *Working choice:* placeholder look (colours, 16×2 bar).
- **`CombatVignette`** (`scripts/ui/combat_vignette.gd`, owner, 2026-12-14: "add a small red vignette to the screen when in the combat state, and remove it when combat ends"): a red edge on the screen, strongest in the corners and clear in the middle, that fades in over 0.4 s when the player's `CombatComponent` engages and out when it disengages. It's the first child of the Gym's `UI` layer, under the HUD text, and isn't graded by day and night. Local only. *Working choice:* placeholder strength and colour (`combat_vignette.gdshader`: up to 35 % opacity from 60 % of the way to a corner).
- **Dual wielding** (owner, 2026-12-14: "duel wielding should attack with each weapon one after the other in faster intervals"): with a weapon that attacks in each hand (an off-hand weapon with an `attack_speed`: the off-hand dagger and wand), attacks alternate main, off, main… Each waits its own weapon's time × `AutoAttackComponent.DUAL_WIELD_SPEED` (0.5, TODO), so the two together attack about twice as often. Reach is the shorter weapon's, so both always land. The off hand's swing is `attack_off` (CharacterArt.md). *Working choices:* the 0.5, and that each hand does its own weapon's damage.
- **Weapon numbers** are on each item (`ItemData`, Items.md): `attack_range` (pixels), `attack_speed` (seconds between attacks), `damage`, `swing_sound`, `attack_effect`, `projectile`, `projectile_speed`. Lighter weapons (daggers, the shortsword, throwing daggers, wands) are faster (owner, 2026-12-14: "Smaller lighter weapons, dex weapons, should attack faster in general"). Without a weapon that attacks (`ItemData.can_attack()`: main or off hand, attack speed above 0), the character fights **unarmed**: 36 px, 2 s, 1 damage (`AutoAttackComponent.UNARMED_*`). *Working choice:* unarmed attacks exist at all; say if attacking should need a weapon.
- **Dexterity:** seconds between attacks = the weapon's `attack_speed` ÷ `Stats.get_attack_speed_multiplier(dexterity)`, which is 1 + 1 % per point of Dexterity, worn bonuses included (Stats.md). With the iron sword (+1 Dexterity) a new character has 2 Dexterity: 1.8 s becomes 1.76 s.
- **`TargetableComponent`** (`scripts/components/combat/targetable_component.gd`): makes its entity targetable: `body`, `health` (a `HealthComponent`), `marker`, `ground_offset` (from the body's position to where it stands), `radius`, `click_area` (rectangle relative to the body). Joins the `targetables` group; `TargetableComponent.pick_at(tree, point)` finds the one under a click (the one in front if several). Only used on clicks, never every frame.
- **`HealthComponent`** (`scripts/components/combat/health_component.gd`): `max_health`, `health`, `take_damage()` (the deciding game), `show_hit()` (the others, from the host's numbers), `refill()`; signals `changed`, `damaged(amount)`, `depleted`. What happens at 0 is the entity's choice.
- **`TargetMarker`** (`scripts/components/combat/target_marker.gd`): a yellow ring on the ground around the player's target, the attack range circle (`set_range()`) and a red health bar over it. The bar also shows for 2.5 s after any hit. Local only: it's this player's selection. *Working choice:* placeholder look.
- **Right-click input** lives in the level (the Gym's `Combat` mechanic): a right-click picks the target under the mouse and calls `request_target()`; nothing under the mouse unlocks. Right-clicks on the inventory and other screens never reach it (they pause the game and handle their own clicks).
- **Placeholder numbers (TODO, owner to tune):**

  | Weapon | Range (px) | Seconds between attacks | Damage |
  |---|---|---|---|
  | Dagger / Rusty dagger | 42 | 1.0 / 1.1 | 3 |
  | Off-hand dagger | 42 | 1.0 | as its item |
  | Shortsword | 48 | 1.5 | 4 |
  | Iron sword | 48 | 1.8 | 4 |
  | Longsword | 48 | 2.2 | 6 |
  | Club / Mace | 45 | 2.0 / 2.2 | 3 / 5 |
  | Spear | 66 | 2.4 | 5 |
  | Greatsword | 60 | 3.0 | 9 |
  | Greatclub / Greatmace | 54 | 3.0 / 3.2 | 7 / 9 |
  | Greatspear, Polearm | 78 | 3.2 | 8 |
  | Staff (melee) | 60 | 2.8 | 4 |
  | Bow | 288 | 2.4 | 6 |
  | Throwing daggers | 192 | 1.2 | 3 |
  | Wand / Off-hand wand | 240 | 1.4 | 2 / as its item |
  | Unarmed | 36 | 2.0 | 1 |

  Every range was raised 1.5× on 2026-12-14 (owner: "increase the base range for all weapons by 1.5x").

  Light weapons were sped up on 2026-12-14 (dagger 1.4 → 1.0, rusty dagger 1.4 → 1.1, shortsword 1.8 → 1.5, throwing daggers 1.6 → 1.2, wand 1.8 → 1.4).

  A tile is 32 px. Projectile speeds (px/s, TODO): arrow 320, thrown dagger 260, wand bolt 220.

### Over the network (owner's rules, Netcode.md)

The host decides everything: targets, range, timing, damage. `CombatReplicator` (`Network/Combat`, Multiplayer.md) carries it:

1. A client right-clicks: its `AutoAttackComponent` is remote (`is_remote`), so it only emits `target_requested`; the replicator sends the target's path to the host.
2. The host runs the same `request_target()` on that player's character there (its checks use where the host has them), and if it locks, tells everyone (`peer id, target path`). Every game sets the lock on that character, so it faces its target the same way everywhere; the player's own game shows the ring.
3. The host runs every player's attacks (the host's own and its copy of each client's character). Each attack goes to everyone as two reliable events (since 2026-12-14, protocol 5): the **attack** (attacker, target, hand), and each game plays the swing, sound and slash, stab or projectile (`play_attack()` → `AttackView`); then the **hit** (target, damage, health after it), at once for melee or when the projectile lands, and each game shows it (`show_hit()`: health bar, flash, rock, thump). Every game works out the flight time the same way, so the projectile it shows arrives with the hit. No sound or effect is ever sent; the events are enough.
4. The host times a client's attacks with the client's weapon (from the look `PlayerReplicator` already sends) and Dexterity, which the client sends when it changes (trusted for now, capped at 2000; TODO: stats on the host).
5. A player who joins gets every lock and every target's health.

Nothing is predicted yet: a client's lock and attacks start once the host answers (a round trip). On a LAN that's unnoticeable. *Working choice:* predicting the swing on the client (the sound at once, the hit when the host confirms, Netcode.md → "Melee") is still open (the swing now waits for the host's word too).

### Tested (2026-12-13)

Godot 4.7 headless, offline: lock, range, first attack at once, the timer and Dexterity, facing while moving round the target, no attacks out of range and an attack the moment it's back, the dummy refilling, unlock, the lock dropping beyond 320 px, unarmed. Networked, a host and a client on one machine: the client walked to the dummy and right-clicked it; the host locked it, both games showed the same two hits (50 → 42 health), the host's copy faced the dummy and used the client's sword and Dexterity; unlocking stopped the attacks in both.

Attack animations and effects (2026-12-13): offline, the first attack plays `attack_w` facing the dummy, a slash on the dummy pointing west, the character keeps walking mid-swing, and both end after 0.25 s; the orientation of all 8 directions; each weapon's effect. Networked: the client's own character and the host's copy of it both played `attack_n` for each of the two hits.

Dual wielding, projectiles, the swing timer and range circle (2026-12-14): offline, the slash shows 14 px in front of the player; the bar empties at an attack and fills by the next; the circle is 53 px round the dummy (48 + its 5 px radius), green in range, faint out of it, and both hide on unlock; with a shortsword and off-hand dagger the hands go main, off, main at 0.74 s and 0.49 s (42 px reach); with the bow the arrow flies, the dummy's health holds until it lands 0.5 s later, then drops, and the character stands in the drawn `ready` pose. Networked: both games showed every swing and the same hits.

- **Height** doesn't count yet: a target on a ledge above is engaged like one beside you (TBD, CLAUDE.md → "Known open questions").
- **Performance:** the check loops over the targets every frame; fine for a few, a TODO in the code for many enemies (look only at nearby ones).

## The training dummy

`scenes/world/training_dummy.tscn` (`TrainingDummy`), a straw dummy on a post (art: WorldArt.md → "Training dummy"). It has `Health` (50, placeholder), `Targetable` and a `Marker` (its first child, so the ring is under the sprite). A hit flashes it white, rocks it on its post (the sprite's origin is the post's foot, so it stays planted) and plays `sfx_hit_straw`. It never dies: when its health runs out it's full again. In the Gym one stands in the yard added north of the room, at cell (24, 4) on a dirt patch, with a path leading to it from the west. The Gym snaps it to its cell, makes its foot solid and lets it cast a shadow (`_set_up_props()`); the `Combat` mechanic makes every dummy under the Map one of the player's targets for engaging, and handles right-clicks.

To try it: pick up the sword and shield (the row of items south of the yard), equip them (right-click in the inventory), walk north to the dummy, and back away. Right-click the dummy to lock on and auto attack it; walk around it, step out of range and back; right-click the ground to stop. The second row of items (Gym.md) has more weapons: a greatsword, staff or bow (two-handed: the off hand stays empty), a longsword, spear or mace with the shield, spellbook or off-hand dagger.

## Open questions (TBD)

- Projectiles for the bow, wand and throwing daggers (they show a stab on the target for now), and a bow-drawing pose (the bow stays as held while the body swings).
- The attack swing, effects and their look are working choices: per-weapon swings (an overhead chop for two-handers), and whether the effect should wait for the strike frame.
- Real numbers: each weapon's range, attack speed and damage, Dexterity's rate (1 % per point), the lock distance, the dummy's health.
- Whether attacking needs a weapon, or unarmed attacks stay.
- Health and death for enemies and the player, armor reducing damage, misses and critical hits.
- Enemies: whether they engage you, and whether targeting should need line of sight, or a key to cycle targets (WoW's Tab).
- Whether attacks are predicted on the client (see "Over the network").
- Engage and disengage distances: per weapon, per target, or one each for everything.
- Whether the player can draw or sheathe by hand too, and whether moving is slower while engaged.
- Whether the game pauses in menus during combat (Items.md → "Open questions").
