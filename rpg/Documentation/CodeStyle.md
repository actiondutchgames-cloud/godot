# GDScript Coding Standards

How we write GDScript in Weros (Godot 4.7, GDScript only). Read this before writing or reviewing any script.

**Baseline:** the official [GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html) and [Static typing in GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html). Where this doc is silent, follow those. Where this doc differs, this doc wins.

**Also consulted:** [GDQuest's GDScript guidelines](https://gdquest.gitbook.io/gdquests-guidelines/godot-gdscript-guidelines). It builds on the official guide; we adopt some of its extra rules and reject others (see "Where the sources disagree" at the bottom).

**Existing code:** all scripts were reviewed against this doc on 2026-12-10, including the reuse and performance rules (§9, §10). Don't do style-only rewrites of files; bring a file in line when you are already changing it for another reason.

---

## 1. Naming

| Thing | Style | Example |
|---|---|---|
| Files (`.gd`, `.tscn`, `.tres`) and folders | snake_case | `grid_character.gd`, `iron_sword.tres` |
| `class_name`, inner classes | PascalCase | `GridCharacter`, `NpcData` |
| Script file of a `class_name` | the class name in snake_case | `class_name NpcData` → `npc_data.gd` |
| Preloaded scripts/scenes held in a constant | PascalCase | `const Arrow = preload("res://scenes/items/arrow.tscn")` |
| Node names in scenes | PascalCase | `AnimatedSprite2D`, `HitBox` |
| Functions, variables, parameters | snake_case | `take_damage()`, `max_health` |
| Private members (functions and variables) | leading underscore | `_elapsed`, `_try_step()` |
| Constants | CONSTANT_CASE | `MAX_PARTY_SIZE` |
| Enum names | PascalCase, singular | `enum Element` |
| Enum members | CONSTANT_CASE | `Element.FIRE` |
| Signals | snake_case, past tense | `health_changed`, `quest_completed` |
| Signal callbacks | `_on_<node_name>_<signal_name>` | `_on_hit_box_area_entered()` |

- **Private means "only this script uses it".** Godot doesn't enforce it, so treat a leading `_` as a promise: never touch another object's `_member`.
- **Booleans** start with `is_`, `has_`, `can_` or a similar verb so conditions read like English: `is_running`, `can_enter`, `has_target`. This applies to new code; existing names like `running` or `uses_palette` are renamed only when that code is next changed.
- **Signals:** past tense for things that happened (`died`, `item_picked_up`). For the start and end of an action, use `_started` / `_finished` (`step_finished`, `dialogue_started`).
- **Signal callbacks** follow the Godot 4 editor default. When a node connects to its own signal, drop the node name: `_on_area_entered()`.
- **Write whole words:** `character_position`, not `char_pos`. Short names (`i`, `e`) are fine only for loop counters or a variable used within a few lines.
- **Don't repeat the class in member names:** `Inventory.add(item)`, not `Inventory.add_item(item)`; a `Quest` signal is `completed`, not `quest_completed`.

## 2. Static typing

Everything is statically typed: member variables, local variables, parameters, return types (including `-> void`), loop variables, arrays and dictionaries.

```gdscript
var direction := Vector2(1, 0)           # inferred from the constructor
var target := _pick_target()             # inferred from the return type
var max_health: int = 100                # number literal: write the type
var speed: float = 0.0

func take_damage(amount: int) -> void:
	pass

for part: AppearancePart in parts:
	pass
```

- **Infer whenever possible (`:=`).** Let Godot infer the type from constructors, typed function results, constants and typed variables. Every function has a declared return type, so `var target := _pick_target()` is still fully typed. The editor shows the inferred type on hover.
- **Write the type explicitly when Godot can't infer the right one:**
  - Number literals, because `0` would become `int` where `float` may be meant: `var speed: float = 0.0`. (`var speed := 0.0` is also fine; a bare `:= 0` is only OK when an `int` is truly meant.)
  - Values typed as `Variant`, such as `Array.pop_back()`, `Dictionary.get()`, untyped `Array` elements, or `Callable.call()`: `var text: String = list.pop_back()`.
  - `null` and empty collections: `var target: Node2D = null`, `var items: Array[ItemData] = []`.
  - Exported variables, so the Inspector type is obvious at a glance: `@export var tile_size: int = 32`.
- If `:=` gives a "cannot infer type" error, write the type; don't drop typing.
- **Typed collections:** `Array[ItemData]`, `Dictionary[StringName, Vector2i]`. Nested typed collections aren't supported; use a Resource or inner class instead of `Array[Array[int]]`.
- **Nodes from `get_node()` / `$`:** always give the type, because Godot can only infer `Node`:
  ```gdscript
  @onready var health_bar: ProgressBar = $UI/HealthBar
  ```
- **Casting:** `as` silently gives `null` on a wrong type. Prefer an `is` check when a wrong type would be a bug:
  ```gdscript
  if not body is GridCharacter:
  	push_error("Expected a GridCharacter, got %s" % body)
  	return
  ```
- **Untyped declaration warning:** turn on **Project Settings → Debug → GDScript → Untyped Declaration** as a warning. The owner changes this in the editor; don't edit `project.godot` by hand. `:=` counts as typed for this warning. Leave the separate **Inferred Declaration** warning off, since it flags every `:=` and contradicts our inference rule.
- **Editor tip:** turn on **Editor Settings → Text Editor → Completion → Add Type Hints** so generated code (signal callbacks, overrides) comes with types.

## 3. Script layout

Top to bottom, in this order (official guide order):

```
01. @tool, @icon, @static_unload
02. class_name
03. extends
04. ## doc comment
05. signals
06. enums
07. constants
08. static variables
09. @export variables
10. other public variables
11. private variables (_name)
12. @onready variables
13. _static_init()
14. other static functions
15. built-in virtual methods, in this order:
      _init, _enter_tree, _ready, _process, _physics_process,
      then the rest (_input, _unhandled_input, _exit_tree, _notification…)
16. public methods
17. private methods (including signal callbacks)
18. inner classes
```

- Within a group, public comes before private.
- Group `@export` variables with `@export_group("Combat")` once a class has more than about six of them.
- Declare a member variable only if more than one function needs it; otherwise make it local.
- Declare local variables close to where they're first used.
- Keep each script about one thing. If a script grows past roughly 300–400 lines, consider whether it is doing two jobs, and split it (for example data and rules in one class, building nodes in another, as `GymLayout` / `GymBlockBuilder` / `GymMap`).

## 4. Formatting

- **Indentation:** tabs (Godot default). Continuation lines get **two** extra indents, except inside arrays, dictionaries and enums, which get one.
- **Line length:** stay under **100 characters**. Under 80 is nicer for side-by-side diffs but not required.
- **Blank lines:** two between functions and around inner classes; one inside a function to separate logical steps.
- **One statement per line.** No `if x: do_thing()` on one line. The ternary `a if cond else b` is fine.
- **Long conditions:** wrap in parentheses (not backslashes) and start continuation lines with `and` / `or`:
  ```gdscript
  if (
  		position.x > 200 and position.x < 400
  		and position.y > 300 and position.y < 400
  ):
  	pass
  ```
- **Multi-line collections and enums:** one item per line and a trailing comma after the last item. Short single-line lists don't get a trailing comma.
- **Operators:** use `and`, `or`, `not`, never `&&`, `||`, `!`. One space around operators and after commas. No spaces to line things up vertically.
- **No unneeded parentheses:** `if is_colliding():`, not `if (is_colliding()):`.
- **Strings:** double quotes, unless single quotes save escaping.
- **Numbers:** write `0.5` and `13.0`, never `.5` or `13.`. Lowercase hex (`0xfb8c0b`). Underscores in big numbers (`1_000_000`).
- **StringName / NodePath literals:** use `&"walk"` for StringNames that are compared or used as keys (animation names, ids, directions), as the current code does.
- **Files:** UTF-8, LF line endings, newline at end of file (Godot's editor does this by default).

## 5. Functions and control flow

- **Guard clauses first.** Check for "nothing to do" at the top and return early, so the main logic isn't nested:
  ```gdscript
  func _play(animation: StringName) -> void:
  	if sprite == null or sprite.sprite_frames == null:
  		return
  	...
  ```
- A `return` in the middle of a function is allowed when it makes the code simpler, but if a function has several, consider splitting it.
- Keep functions short and focused. A function that needs a comment per block probably wants to be split into named helpers.
- Prefer a meaningful default over `null` (`Vector2.ZERO`, an empty array, `&""`). When a function can legitimately return nothing, say so in its doc comment ("Returns null if…").
- Use `assert()` for programmer mistakes that should never happen in a correct build. Use `push_error()` / `push_warning()` for problems that can happen at runtime (bad data in a `.tres`, missing file) and handle them.
- No magic numbers. Give a value a named constant, or make it an `@export` (or a field in a data resource) if a designer might tune it.

## 6. Nodes, scenes and signals

- **"Call down, signal up."** A parent may call methods on its children. A child never reaches up to its parent or siblings; it emits a signal and lets the parent decide.
- **Cache nodes** in typed `@onready` variables instead of repeating `$Path` lookups.
- **Scene-unique names (`%Name`)** for nodes a script needs deep in its own scene, so moving them around doesn't break paths.
- **`@export` node references** (like `GridCharacter.sprite`) when the node is supplied from outside or could be anywhere.
- **Connect signals in code only**, in `_ready()` (or where the node is created), with the Godot 4 syntax:
  ```gdscript
  func _ready() -> void:
  	hit_box.area_entered.connect(_on_hit_box_area_entered)
  ```
  Don't connect signals in the editor's Node tab: those connections hide inside `.tscn` files and are easy to miss when reading code.
  Use `signal_name.emit(args)`, not `emit_signal("signal_name", args)`. Never use string-based `connect()`.
- **Signal parameters are typed:** `signal step_finished(cell: Vector2i)`.
- **Components over big scripts.** Put each behaviour in its own component node (a child with a script that does one job) and swap components to change behaviour, rather than adding flags or `match` branches to one script. A component that acts on its entity gets it through an `@export` reference, never `get_parent()`. Full rules: `Documentation/Architecture.md` → "Components".
- **Autoloads** are for truly global services (save system, event bus). Don't add one without asking; see `Documentation/Architecture.md`.
- **2D vs 3D:** don't choose node types by default; see `Documentation/Architecture.md` → "2.5D approach".

## 7. Resources and data

- Resource classes live in `scripts/resources/`, have a `class_name`, and use `@export` on every field so they're editable in the Inspector.
- Scene scripts read stats, names and text from their data resource. Don't hard-code them in scripts or scenes.
- **Never change a shared `.tres` at runtime.** Every instance shares the loaded resource. If runtime state is needed, `duplicate()` the resource first or keep the state on the node.
- Use typed arrays of resources (`Array[AppearancePart]`) rather than dictionaries of loose values.
- Prefer `preload()` for resources known when the script is written; use `load()` only for paths decided at runtime.

## 8. Comments and documentation

- **`##` doc comments** on every `class_name` script (after `extends`), every signal, every public method, and every `@export` whose meaning isn't obvious from its name. Godot shows these in its built-in help and the Inspector.
  - Describe what it does, not how. Start method docs with a verb ("Puts the character on a cell…"); start return descriptions with "Returns…".
  - Mention units and ranges: "Seconds to cross one tile", "-1, 0 or 1".
- **`#` comments** explain *why* something non-obvious is done (an engine workaround, a timing trick), not what the code obviously does.
- Comments start with a space (`# Like this`); commented-out code doesn't (`#print(x)`). Don't commit commented-out code; delete it.
- Prefer comments on their own line; inline comments only for a few words.
- **`# TODO:`** for unfinished work, so it is searchable. Placeholder numbers or text must have a `TODO` (see CLAUDE.md: never invent stats silently).
- `#region` / `#endregion` (no space after `#`) are fine for folding long sections, but a script that needs many regions should probably be split.

## 9. Reuse: write it once (owner's rule, 2026-12-10)

Make as much code reusable as possible. Before writing something, check whether it already exists; when the same code shows up twice, pull it out.

- **Same function in two classes → share it.** Pick the tool that fits:
  - **A base class (inheritance)** when the classes are the same kind of thing with variants: `Gate extends Door`, `DoorView`/`GateView extend PassageView`, `ElevationView`/`InteractorComponent extend CharacterComponent`, every Gym mechanic `extends GymMechanic`. Put the shared code in the base, and let variants override a small hook (`_choose_swing()`, `_get_fixed_solids()`, `_draw_panel()`).
  - **An interface** (a base class whose methods subclasses override, since GDScript has no `interface` keyword; or a documented duck-typed method) when unrelated classes must answer the same question. Callers use the base type.
  - **A static helper class** for small functions that don't belong to any one object: `ShapeUtils` (rect corners, line boxes, distances), `NodeUtils` (find a child by type, free children, parent-to-global transforms), `MoveInput` (movement keys and stick), `UiStyle` (shared UI colours, labels). Helpers live in `scripts/utils/` (or next to their topic, like `scripts/ui/ui_style.gd`), extend `RefCounted`, have a `class_name`, and contain only `static func` and constants.
  - **A method on the data or component that owns the data**, when every caller computes the same thing from it: `EquipmentComponent.get_replaced_by(item)`, `EquipmentComponent.get_bonus(stat)`, `CharacterOptions.randomize_appearance()`, `CharacterSpriteBaker.apply_to()`.
- **Same code twice in one class → make it a function.** If a block of two or more lines (or one long expression) appears twice in a script, give it a name and call it (for example `GridCharacter._move_by()` and `_update_ground()`). Repeated values become constants.
- **Prefer data over copy-pasted branches.** When several lines differ only by a name or a value, loop over a table (`CharacterSpriteBaker.PART_LAYERS`, `CharacterOptions.APPEARANCE_LISTS`) instead of writing each one out.
- **Don't over-share.** Two pieces of code that look alike but mean different things (and will change for different reasons) can stay separate. Share when a fix to one would have to be made to the other too.
- **Components still don't reach into each other** (Architecture.md → "Components"). Reuse through a base class or a helper, not by one component calling into another's internals.

## 10. Performance and scalability (owner's rule, 2026-12-10)

Write code that stays fast as the game grows: more characters, bigger levels, more items. The aim is to avoid costs that grow with the size of the world, not to micro-optimize.

- **Work when something changes, not every frame.** Use signals or setters instead of polling in `_process`. Turn processing off when there's nothing to do (`set_process(false)`), for example a prompt that's hidden or a door at rest.
- **Cache what's expensive and doesn't change often.** Work out a value when its inputs change and keep it (`Door` caches its panel and solids when it moves; `GymFence` its solids; `CharacterSheet` its animation names). Cache node lookups (`@onready`) and resources (`preload`); never call `get_node()` or `load()` in `_process`.
- **Look up near, not everything.** A per-frame query should only look at what's nearby (cells around an area, a spatial lookup), not loop over every object in the level. `GymMap.get_solids()` only checks the cells around the area. When a loop over "all of X" runs every frame, mark it with a `# TODO:` saying how it would scale (see `InteractorComponent`).
- **Pick the right container.** Use a `Dictionary` (or a set as `Dictionary[Key, bool]`) for "is X in here?" checks, not `Array.has()` on a long list. For tight loops over many values (pixels), a packed array lookup beats a `Dictionary` lookup.
- **Don't rebuild what you can update.** Build UI rows and nodes once, then change their text or colour (`InventoryScreen` stat rows), instead of freeing and recreating them on every change.
- **Batch drawing.** One `draw_multiline()` call instead of one `draw_line()` per line; build static shapes once rather than redrawing them.
- **Measure before clever tricks.** Static typing already makes GDScript faster. Anything beyond the rules above (object pools, threads, moving code to C++) needs a profiler measurement first.

## 11. Tests and throwaway code

- Test scenes and their scripts go in `scenes/tests/` and `scripts/tests/`. They follow the same rules, but may be less documented.
- Debug `print()` calls are removed before committing, unless they're in a test script. Use `print_debug()` or `push_warning()` for messages that should stay.

## 12. Network code

Rules for anything sent between players' games (details and why: `Documentation/Multiplayer.md` → "Rules for network code").

- **Never trust what arrives.** RPC arguments and packets come from another player's game: check every value's type and range before use, and look things up only in known places (`ItemData.load_by_id()`). Never turn on object decoding.
- **The host decides shared state (owner's rule).** A client asks (an `"any_peer"` RPC to peer 1); the host checks the request and sends the result to everyone (an `"authority"` RPC). Show the likely result on the client at once only where smoothness needs it (movement, a ticking clock), and let the host's answer correct it.
- **A player's message only changes that player's own things, or asks the host.** Find the sender by `multiplayer.get_remote_sender_id()`, never by an id inside the message. Name world things by their path from the level's map and look the path up in a list of known entities.
- **Keep messages small and rare.** Send state when it changes (reliable) or at a fixed rate (unreliable, for positions), not every frame.
- **RPC methods live on nodes at the same path in every game**, and are marked with the narrowest `@rpc` mode that works.
- **Bump `NetworkSession.PROTOCOL_VERSION`** when what's sent changes.

---

## Where the sources disagree (and what we chose)

| Topic | Official guide | GDQuest | Weros |
|---|---|---|---|
| `:=` inference | Use `:=` only when the type is on the same line | Infer whenever possible, even from function calls | GDQuest: infer whenever possible (owner's choice) |
| Boolean names | No rule | Always `is_` / `can_` / `has_` | Prefix required for new code (owner's choice) |
| `return` mid-function | No rule | Only at start (guards) and end | Guards first; mid-function allowed when simpler |
| Doc comments | Recommended for classes | "Use comments sparingly" | `##` on classes, signals and public methods |
| `@onready` placement | After private variables | Right before `_init` / `_ready` | Official (they end up adjacent anyway) |
| Signal callback names | (Godot 4 editor: `_on_node_name_signal`) | `_on_NodeName_signal` (Godot 3 style) | Godot 4 editor default |
| Signal connections | Not covered | Not covered | Code only (owner's choice) |
| Untyped code | Not covered | Not covered | Untyped Declaration warning on (owner's choice) |
| Folder layout | Not covered | Group a scene's script, art and scene together (by feature) | By type, as already decided in CLAUDE.md and Architecture.md |

## Open decisions

- Optional: adopt [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) (`gdformat` / `gdlint`) to check formatting automatically. Needs Python; not decided.
