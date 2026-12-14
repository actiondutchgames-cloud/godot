# Built components

Every component that exists today and what it does, moved out of Architecture.md (2026-12-14). The rules for components stay in Architecture.md → "Components". Add a row here when you build a new one.

| Component | Script | What it does |
|---|---|---|
| `CharacterComponent` | `scripts/components/character_component.gd` | Base class, not used on its own: a component that acts on a `GridCharacter` (`character` export). Warns and stops processing when no character is set. `ElevationView` and `InteractorComponent` extend it; movement and AI components should too |
| `ElevationView` | `scripts/characters/elevation_view.gd` | Draws a `GridCharacter` at its height (raise, size, hop); signal `landed` when a hop touches down |
| `GroundShadow` | `scripts/characters/ground_shadow.gd` | A soft shadow under a character's feet, on the ground it's drawn on. Optional `elevation_view` export (Inspector-set, like `character`) |
| `HeldUmbrella` | `scripts/characters/held_umbrella.gd` | An umbrella the character pulls out when the `weather` (a `WeatherCycle`) turns rainy, holds, and puts away when it clears, each after a random delay. Two sprites added to the character's sprite (behind and over it); canopy recoloured with `palette`. On NPCs; the level hands it the weather (`Npc.set_weather()`). See CharacterArt.md → "Held umbrella" |
| `MovementSounds` | `scripts/characters/movement_sounds.gd` | Footsteps on the ground under the feet (grass, dirt, stone, wood; the level sets `surface_at`), the dodge roll's whoosh, jumping off a ledge and landing. Shares `FootfallTracker` with `DustPuffs`. Audio.md |
| `QuestSoundsComponent` | `scripts/components/quests/quest_sounds_component.gd` | On the player: a phrase when a quest is taken, a jingle when one is handed in (its `quest_log`'s signals). Audio.md |
| `DustPuffs` | `scripts/characters/dust_puffs.gd` | Dust kicked up where a running foot lands and when landing a hop; a pool of sprites next to the character. Optional `elevation_view` export |
| `InteractableComponent` | `scripts/components/interaction/interactable_component.gd` | Makes its entity usable: has a `prompt` (lifted by `prompt_lift` for tall things like NPCs), a ground `area`, a `level`, `is_enabled`, and emits `interacted(actor)`. Joins the `interactables` group. Doesn't know what using it does |
| `InteractorComponent` | `scripts/components/interaction/interactor_component.gd` | On a character: each frame picks the closest enabled interactable within `reach` (20 px) of its feet, on the same level, as `focus` (`focus_changed`). `interact()` uses it. Input stays outside: the Gym's F key calls it |
| `OpenableComponent` | `scripts/components/interaction/openable_component.gd` | Open/closed state; animates `open_amount` 0→1 over `open_duration`. Signals: `opening_started`, `opened`, `closing_started`, `closed`, `open_amount_changed`. Draws and blocks nothing itself. Base for later variants (slide, fade, scene change) |
| `InventoryComponent` | `scripts/components/inventory/inventory_component.gd` | On a character: a bag of `base_slot_count` (20) slots plus the slots of the container in its container slot (`CONTAINER_SLOT_COUNT`, 1), each one `ItemData` or empty. `add`, `remove`, `swap`, `find(item)` (by id), `get_item`/`set_item`, `get_slot_count`, container methods (Items.md → "Containers"); signals `changed(index)`, `layout_changed`, `currency_changed`. No stacking yet |
| `EquipmentComponent` | `scripts/components/inventory/equipment_component.gd` | On a character: what's worn, one item per `Slot` (main hand, off hand, head, chest, legs, feet, hands, 2 accessories). `equip` checks the item's `equip_type`; signal `changed(slot)`. `get_replaced_by(item)` (what equipping would swap out) and `get_bonus(stat)` (worn items' total) are shared by the stats, the tooltips and the inventory screen. Doesn't change the sprite yet |
| `StatsComponent` | `scripts/components/stats/stats_component.gd` | On a character: `base` substats plus the bonuses of what its `equipment` wears (`get_total(stat)`, `get_total_substat(substat)`), and which attributes' substats are unlocked (`is_unlocked(stat)`, at 100 base); signals `changed`, `unlocked(stat)`. Stat lists: `Stats.Stat`, `Stats.Substat` (`scripts/characters/stats.gd`). See Stats.md |
| `CollectibleComponent` | `scripts/components/inventory/collectible_component.gd` | On an item pickup: `collect(actor)` puts its `item` in the actor's `InventoryComponent`; signals `collected` / `collect_failed` (bag full) |
| `DialogueComponent` | `scripts/components/dialogue/dialogue_component.gd` | Steps through a conversation page by page: `start(lines, choices = [])`, `advance()`, `stop()`, `choose(index)`. Signals `started`, `page_shown(line_key, has_more)`, `choices_offered(choice_keys)` (after the last page when it ends in a choice; `advance()` waits), `chosen(index)`, `finished`. Draws nothing |
| `SpeechBubbleComponent` | `scripts/components/dialogue/speech_bubble_component.gd` | On a character: `show_page(line_key, more)` shows a page in a chat bubble over its head (round corners, a curved tail pointing at the speaker; rich text, `RichText` tags), with a hint at the bottom: "F  Next page..." (bobbing, pulsing) or "F  End"; `show_choices(keys)` swaps the hint for buttons clicked with the mouse (`choice_pressed(index)`); `close()`. Drawn at screen size on its own CanvasLayer (sharp text), follows the sprite, hidden while paused, re-localized on language change; text wraps at 260 px. Sized the moment a page is shown (the label is laid out at its final width first), so it never flashes at the wrong size |
| `QuestLogComponent` | `scripts/components/quests/quest_log_component.gd` | On the player: the quests taken and completed. `add(quest)`, `has(quest)`, `is_completed(quest)`, `can_turn_in(quest, inventory)`, `turn_in(quest, inventory)` (takes the required item from the bag or a container's slots, pays `reward_currency`), `get_quests()`, `find_on(entity)`; signals `added(quest)`, `completed(quest)` |
| `RemoteCharacterComponent` | `scripts/components/network/remote_character_component.gd` | On another player's character (`scenes/characters/remote_player.tscn`) in a networked game: `apply(pose)` shows the action they play and takes the weapons out (`look`, an `EquipmentLook`). `capture(character, look)` makes a pose, `is_pose()` checks one, since it comes from the network. Movement is netfox's (below). Multiplayer.md |
| `DodgeComponent` | `scripts/components/movement/dodge_component.gd` | On a character (`GridCharacter.dodge`): the dodge roll. `request()`, `is_rolling()`, `is_invulnerable()` (hits miss), stepped from `GridCharacter.step()`. CharacterController.md |
| `HealthComponent` | `scripts/components/combat/health_component.gd` | Health: `take_damage()` (the deciding game), `show_hit()` (the others), `refill()`; signals `changed`, `damaged(amount)`, `depleted`. Combat.md |
| `TargetableComponent` | `scripts/components/combat/targetable_component.gd` | Makes its entity something to right-click and auto attack: `body`, `health`, `marker`, `ground_offset`, `radius`, `click_area`; `pick_at()` finds the one under a click. Combat.md |
| `TargetMarker` | `scripts/components/combat/target_marker.gd` | A `Node2D` on a targetable: the selection ring and a health bar. Combat.md |
| `AutoAttackComponent` | `scripts/components/combat/auto_attack_component.gd` | On a character: locks onto a target (`request_target()`, faces it via `GridCharacter.facing_target`) and auto attacks it on a timer with the main-hand weapon's range, speed and damage, Dexterity making it faster. `is_remote` on clients (the host decides). Combat.md |
| `AttackView` | `scripts/components/combat/attack_view.gd` | On a character, next to its `AutoAttackComponent`: shows each attack (`attack_shown`) in every game: the swing (`GridCharacter.play_gesture()`, either hand), the weapon's swing sound, a slash or stab in front of the character (`ItemData.attack_effect`) or a projectile flying to the target (`ItemData.projectile`). Combat.md |
| `AttackHud` | `scripts/components/combat/attack_hud.gd` | A `Node2D` under the local player: the swing timer bar under the feet, and the attack range circle around the locked target (`TargetableComponent.show_range()` → `TargetMarker`). Combat.md |
| `CombatVignette` | `scripts/ui/combat_vignette.gd` | A full-screen `ColorRect` in the HUD layer: a small red vignette (`assets/shaders/combat_vignette.gdshader`) that fades in while the local player's `CombatComponent` is engaged and out when combat ends. Combat.md |
| `SkillsComponent` | `scripts/components/progression/skills_component.gd` | On a character: the learned skills and where each came from (`learn(skill, source_key)`, signal `learned`). Skills.md |
| `HotbarComponent` | `scripts/components/combat/hotbar_component.gd` | On a character: which learned skill sits in each hotbar slot; `set_slot()`, `swap()`, `use()`, signals `changed`, `used`. Skills.md |
| `PlayerNetInput` | `scripts/components/network/player_net_input.gd` | Added in a networked game: a player's netfox input (steering, running, dodge), owned by that player. Multiplayer.md |
| `RollbackMovementComponent` | `scripts/components/network/rollback_movement_component.gd` | Added in a networked game: steps the character on netfox's ticks from its `PlayerNetInput`. Multiplayer.md |

`LockComponent` isn't built yet; a lock would set `InteractableComponent.is_enabled` or stop `Openable` from opening.

NPC scene as built (`scenes/npcs/npc.tscn`, the base; `old_man.tscn` and `quest_giver.tscn` inherit it and set `data`):

```
Npc (Node2D, npc.gd)                    # root (Npc, a GridCharacter): wires the components together
  Sprite (AnimatedSprite2D)             # baked from data.appearance
  Elevation (ElevationView)
  Shadow (GroundShadow)
  Interactable (InteractableComponent)  # F next to it -> interacted ("F  Talk")
  Dialogue (DialogueComponent)          # which page of data.lines is shown, and the quest offer's choice
  SpeechBubble (SpeechBubbleComponent)  # draws the page, its hint, and the Accept / Deny buttons
  Umbrella (HeldUmbrella)               # out in the rain, in data.umbrella_color; the level calls Npc.set_weather()
  # Movement (PatrolMovement)           # later: swap for WanderMovement or IdleMovement
```

The root connects `Interactable.interacted` to: start a conversation (turn toward whoever talked, empty the prompt so "F  Talk" doesn't cover the bubble, `Dialogue.start()`), or `Dialogue.advance()` if one is going on. `Dialogue.page_shown` → `SpeechBubble.show_page`, `choices_offered` → `show_choices`, `SpeechBubble.choice_pressed` → `Dialogue.choose`. With a quest the lines end in Accept / Deny; Accept adds it to the listener's `QuestLogComponent`, then the NPC says `accept_lines` or `deny_lines`; once taken it says `quest_taken_lines`; talking to it with the quest's item hands the quest in (`QuestLogComponent.turn_in()`) and it says `turn_in_lines`, then `quest_done_lines` from then on. Walking further than `leave_distance` (40 px) from it ends the conversation. Its interact area is its footprint plus `talk_area_margin`, set in `place_at()`. It stands still; the world makes it solid (the Gym: `GymMap.add_standing_character()`).

Door scene as built (`scenes/world/door.tscn`; `gate.tscn` is the same with a `Gate` root and a `GateView`):

```
Door (Node2D, door.gd)          # root: wires the components together, nothing else
  View (DoorView)               # draws the door open by open_amount (PassageView base)
  Interactable (InteractableComponent)  # F next to it -> interacted
  Openable (OpenableComponent)  # open/closed state and animation
  # Lock (LockComponent)        # later: locked until the player has the key item
```

The root connects `Interactable.interacted` to `Openable.toggle()`, `Openable.open_amount_changed` to the view, and switches the prompt between `open_prompt` and `close_prompt`. It also owns the panel's swing: the panel turns on a hinge (`hinge_inset` in from the side of the opening) up to `open_angle_degrees` (80°). A door swings outward (`outward_swing`, given by the world in `place()`), on the outer edge of its cell. The panel is solid while at rest, fully open or fully shut (`get_solids()`, a row of small boxes along it), and has no collision while it swings. When it comes to rest (`Openable.opened` / `closed`) on someone, `get_rest_push(actor)` says how far to move them out to one side, at right angles to the panel; the world tries the side their feet are on first, then the other. The world applies all of this (`GridCharacter.get_solids`, `GridCharacter.nudge`); `GymMap` also blocks a door's cell from `closing_started` until `opened`. The panel is drawn on its own child of the view, which sorts by the panel's front end (Door and view are y-sorted, so it sorts among the world).

`Gate` (`scripts/world/gate.gd`) extends `Door`: it swings away from whoever opens it (`_choose_swing()`), its panel stands on the fence line through the middle of the cell, and its two posts are always solid (`_get_fixed_solids()`). The Door works out its panel and solids once each time the panel moves and keeps them, since characters ask for them every frame.

