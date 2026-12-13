# Netcode

How networked play should work for **movement and combat**: who decides what, how each player's game hides lag, and how combat effects are sent. Research done 2026-12-12 for a listen-server game (one player hosts and plays) with up to 5 players, maybe more later. [Multiplayer.md](Multiplayer.md) describes what's built now (hosting, joining, transports); this doc is the plan for what comes next.

**Built so far (2026-12-12):** netfox is installed, player movement and the dodge roll run on it ("What's built" below). Combat over the network isn't built yet. Recommendations are Claude's, from the sources at the end; the owner's rules are marked as such. Numbers are starting points to tune.

## The owner's rules (2026-12-12)

- **Game logic and state live on the server (the host).** Health, damage, hits, cooldowns, mana, loot, enemies: the host decides.
- **Smooth things like movement are predicted on the client and confirmed by the server.** A player's own character reacts to their keys at once; the host checks it and corrects it if needed.
- **Visuals are never replicated.** The host tells clients *which* effect to play ("play effect X here"); each game draws it itself.

The research backs all three. This is the standard model for fast action games (Quake, Source, Overwatch), and Godot's own docs recommend it: "the server remains the source of truth for important states", with clients sending "input or movement intent" rather than final positions ([Godot: High-level multiplayer](https://github.com/godotengine/godot-docs/blob/master/tutorials/networking/high_level_multiplayer.rst)).

## What contradicted the build before netfox

Items 1 to 3 were fixed by moving movement onto netfox ("What's built" below); 4 is still open. What the code did before:

1. **Each player sends their own position, and everyone believes it** (`PlayerReplicator` sends this player's pose; the host relays it). That's *client authority* for movement. It's fine for walking around the Gym, but once combat exists the host must know where everyone is from its own simulation, or a dodge, a knockback or a speed hack can't be checked. **Change:** clients send *inputs* (move direction, run, attack, dodge, cast, each stamped with a tick number); the host moves every character and sends the results back. See "Player movement" below.
2. **Movement runs in `_process` with the frame's delta.** Prediction and correction need every game to step a character the same way, so movement has to run on a **fixed tick** (for example 30 times a second) with a fixed delta, separate from the frame rate. Drawing can still be smooth by interpolating between ticks. The good news: `GridCharacter` moves with its own grid collision, not Godot physics, so it can be re-run several times in one frame for corrections. Godot's physics bodies can't be stepped by hand, which is the main limit of rollback addons in Godot ([netfox: Rollback caveats](https://raw.githubusercontent.com/foxssake/netfox/main/docs/netfox/tutorials/rollback-caveats.md)).
3. **Remote players ease toward the latest pose and jump if more than 96 px away** (`RemoteCharacterComponent`). That works, but it moves at whatever pace packets arrive, so jitter shows. **Change:** keep a short buffer of timed snapshots and draw other players about 100 ms in the past, interpolating between two known snapshots. See "Other players".
4. **Clients' messages are relayed through the host to other clients** (Godot's `server_relay`). Under server authority clients only talk to the host, and the host sends everyone the state. Turning relay off also stops one client sending RPCs to another.

