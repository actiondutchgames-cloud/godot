# Gym

The Gym is the sandbox room for trying out mechanics. It grows over time: each new mechanic is added as its own small piece, so it can be tested on its own and switched off without touching the rest.

- **Scene:** `scenes/tests/gym.tscn`
- **Scripts:** `scripts/tests/gym/` (mechanics in `scripts/tests/gym/mechanics/`)
- It replaces `scenes/tests/grid_movement_test.tscn`, which can be deleted once the Gym is confirmed working.

## What's in it

| Part | Script | What it does |
|---|---|---|
| Gym (root) | `gym.gd` | Reads movement input, follows the player with the camera, shows the status line and help panel, and sets up every mechanic |
| Map | `gym_map.gd` (`GymMap`) | The room: a grid read from a text layout, a placeholder floor, and walls with connection-based edges (World.md → "Wall shapes"). Y-sorted, so walls and characters draw by their feet. |
| Player | `scripts/characters/grid_character.gd` | Free movement (CharacterController.md) |
| Mechanics | `gym_mechanic.gd` (`GymMechanic`) | Base for each optional mechanic |

### Controls

| Key | What it does | From |
|---|---|---|
| Arrows / WASD / left stick | Move | core |
| Shift | Run | core |
| R / T | Random look / reset look | `LookRandomizer` |
| G | Toggle the grid overlay (cell lines and the player's cell) | `GridOverlay` |

The help panel in the top-left lists the controls of every mechanic that is switched on.

## Changing the room

Select the **Map** node and edit **Layout** in the Inspector. One character per cell:

| Character | Meaning |
|---|---|
| `#` | Wall |
| `P` | Player start |
| anything else (`.`) | Floor |

Without a `P`, the player starts on the first floor cell and a warning is printed.

New symbols (for example enemy spawns or hazards) should be added to `GymMap` together with the mechanic that uses them, and listed here.

## Adding a mechanic

1. Write a script in `scripts/tests/gym/mechanics/` that `extends GymMechanic` (no `class_name` needed).
2. Override `setup(new_context)`, call `super(new_context)` first, then connect signals and create any nodes it needs. `context` gives you the player, the map and the player's look (`GymContext`). If a mechanic needs something more, add a field to `GymContext`.
3. Override `get_help()` to return its controls, e.g. `"F: fire AoE"`.
4. Handle its own keys in `_unhandled_input`, guarded with `if context == null: return`.
5. Add a `Node` under **Mechanics** in `gym.tscn` with the script attached.
6. Add it to the Controls table above.

To switch a mechanic off, set its node's **Process Mode** to **Disabled**, or remove the node. A disabled mechanic is skipped completely: it isn't set up and its controls aren't listed in the help panel.

Keys are read with `Input.is_physical_key_pressed` / key events because `project.godot` has no input actions yet (CharacterController.md → open questions).

## Open questions (TBD)

- Make the Gym the project's main scene (needs a `project.godot` change; currently the character creator test).
- Whether mechanics that prove out move from `scripts/tests/gym/` into real game folders, and when.