Nothing found argues against the owner's rules for this game. The one serious alternative, letting each player own their own character ("distributed authority"), is what many co-op games ship with because it's simple and hides lag completely, but it trusts every client and makes combat between players and shared enemies hard to keep fair ([Fiedler: Choosing the right network model](https://mas-bandwidth.com/choosing-the-right-network-model-for-your-multiplayer-game/)). It's noted in "Alternatives" in case the work proves too heavy.

## Authority: who decides what

| Thing | Decided by | Clients |
|---|---|---|
| A player's position, facing, dodge, dash | Host (from the player's inputs) | The owner predicts it; others interpolate it |
| Attacks landing, damage, health, death | Host | Show results; the attacker may show a *predicted* hit flash only (below) |
| Cooldowns, mana, stamina, buffs | Host | The owner predicts the bar going down; host corrects it |
| Enemies (movement, AI, attacks) | Host | Interpolate |
| Projectiles and spells | Host | The caster predicts it; others simulate it from a spawn event |
| Loot, pickups, doors, quests, day/night, weather | Host | Show state |
| Effects, sounds, camera shake, damage numbers' look | Each game, locally | Played from events or state changes |

**The host plays with zero lag.** That's normal for a listen server and acceptable in co-op. The host can also cheat; with friends that's fine, and dedicated servers (Multiplayer.md → "Later") are the fix if it ever matters ([Fiedler](https://mas-bandwidth.com/choosing-the-right-network-model-for-your-multiplayer-game/)).

## Player movement: prediction and correction

The standard method ([Gambetta, Part II](https://gabrielgambetta.com/client-side-prediction-server-reconciliation.html)):

1. Every tick, the client reads input, **moves its own character at once** (prediction), stores the input with its tick number, and sends it to the host.
2. The host applies each player's inputs in tick order, moving the characters with the same `GridCharacter` code, and sends back each player's state with "last input tick I've applied".
3. When the client gets that state, it **resets its character to the host's state and re-applies every input the host hasn't seen yet**. If the prediction was right, nothing visibly changes. If not (another player blocked the way, the host applied a knockback), the character is corrected.
4. Small corrections are smoothed over a few frames on the sprite only (the logical position snaps; the drawn one eases), so a 2–3 px fix never reads as a jerk.

**Recommendations for this game:**

- **Send each input packet with the last 3–4 ticks of input** (it's a few bytes each). A lost packet then costs nothing, and inputs can go unreliable.
- **The host keeps a small input buffer per client** (1–2 ticks) so uneven arrival doesn't starve it. If a client's input is missing for a tick, repeat their last one.
- **The host checks inputs, not positions:** a direction longer than 1 is cut to 1, a dodge on cooldown is refused, and so on. There's no speed hack to check because the client never says where it is.
- **Everything that moves the player has to run inside the tick:** walking, running, hops, ledges, dodges, dashes, knockback. Anything that moves the player outside it (a tween, an animation moving the node) will be undone by the next correction.

## Other players and enemies: interpolation

The client draws other players and enemies **slightly in the past**, between two snapshots it already has, so they move smoothly no matter how packets arrive ([Gambetta, Part III](https://gabrielgambetta.com/entity-interpolation.html)).

- **How far in the past:** enough to survive one or two lost packets. Source draws 100 ms behind at 20 snapshots a second (two snapshots' worth) ([Valve: Source Multiplayer Networking](https://developer.valvesoftware.com/wiki/Source_Multiplayer_Networking?uselang=zh)). Fiedler recommends about three send intervals plus a little for jitter ([Snapshot interpolation](https://gafferongames.com/post/snapshot_interpolation)). **Start at 100 ms with snapshots 30 times a second** (three snapshots of slack), and make it a setting.
- **Extrapolation** (guessing ahead from the last velocity) only when snapshots stop coming, and **only up to 250 ms**, then freeze. Source uses the same limit because "the prediction errors would become too big after that" ([Valve](https://developer.valvesoftware.com/wiki/Source_Multiplayer_Networking?uselang=zh)); Fiedler found extrapolation poor except for short, straight-line motion ([Fiedler](https://gafferongames.com/post/snapshot_interpolation)). Top-down walking is mostly straight lines, so short extrapolation will look fine.
- **Animations come from the state, not separately:** a snapshot carries the animation (idle, walk, run, attack id, dodge) and how far into it the character is, so a remote swing plays in step with its hit.

## Combat under lag

The general rule from every source: **play the attacker's own feedback at once, decide the outcome on the host, and keep anything permanent (health, death, loot) waiting for the host** ([Jiménez Morales: The art of hit registration](https://danieljimenezmorales.github.io/2023-10-29-the-art-of-hit-registration)).

### Melee (sword, spear, mace)

- **The attacker's swing starts at once on their screen** (predicted animation, whoosh sound). The swing is sent as an input with its tick.
- **The host decides what the swing hits.** Each attack has a hit shape (an arc or box in front of the character) that's live for certain frames.
- **Lag compensation for players hitting enemies (recommended):** the host keeps about one second of every enemy's past positions (one small entry per tick; cheap in 2D). When a client's swing arrives, the host checks the hit shape against **where the enemies were on that player's screen** (the swing's tick minus the client's interpolation delay), not where they are now. This is how Source, Overwatch and others make hits feel fair to the attacker ([Gambetta, Part IV](https://gabrielgambetta.com/lag-compensation.html); [Valve](https://developer.valvesoftware.com/wiki/Source_Multiplayer_Networking?uselang=zh)).
- **Cap the rewind at about 200 ms.** Past that, the player has to lead their swings. Overwatch turns rewind off above about 220 ms round trip; Battlefield 4 and Overwatch cap at 250 ms ([Edgegap: Overwatch netcode](https://edgegap.com/blog/game-backend-deep-dive-overwatch-2016-netcode-architecture-rollback); [Jiménez Morales](https://danieljimenezmorales.github.io/2023-10-29-the-art-of-hit-registration)).
- **Hit feedback:** the attacker may play a light "contact" spark at once when *their own game* thinks the blade touched something (predicted), but **damage numbers, hit-stun and the health bar wait for the host's hit event**. Mistfall Hunter shows what goes wrong when predicted hits disagree with the server: phantom hits and missing damage ([HostedGG: Mistfall Hunter hit registration](https://hostedgg.com/wiki/mistfall-hunter/hit-registration)). Keep the predicted part small and cosmetic.
- **Very short hit windows are risky.** Mistfall Hunter's 62 ms active window leaves little room for client and host to agree ([HostedGG](https://hostedgg.com/wiki/mistfall-hunter/hit-registration)). Aim for active frames of **at least 2 ticks (66 ms at 30 Hz), ideally 100 ms+**.

### Enemies hitting players, dodges and i-frames

This is the hardest case: the enemy lives on the host, the dodge starts on the client, and each sees the other late.

- **The dodge is predicted:** it starts the instant the key is pressed, moves the character on the tick, and the owner sees their own i-frames at once.
- **The host honours the dodge from when it was pressed, not when it arrived (recommended, "favour the dodger").** The input carries its tick. When an enemy hit lands on the host, it checks whether that player has a dodge input stamped *earlier* than the hit, even if it arrived later. If so (within a cap of about 150 ms), the hit misses. Concretely: hits on players are held for the player's input delay (their half round trip plus a tick) before they're applied, or applied and then refunded if an earlier-stamped dodge arrives. Either way the rule is the same. In co-op it's better to forgive a dodge than to punish one the player clearly saw themselves do.
- **Design for lag:** enemy attacks get a clear wind-up (telegraph) of **at least 300–400 ms**, longer than the worst round trip you support. Players react to the wind-up, which everyone sees, rather than the hit frame. Other players and enemies are drawn ~100 ms in the past, so a tight hit frame always feels early.
- **Dashes and dodges should follow a fixed curve** (set distance over set ticks) rather than physics-like acceleration. Then the host's run and the client's prediction match almost every time and corrections are rare.
- **If the dodge is refused** (stamina gone on the host, stunned before it), the client is corrected to the host's state: the dodge stops and the hit lands. That's the "cancelled dodge" Mistfall Hunter players see ([HostedGG](https://hostedgg.com/wiki/mistfall-hunter/hit-registration)); it should be rare if stamina and stun are predicted too.
- **In player-versus-player later**, "favour the dodger" and "favour the attacker" pull against each other; both caps then need tuning. Not an issue for co-op.

For Honor's experience is worth knowing: it added a small fixed delay (33 ms) to offensive inputs only, so defenders have more time to see attacks coming at 100 ms of lag; parries stay instant ([Ubisoft: Input delay in For Honor](https://www.ubisoft.com/en-us/game/for-honor/news-updates/4qgcoZf3m61lpWD8GlN4JO/input-delay-in-for-honor)). Not needed now, but a tool to remember if duels arrive.

### Spells and projectiles

Halo: Reach's grenade throw is the model: the throw **animation** plays the instant the button is pressed, the client asks the host, the host checks (alive, has grenades, not driving), and only then does the grenade exist; the animation covered the wait so well players didn't notice ([Wolfire: Halo networking GDC summary](https://wolfire-blog.appspot.com/2011/03/GDC-Session-Summary-Halo-networking)).

- **Cast:** the caster's game starts the cast animation and its glow at once (predicted), and sends "cast spell X at target/direction" with its tick. The host checks mana, cooldown, range and line of sight, then sends a reliable **spell started** event to everyone, or **refused** to the caster (who cancels the animation).
- **Slow projectiles (fireballs, arrows):** send one **spawn event** (spell id, start position, direction, start tick) and let every game move it itself. It travels in a straight line, so every game agrees; no per-tick updates needed. Clients that get the event late move it forward by the ticks they missed. **Only the host decides what it hits** and sends a hit event. The caster can show a predicted projectile at once and blend it onto the host's one, which is exactly what netfox's `NetworkWeapon` does ([netfox: NetworkWeapon](https://raw.githubusercontent.com/foxssake/netfox/main/docs/netfox.extras/guides/network-weapon.md)).
- **Instant spells (a bolt, a heal on a target):** treat like melee: rewind the target's position up to the cap.
- **Area spells (circles on the ground):** send the area as one event (centre, radius or cells, start tick, duration). The grid already supports AoE (CLAUDE.md), so it's a list of cells.
- **Channelled or lasting effects (a shield, a burning debuff):** these are *state*, not events: the host sends "player 2 has `burning` until tick N" and each game shows it while it lasts. A player who joins mid-fight then sees it too, which events alone can't do.

## Effects and sounds: send events, not visuals

Halo: Reach splits network data three ways, and so should this game ([Wolfire](https://wolfire-blog.appspot.com/2011/03/GDC-Session-Summary-Halo-networking)):

| Kind | Example | How sent |
|---|---|---|
| **State** | positions, health, buffs, enemy AI state | Repeated snapshots; lost ones are replaced |
| **Important events** | hit landed (damage, crit, kill), spell started, item dropped | Reliable, once |
| **Cosmetic events** | sparks, impact puffs, bullet holes | Unreliable, once; fine if one is lost |

**Recommendations for this game:**

- **Most effects should need no message at all.** If a snapshot says a character is in `attack_sword_2` at frame 3, every game already knows to play the whoosh, the trail and the dust. Footsteps, dust, weapon trails, cast glows, dodge afterimages: all come from animation state, the way `DustPuffs` already works from `GridCharacter.animation`.
- **Effects that carry information go in the gameplay event they belong to.** A **hit event** (attacker, target, attack id, damage, crit, knockback direction, tick) is enough for every game to play the hit spark, the sound, the flash, the damage number and the camera shake. One reliable message, no "play effect" message beside it.
- **A separate `play_effect` message only for effects that have no other cause** (an environmental explosion, a scripted flash). Send a **small integer id** from a fixed table (a `.tres` list of effects), a position, and optionally a direction and a target id to attach to. Never scene paths or strings (smaller, and untrusted text never picks what loads; Multiplayer.md → "Rules for network code").
- **No double effects for the player who caused them:** the attacker's game already played its predicted swing sounds, so events carry the attacker's id and the attacker's game skips what it predicted, playing only what it couldn't know (damage, the target's reaction).
- **Only send to players near enough to see it** (Godot's visibility filters, below), and let each game skip effects that are off screen.
- Overwatch gathers all impact effects for a frame in one place and spawns them in a batch, which keeps a per-frame budget ([Edgegap: Overwatch](https://edgegap.com/blog/game-backend-deep-dive-overwatch-2016-netcode-architecture-rollback)). Worth copying: one `CombatEffects` node per game that takes events and spawns from a pool (like `DustPuffs`' pool), with a cap per frame.

## Tick rates and bandwidth

What the references use:

| Game / tool | Simulation | Sent to clients |
|---|---|---|
| Source (CS, TF2) | 66 ticks/s | 20 snapshots/s by default, drawn 100 ms behind ([Valve](https://developer.valvesoftware.com/wiki/Source_Multiplayer_Networking?uselang=zh)) |
| Overwatch | ~60/s (16 ms frames) | ([Edgegap](https://edgegap.com/blog/game-backend-deep-dive-overwatch-2016-netcode-architecture-rollback)) |
| netfox (Godot addon) | 30 ticks/s default | ([netfox settings](https://raw.githubusercontent.com/foxssake/netfox/main/addons/netfox/netfox.gd)) |
| This game now | each frame | 20 poses/s |

**Recommendation: simulate at 30 ticks a second, send snapshots at 30 a second, draw at the screen's rate with interpolation.** A top-down RPG with ~100 ms+ hit windows doesn't need more; 60 is an easy later change if melee feels loose (it doubles bandwidth). Clients send inputs 30 times a second (each carrying the last few ticks).

**Rough bandwidth** (assuming ~40 bytes per character per snapshot, like today's pose, plus ~60 bytes of UDP, ENet and Godot overhead per packet):

| Players | Host upload (to all clients) | Each client's download |
|---|---|---|
| 5 (4 clients) | ~31 KB/s (~250 kbit/s) | ~8 KB/s |
| 8 (7 clients) | ~80 KB/s (~640 kbit/s) | ~11 KB/s |
| 16 (15 clients) | ~320 KB/s (~2.5 Mbit/s) | ~21 KB/s |

Enemies add their own entries (~25 bytes each in view). Five players is comfortable on any home connection; the host's upload is the limit, and it grows with the *square* of the player count (more clients, each needing more characters). To grow past ~8:

- **Only send what each player can see** (interest management): Godot's synchronizer visibility filters, or the same check in custom snapshots.
- **Send unchanged things less often** (Halo sends far objects rarely and near ones often ([Wolfire](https://wolfire-blog.appspot.com/2011/03/GDC-Session-Summary-Halo-networking))); idle characters already drop to 2 a second today.
- **Pack values:** positions as 16-bit integers in tenths of a pixel, facing as one byte of 8 directions, animation as a byte id.

## Godot 4 specifics

The project is on Godot 4.7.

### RPCs

`@rpc(mode, sync, transfer_mode, channel)` ([Godot docs](https://github.com/godotengine/godot-docs/blob/master/tutorials/networking/high_level_multiplayer.rst)):

- `"any_peer"` lets clients call it (inputs, cast requests); `"authority"` only the host (snapshots, events).
- `"call_local"` also runs it on the caller; handy because the host is also a player.
- `"unreliable"`, `"unreliable_ordered"` (old packets dropped if a newer one arrived) or `"reliable"`.
- **Channels:** separate lanes so a lost reliable message doesn't hold up others. Suggested: channel 0 reliable gameplay events (hits, deaths, spells), channel 1 unreliable inputs, channel 2 unreliable snapshots, channel 3 unreliable cosmetic effects, channel 4 reliable chat and lobby. The docs warn that unreliable-ordered with variable-size packets loses more packets unless they're on their own channel.
- `multiplayer.get_remote_sender_id()` is the only trustworthy "who sent this" (already a rule in Multiplayer.md).

### MultiplayerSynchronizer and MultiplayerSpawner

From the engine's class reference ([MultiplayerSynchronizer](https://raw.githubusercontent.com/godotengine/godot/master/modules/multiplayer/doc_classes/MultiplayerSynchronizer.xml), [SceneReplicationConfig](https://raw.githubusercontent.com/godotengine/godot/master/modules/multiplayer/doc_classes/SceneReplicationConfig.xml)):

- Each property is **Always** (sent every `replication_interval`, unreliable) or **On change** (sent reliably when it changes, at most every `delta_interval`).
- Visibility: `public_visibility`, `set_visibility_for(peer)` and `add_visibility_filter()` give per-player interest management; with a `MultiplayerSpawner`, a node is also spawned and despawned for a player as it becomes visible.
- **What it doesn't do:** no tick numbers, no interpolation, no prediction, no rewind. It just sets the property on the other end.

**Recommendation:**

- **Players and enemies: custom tick-stamped snapshots and input RPCs** (as `PlayerReplicator` already does), or netfox (below). The synchronizer alone can't do prediction or proper interpolation.
- **Slow, simple state: MultiplayerSynchronizer with On change.** Health, mana, buffs, door open, chest looted, quest flags, time of day. It's reliable, needs no code, and late joiners get it.
- **Things that come and go (enemies, projectiles that need state, item drops): MultiplayerSpawner**, so they exist on every game at the same node path.

### netfox (addon)

[netfox](https://github.com/foxssake/netfox) (MIT, version 1.49.12 on its main branch when checked) is the most complete netcode addon for Godot 4 ([README](https://raw.githubusercontent.com/foxssake/netfox/main/README.md)). It gives a shared network clock and fixed tick loop (`NetworkTime`, 30 ticks a second by default), prediction and correction for players (`RollbackSynchronizer`), interpolation (`TickInterpolator`), predicted one-off actions confirmed by the host (`RewindableAction`, good for attacks and dodges), predicted projectiles (`NetworkWeapon`), and `netfox.noray` for connecting players behind home routers without port forwarding.

- **Fits this game well:** server-authoritative by design ([netfox: Authoritative servers](https://raw.githubusercontent.com/foxssake/netfox/main/docs/netfox/concepts/authoritative-servers.md)); our movement doesn't use physics bodies, which is netfox's main limit.
- **Costs:** it's a whole way of writing game logic (`_rollback_tick` instead of `_process`), so `GridCharacter` and combat would be written for it. Its examples target Godot 4.1; it hasn't been checked against 4.7 here. It's a dependency in `addons/`, so it needs the owner's OK, like GodotSteam.
- Other options found: Godot Rollback Netcode (GGPO-style lockstep rollback, a poor fit for host-decides combat and enemy AI) and Delta Rollback (a 4.2-era fork).

**Recommendation: try netfox in a small spike** (one predicted player and a dodge in the Gym, two windows with the network simulator in `netfox.extras` adding lag) before committing. If it fights the project's structure, hand-write the same pieces: a fixed tick, an input buffer, snapshots with tick numbers, re-applying inputs, an interpolation buffer and a position history for rewinds. That's a few hundred lines and well documented by Gambetta's articles.

### Testing with lag

Two windows on one computer have no lag, which hides every problem above. Test with simulated delay and loss: netfox.extras has a network simulator, and on Windows a tool such as clumsy can add delay to UDP traffic. Suggested test points: 0, 80, 150 and 250 ms round trip, with 2% loss.

## Alternatives (not recommended now)

| Model | Why not |
|---|---|
| **Each player owns their own character** (current build, "distributed authority") | Simplest, zero lag for everyone, common in co-op. But every client is trusted, shared enemies and dodges get messy (whose screen wins?), and it's the opposite of the owner's rule. A reasonable fallback if prediction proves too costly: owners move themselves, the host checks speed and refuses impossible moves, and combat outcomes stay on the host. |
| **Deterministic lockstep / GGPO rollback** (fighting games) | Every game must run identically down to the bit, and a slow or lagging player stalls everyone; Fiedler warns against peer-to-peer lockstep entirely ([Fiedler](https://mas-bandwidth.com/choosing-the-right-network-model-for-your-multiplayer-game/)). Wrong fit for enemies, AI and loot. |

## Suggested order of work

1. ~~Move `GridCharacter` movement onto a fixed 30 Hz tick, drawn with interpolation.~~ Done with netfox (online only; offline it still steps every frame with the same `step()`).
2. ~~Inputs to the host, host moves everyone, owner predicts and corrects.~~ Done (netfox).
3. ~~Interpolation for other players.~~ Done (netfox's `TickInterpolator`; they're drawn from the host's latest state).
4. Host-side enemy position history (1 s) for rewinds.
5. Combat on top: attack and dodge inputs, the hit event, the effect table, the dodge rule.
6. Lag testing at 150–250 ms before tuning any combat timing.

## What's built (2026-12-12)

**netfox 1.49.12** (MIT) is in `addons/netfox`, `addons/netfox.internals` and `addons/netfox.extras`, enabled in Project Settings → Plugins, which adds its autoloads (`NetworkTime`, `NetworkRollback`, `NetworkEvents` and others). Settings are netfox's defaults: 30 ticks a second, 64 ticks (2 s) of history, each input sent 3 times, input to the host only, state sent as changes with a full state every 24 ticks. `NetworkEvents` starts netfox's clock when a game is hosted or joined.

**Movement.** `GridCharacter.step(delta, direction, running, wants_dodge)` is the one movement step. Offline, the character calls it every frame (`steps_itself`). In a game, `PlayerReplicator.make_networked()` gives every player's character, in every game, four netfox nodes:

| Node | What it is |
|---|---|
| `NetInput` | `PlayerNetInput`: steering, running, dodge for one tick. Owned by that player (multiplayer authority) |
| `NetMovement` | `RollbackMovementComponent`: `_rollback_tick()` calls `step()` with that tick's input |
| `NetSync` | netfox's `RollbackSynchronizer`. State: `position`, `facing`, `velocity`, `gait`, `gait_scale`, `Dodge:time_left`, `Dodge:cooldown_left`, `Dodge:direction`. Input: `NetInput`'s three |
| `NetInterpolator` | netfox's `TickInterpolator`: smooths `position` between ticks |

The host owns every character's state (authority 1) and steps it from the inputs it receives; a client steps its own character at once and replays from the host's state when it arrives; other players are drawn from the host's state. `step()` changes only state, never the sprite, so replays don't touch the animation. Characters must have the same node path everywhere, so the local player is renamed `Player<peer id>` in a game.

**Dodge roll** (`DodgeComponent`, Space): 80 px in 0.3 s, `is_invulnerable()` for the first 0.2 s, 0.4 s cooldown. Its timers are netfox state, so a roll is replayed with everything else. **The generous dodge rule comes from netfox:** a client's input reaches the host late, and the host replays from that tick, so a roll pressed before a hit counts, as long as the hit check asks `is_invulnerable()` inside a netfox tick. Rolls older than netfox's history (2 s) can't be replayed; the ~150 ms cap is still to be added when hits exist.

**Tested** with Godot 4.7 headless: a host and one or two clients through a UDP proxy adding 30 to 100 ms each way and 5 % loss. Walks, runs and rolls ended in the same place in every game; a client that moved itself 64 px on its own was put back by the host; leaving and joining again worked. Multiplayer.md has the details.

**Not yet:** attacks and hits (combat over the network), abilities as netfox `RewindableAction`s, enemies on netfox, compact input encoding (netfox schemas), server relay off.

## Owner's decisions (2026-12-12)

- **The generous dodge rule:** a dodge pressed before a hit counts, even if it reaches the host late (up to ~150 ms). See "Enemies hitting players, dodges and i-frames".
- **Rollback for abilities too**, not only movement: attacks, dodges, dashes and spells are predicted on the player's own screen and corrected by the host, with cooldowns, stamina and mana predicted alongside them.
- **Player counts:** plan for **5** with a player hosting; **up to 20** if the game gets hosted (dedicated) servers.
- **Duels** between players: wanted, but not required.
- **Netcode addon: netfox** (owner: "lets use netfox then, please set it up"). Installed 2026-12-12 with a dodge roll on Space to test it.

## netfox versus GD-Sync

Compared 2026-12-12 at the owner's request. They solve different problems: **netfox is netcode** (how combat stays responsive and fair under lag); **GD-Sync is an online service** (lobbies, a relay, accounts, cloud saves) with simple syncing on top.

| | netfox | GD-Sync |
|---|---|---|
| What it is | Free addons for Godot's own multiplayer (RPCs, ENet) ([README](https://raw.githubusercontent.com/foxssake/netfox/main/README.md)) | Paid cloud service plus addon; all traffic goes through GD-Sync's relay servers ([gd-sync.com](https://www.gd-sync.com), [store page](https://store.godotengine.org/asset/gd-sync/gd-sync-godot-multiplayer-plugin/)) |
| Licence and cost | MIT, free, no servers | BSD addon; free tier, then paid for data use and larger lobbies (a lobby's player limit is capped "to the maximum your plan allows", [MultiplayerClient.gd](https://github.com/GD-Sync/GD-Sync)). Prices aren't public on the pages checked |
| Prediction and correction (rollback) | Yes: `RollbackSynchronizer`, `RewindableAction` for attacks and dodges, `NetworkWeapon` for predicted projectiles | **No.** Only property sync with interpolation; no prediction, correction or rollback mentioned anywhere |
| Who decides | Built for host/server authority | No authority model: "Being the host does not do anything by itself"; you write host checks yourself |
| Networking API | Godot's own `@rpc` and `MultiplayerPeer`, so it works with ENet now and Steam's peer later | **Its own API** (`GDSync.call_func`, `sync_var`) instead of Godot's RPCs; `PlayerReplicator` and everything after it would be rewritten for it, and moving off it later means rewriting again |
| Dedicated servers (the 20-player case) | A headless Godot build runs as the host; netfox has visibility management to send each player only what's near them | No game servers: only its relay. The "host" is still a player's game |
| Lobbies, browser, no port forwarding | `netfox.noray` (NAT punch-through and relay you host yourself); Steam via GodotSteam for invites | Built in: lobbies, matchmaking, host migration, Steam "Join Friend", accounts, cloud saves, leaderboards |
| Godot version | Examples for 4.1; untested on 4.7 here | Listed for 4.5 / 4.6; untested on 4.7 here |
| Maturity | v1.49.x, docs site, active contributors | v1.0.2 of the current addon |

**Recommendation: netfox.** The owner's rules (host decides, client predicts, rollback for abilities, duels that feel fair) are exactly what netfox is for, and GD-Sync doesn't offer prediction or rollback at all, so combat would still need its own netcode on top. GD-Sync's strengths (lobbies, relay, friends, cloud saves) are what **Steam** already gives free once the game is on Steam (Multiplayer.md → "Later"), and they don't help a dedicated server for 20. Mixing the two isn't practical either: netfox rides on Godot's RPCs, and GD-Sync replaces them.

**When GD-Sync would make sense instead:** a game that isn't going on Steam, doesn't need predicted combat, and wants accounts and cloud saves without running anything.

**Duels with netfox:** they work with the same rules, with two cautions. The generous dodge rule and the attack rewind pull against each other between two players: keep both caps (150 ms and 200 ms) and, for duels, consider shrinking the dodge window to ~100 ms. And the host player always has zero lag, so serious duels are fairer on a dedicated server.

## Open questions for the owner

- Roll feel: 80 px in 0.3 s, hits miss for 0.2 s, 0.4 s cooldown. Fine to start?
- Rewind cap for attacks (~200 ms), interpolation delay (100 ms), tick rate (30 Hz): fine as starting values?
- Duels: same dodge window as co-op, or a tighter one?

## Sources

- Gabriel Gambetta, Fast-Paced Multiplayer: [Part I, client-server architecture](https://www.gabrielgambetta.com/client-server-game-architecture.html), [Part II, client-side prediction and server reconciliation](https://gabrielgambetta.com/client-side-prediction-server-reconciliation.html), [Part III, entity interpolation](https://gabrielgambetta.com/entity-interpolation.html), [Part IV, lag compensation](https://gabrielgambetta.com/lag-compensation.html)
- Valve: [Source Multiplayer Networking](https://developer.valvesoftware.com/wiki/Source_Multiplayer_Networking?uselang=zh), [Latency compensating methods](https://developer.valvesoftware.com/wiki/Latency_Compensating_Methods_in_Client/Server_In-game_Protocol_Design_and_Optimization)
- Glenn Fiedler: [Snapshot interpolation](https://gafferongames.com/post/snapshot_interpolation), [Choosing the right network model for your multiplayer game](https://mas-bandwidth.com/choosing-the-right-network-model-for-your-multiplayer-game/)
- [Wolfire: GDC session summary, Halo: Reach networking](https://wolfire-blog.appspot.com/2011/03/GDC-Session-Summary-Halo-networking)
- [Edgegap: Overwatch netcode deep dive](https://edgegap.com/blog/game-backend-deep-dive-overwatch-2016-netcode-architecture-rollback) (from the GDC 2017 talk ["Overwatch Gameplay Architecture and Netcode"](https://www.gdcvault.com/play/1024001/contactUs))
- [Daniel Jiménez Morales: The art of hit registration](https://danieljimenezmorales.github.io/2023-10-29-the-art-of-hit-registration)
- [Ubisoft: Input delay in For Honor](https://www.ubisoft.com/en-us/game/for-honor/news-updates/4qgcoZf3m61lpWD8GlN4JO/input-delay-in-for-honor)
- [HostedGG: Mistfall Hunter hit registration, missing damage and cancelled dodges](https://hostedgg.com/wiki/mistfall-hunter/hit-registration)
- Godot: [High-level multiplayer](https://github.com/godotengine/godot-docs/blob/master/tutorials/networking/high_level_multiplayer.rst), [MultiplayerSynchronizer](https://raw.githubusercontent.com/godotengine/godot/master/modules/multiplayer/doc_classes/MultiplayerSynchronizer.xml), [SceneReplicationConfig](https://raw.githubusercontent.com/godotengine/godot/master/modules/multiplayer/doc_classes/SceneReplicationConfig.xml), [SceneMultiplayer](https://raw.githubusercontent.com/godotengine/godot/master/modules/multiplayer/doc_classes/SceneMultiplayer.xml)
- GD-Sync: [store page](https://store.godotengine.org/asset/gd-sync/gd-sync-godot-multiplayer-plugin/), [website](https://www.gd-sync.com), [Asset Library](https://godotengine.org/asset-library/asset/2347), [repository](https://github.com/GD-Sync/GD-Sync)
- netfox: [repository](https://github.com/foxssake/netfox), [README](https://raw.githubusercontent.com/foxssake/netfox/main/README.md), [Authoritative servers](https://raw.githubusercontent.com/foxssake/netfox/main/docs/netfox/concepts/authoritative-servers.md), [Rollback caveats](https://raw.githubusercontent.com/foxssake/netfox/main/docs/netfox/tutorials/rollback-caveats.md), [RewindableAction](https://raw.githubusercontent.com/foxssake/netfox/main/docs/netfox/nodes/rewindable-action.md), [NetworkWeapon](https://raw.githubusercontent.com/foxssake/netfox/main/docs/netfox.extras/guides/network-weapon.md)
