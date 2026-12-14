# Multiplayer

Networked play: one player **hosts** a game and others **join** it (host/client, the host is also a player). First version built 2026-12-12: two or more copies of the game connect over the local network or the internet, every player sees the others walk, run, jump and wear their gear in the Gym, and the host runs the shared world (time of day, weather, doors, items on the ground, NPCs).

The long-term goal (owner, 2026-12-12): invite friends, browse public games, password-protected games, and Steam. What exists now and what's planned is listed below; nothing here is faked. The plan for networked movement and combat is in [Netcode.md](Netcode.md).

## The rule: the host decides (owner, 2026-12-12)

Standing direction for all network code:

- **Game logic and the state behind it live on the server (the host).** Clients send what they want to do (use a door, pick up an item, change the weather) and the host checks it, decides, and tells everyone the result. A client never changes shared state on its own say-so.
- **Things that must feel smooth are predicted on the client and confirmed by the host.** The client shows the likely result at once (its own walk, another player walking at their speed between updates, the clock ticking on); the host's answer confirms it or corrects it.

Where things stand against the rule:

| Thing | Who decides now | Clients |
|---|---|---|
| Time of day, weather | Host | The clock runs on (predicted) and is corrected by the host's time; the weather follows the host's |
| Doors and gates | Host | Ask the host to open or close; show its answer |
| Items on the ground | Host (who gets each item) | Ask for it; only the player the host picked puts it in their bag |
| NPCs (facing, umbrella) | Host | Each player's conversation stays on their own screen |
| A player's own movement, dodge rolls | Host (netfox rollback, 2026-12-12) | Each player's game sends only their input; the host moves everyone on fixed ticks. Their own game moves them at once (predicted) and replays from the host's state when it arrives |
| Other players on screen | Host | Drawn from the host's state, smoothed between ticks |
| Actions played (jump, crouch…), weapons out | Each player (only shown) | Passed on as they are; they never move anyone |
| Bags, equipment, quests | Each player | Not shared yet |

## How to play it

1. **Esc → Multiplayer** opens the multiplayer box (in the pause menu).
2. **Host:** pick a port (default 24565) and, if you like, a password, then press **Host**. The status line says "Hosting on port … Players: n".
3. **Join:** type the host's address and port (and the password if it has one), then press **Join**. Games hosted on your own network also appear under **Games on your network**: click one to fill in its address, double-click to join.
4. **Leave** goes back to single player. If the host leaves, the game ends for everyone ("The game ended or the connection was lost").

The game doesn't stop while the pause menu is open in a networked game: other players keep moving behind it. The address and port are remembered between runs (`user://settings.cfg`); the password isn't.

## Testing on one computer (two windows)

1. In the editor: **Debug → Customize Run Instances…**, tick **Enable Multiple Instances** and set the count to **2** (more for more players). Press Play: two game windows open.
2. In the first window: Esc → Multiplayer → **Host**.
3. In the second: Esc → Multiplayer, address **127.0.0.1**, the same port → **Join**.
4. Walk around and roll (Space) in either window; the other window shows that character.

Only one copy of the game on a computer can listen for LAN games, so the second window may say "Can't look for games here". Typing 127.0.0.1 always works.

## Playing over the internet

Joining by address uses a direct connection (ENet over **UDP**), so the host's computer must be reachable from the internet:

1. **Windows firewall:** the first time a copy of the game hosts, Windows asks whether to allow it on networks; allow it (private, and public if your network is marked public). Running from the editor, the program is the Godot editor.
2. **Port forwarding on the host's router:** forward **UDP** port 24565 (or the port you host on) to the host computer's local IP address (`ipconfig` → IPv4 Address, e.g. 192.168.1.20). The router's admin page is usually at 192.168.0.1 or 192.168.1.1, under "Port forwarding", "Virtual server" or "NAT". Giving the host computer a fixed local IP (a DHCP reservation) keeps the rule working.
3. **The address to give friends** is the host's *public* IP: search "what is my IP" on the host computer. It can change from time to time on home internet.
4. Friends type that address and the port, and press Join.

When it can't work: some internet providers put homes behind shared addresses (CGNAT; the router's WAN address differs from "what is my IP", or starts with 100.64–100.127), and many mobile hotspots do too. Port forwarding can't fix that; a relay is needed, which is what Steam networking will give (below). A VPN that puts the players on one virtual network (Tailscale, ZeroTier, Radmin VPN) also works for testing: join the host's VPN address.

## How it's built

All in `scripts/network/` (Claude's working choice, 2026-12-12: confirm or move), plus one component, one scene and the menu.

| Piece | Script / scene | What it does |
|---|---|---|
| `NetworkSession` | `scripts/network/network_session.gd` | Node (the Gym's `Network`). `host(port, password)`, `join(address, port, password)`, `leave()`; state `OFFLINE` / `HOSTING` / `JOINING` / `JOINED`; signals `state_changed`, `failed(reason)` (a localization key), `peer_joined`, `peer_left`. Checks the version and password when someone joins (below). Gives up joining after 10 s |
| `NetworkTransport` | `scripts/network/network_transport.gd` | Base class: makes the `MultiplayerPeer` to host or join with. **The Steam seam**: a `SteamTransport` would be a subclass, and nothing above it changes |
| `EnetTransport` | `scripts/network/enet_transport.gd` | The transport used now: ENet, direct UDP to an address and port |
| `PlayerReplicator` | `scripts/network/player_replicator.gd` | Node (`Network/Replicator`). Adds a puppet for each other player under the map and frees it when they leave (`puppet_added`, `puppet_removed`, `get_puppet(peer_id)`). In a game, gives every player's character (its own included) the netfox nodes that move it (`make_networked()`, below), renames the local player `Player<peer id>` to match its puppets elsewhere, and starts puppets and a joining player on `spawn_cell` (the Gym's player start). Sends this player's pose (action, weapons) and look reliably when they change. Keeps netfox's autoloads running behind the pause menu |
| `RemoteCharacterComponent` | `scripts/components/network/remote_character_component.gd` | Component on a puppet: shows the action the player plays and takes weapons out, as reported. Movement isn't its job any more (netfox's) |
| `PlayerNetInput` | `scripts/components/network/player_net_input.gd` | A player's input for one netfox tick: steering, running, dodge. Owned by that player (multiplayer authority); gathered from the character's `move_direction`, `is_running` and its dodge's request; nothing while paused or in an action |
| `RollbackMovementComponent` | `scripts/components/network/rollback_movement_component.gd` | Steps the character on netfox's ticks from its `PlayerNetInput` (`_rollback_tick()` → `GridCharacter.step()`), and works out the cell and elevation each frame from the smoothed position |
| `SkyReplicator` | `scripts/network/sky_replicator.gd` | Node (`Network/Sky`). Sends the host's time, clock speed and weather 10 times a second (and reliably when the weather changes or someone joins). `request_time()`, `request_speed()`, `request_weather()` change the sky: at once here, and through the host on a client. The Gym's N , . J keys use them |
| `WorldReplicator` | `scripts/network/world_replicator.gd` | Node (`Network/World`). Doors and gates, items on the ground and NPCs under the map, named by their node path from the map. Sends a player who joins the whole world state |
| `CombatReplicator` | `scripts/network/combat_replicator.gd` | Node (`Network/Combat`). Target locks and auto attacks (Combat.md → "Over the network"): a client's right-click asks the host, which checks it on its copy of that player and tells everyone the lock; the host runs every player's attacks and sends each one as an event (attacker, target path, damage, health left). Clients send their base Dexterity. A player who joins gets every lock and target's health |
| Remote player | `scenes/characters/remote_player.tscn` | The puppet: a `GridCharacter` with sprite, elevation, shadow, dust, `DodgeComponent`, `EquipmentComponent`, `StatsComponent` (only its Dexterity is set, from the player's game), `AutoAttackComponent`, `EquipmentLook` and `RemoteCharacterComponent`. No inventory or interaction |
| `ServerList` | `scripts/network/server_list.gd` | Base class for a list of games to join (`start()`, `stop()`, `get_servers()`, signal `changed`). **The server-browser seam**: a master-server list or Steam lobby list would be a subclass |
| `LanServerList` | `scripts/network/lan_server_list.gd` | Lists games on the local network by listening for `LanBeacon` broadcasts (UDP port 24566); forgets a game 3.5 s after its last one |
| `LanBeacon` | `scripts/network/lan_beacon.gd` | While hosting, broadcasts the game (port, password or not, players, version) once a second |
| `ServerInfo` | `scripts/network/server_info.gd` | One game in a list: address, port, has_password, player_count, max_players, version |
| `MultiplayerPanel` | `scenes/ui/multiplayer_panel.tscn`, `scripts/ui/multiplayer_panel.gd` | The box in the pause menu (fixed 440×460, never resizes). Text in `data/localization/ui.csv` (`ui.multiplayer.*`, `ui.network.error.*`) |

Small additions elsewhere: `GridCharacter.step()`, `steps_itself`, `gait` and `refresh_ground()` (movement that netfox can step and replay, CharacterController.md), `EquipmentLook.set_armed()` and `get_appearance()`, `CharacterAppearance.to_dictionary()` / `set_from_dictionary()`, `ItemData.load_by_id()`, the pause menu's Multiplayer button (and keys reaching text fields while it's open). For the shared world: `InteractableComponent.is_shared` / `is_remote` / `interact_requested` (on a client, using a shared thing only asks), `Door.set_open()` / `get_swing()`, `ItemPickup.play_taken()` / `show_full()`, `Npc.is_remote` / `talked_to` / `turned` / `turn_to()`, `HeldUmbrella.is_remote` / `out_changed` / `set_out()`, `WeatherCycle.is_remote`, and `DayNightCycle.speed` now emits `changed`.

### What's sent

- **Input** (netfox, `PlayerNetInput`): steering, running, dodge. From each client to the host, 30 times a second, with the last 3 ticks repeated in case one is lost.
- **State** (netfox, from the host): each character's position, facing, velocity, gait and its dodge's timers, 30 times a second (only what changed, with a full state every 24 ticks).
- **Pose** (`RemoteCharacterComponent.capture()`): the action playing and weapons out or not. Reliable, when it changes and to each player who joins.
- **Look** (`PlayerReplicator._make_look()`): appearance option ids, worn item ids by slot, hidden slots. Sent when it changes and to each player who joins.
- **Sky** (`SkyReplicator`): time, clock speed, weather id, held or not. 10 a second from the host.
- **World** (`WorldReplicator`): door opening or closing (path, open, swing side), item taken (path, by whom), NPC turned (path, facing), umbrella out or away (path). Reliable, once, from the host. A player who joins gets all of it at once.
- **Combat** (`CombatReplicator`): a player locked onto a target or unlocked (peer id, target path), an auto attack landed (peer id, target path, damage, health left). Reliable, once, from the host. A player who joins gets every lock and every target's health. Protocol version 4.
- **Requests** from clients to the host: lock onto a target or unlock (target path), their base Dexterity, use a door, pick up an item, talk to an NPC (turn it), change the time, speed or weather. Scrubbing the clock asks every frame, so a client sends only its latest time, at most 10 times a second.

**Players' movement** (netfox 1.49, `addons/netfox*`, built 2026-12-12; design in [Netcode.md](Netcode.md)). Every player's character, in every game, gets four netfox nodes from `PlayerReplicator.make_networked()`: `NetInput` (`PlayerNetInput`, owned by that player), `NetMovement` (`RollbackMovementComponent`), `NetSync` (netfox's `RollbackSynchronizer`: state position, facing, velocity, gait, gait_scale, `Dodge` time_left / cooldown_left / direction; input `NetInput`'s three) and `NetInterpolator` (netfox's `TickInterpolator`, position). netfox ticks 30 times a second from `NetworkTime`, started and stopped by `NetworkEvents` when a game starts and ends (and by `PlayerReplicator` when this game leaves). On each tick:

- each player's game reads its own input and steps its own character at once (prediction);
- the host steps every character from the inputs it has, and sends the state;
- when the host's state for an old tick reaches a client, netfox puts its character back to that state and replays the ticks since with the inputs it kept (reconciliation). When a client's input reaches the host late, the host replays from that tick too: that's how a dodge pressed in time counts even when it arrives late (the generous dodge rule, Netcode.md);
- other players' characters are drawn from the host's latest state, smoothed between ticks.

netfox finds nodes by their path, so a character must have the same path in every game: the local player is renamed `Player<peer id>` (its puppets elsewhere have that name) while in a game, and back to `Player` after. Puppets, and a player who joins, start on the map's player start until the host's state arrives; a player who joins a game is moved there.

Tested 2026-12-12 with Godot 4.7 headless, a host and one or two clients through a proxy that delays every packet (60 to 200 ms round trip) and drops 5 %: walking, running and rolls ended at the same place in every game; a client that moved its own character by 64 px on its own was put back by the host within a tick; leaving and joining again worked. With packet loss a client was once 4 px (one tick of walking) away from where it thought it was; the host's place stands.

Known gaps: doors and gates that push a character (`GymMap` calls `nudge()`) do it outside netfox's ticks, so a pushed client may see a small correction. Actions (jump, crouch…) are only shown: in an action the player's game sends no steering, so the character stands still everywhere.

**The world.** On a client, using a door or picking up an item only asks the host (`InteractableComponent.is_remote`). The host checks the player's character is within 48 px of it, then acts as if that character had used it (a gate swings away from them) and tells everyone. An item goes to the first player to ask: their game puts it in their bag, and everyone else sees it fly to them. A client asks only when its bag has room (a full bag shakes the item at once) and for one item at a time. Talking to an NPC stays on each player's own screen; the host turns the NPC to face whoever talked to it last and decides when its umbrella comes out, and every game shows the same. The weather never changes by itself on a client (`WeatherCycle.is_remote`); the clock keeps running at the host's speed and is moved to the host's time when it drifts.

Clients' looks and poses still pass through the host unchecked (Godot's server relay), and players walk through each other.

### Joining, the version and the password

Godot's `SceneMultiplayer` authentication: when a player connects, they send the game's `PROTOCOL_VERSION` and a SHA-256 hash of the password they typed; the host answers accepted, wrong password or wrong version, and only an accepted player becomes a peer (gets a puppet, can send RPCs). A refused player sees "Wrong password." or "That game runs another version of the game." **Bump `NetworkSession.PROTOCOL_VERSION`** whenever what's sent over the network changes.

ENet isn't encrypted. The hash keeps the password itself off the network, but someone watching the traffic could replay it. Fine for friends' games; revisit with Steam (which encrypts) or DTLS.

### Rules for network code

- **Anything that arrives from the network is untrusted.** Check its type and range before use (`RemoteCharacterComponent.is_pose()`, `PlayerNetInput.is_valid_direction()`, `ServerInfo.from_dictionary()`), never decode objects (`bytes_to_var()` / `get_var()` without objects, Godot's default), and look ids up in a fixed place (`ItemData.load_by_id()` only loads `data/items/<id>.tres`).
- **The host decides shared things** (the rule above). A client's message either changes only the sender's own things (their puppet) or asks the host, which checks it (is the thing there, is their character close enough, is the value in range) before acting. Messages that change shared state are only accepted from the host (`@rpc("authority", ...)`). The sender is `multiplayer.get_remote_sender_id()`, set by Godot, not read from the message.
- **Name world things by their node path from the level's map**, the same in every game, and look the path up in a list of known entities; never `get_node()` a path from the network.
- **RPC nodes must be at the same path in every game** (`/root/Gym/Network/Replicator`, `Network/Sky`, `Network/World`), and so must every node netfox syncs (`Map/Player<peer id>` and its `NetInput`, `Dodge`).
- **Anything that changes during play and matters to more than one game goes in a netfox tick** (`_rollback_tick()`), reading only saved state and input, so the host and every client get the same result when ticks are replayed.
- Network nodes keep running while the game is paused (`PROCESS_MODE_ALWAYS`).

## Later (not built)

| Wanted | What it needs | Seam |
|---|---|---|
| Steam: invite friends, join through the friends list, no port forwarding | A Steam app id and the GodotSteam extension (a GDExtension; ask before adding it). Steam's networking relays traffic, so it works behind CGNAT | `SteamTransport extends NetworkTransport` (create a lobby to host, join by lobby id); `SteamLobbyList extends ServerList` |
| A public server browser | A master server that hosts register with and players ask for the list (our own small web service, or Steam's lobby search). There is none yet, so there's no public list | `MasterServerList extends ServerList`; the host side next to `LanBeacon` |
| Player names over heads, a chat | A name setting and a label component | Add to the look message |
| Combat over the network | Netcode.md (hits, dodges, spells, effects as events) | New replicators beside these |
| Items dropped and NPCs spawned during play | A message (or `MultiplayerSpawner`) that makes them on every game at the same path | `WorldReplicator` |
| Server relay off (clients only talk to the host) | The host telling clients who's in the game and passing looks on | `NetworkSession`, `PlayerReplicator` |
| Dedicated servers (a host that isn't a player) | A headless build | `NetworkSession` already separates hosting from the player |

## Open questions

- The default port (24565) and the player limit (8, `MAX_CLIENTS` 7 + host) are placeholders (TODO).
- Whether multiplayer stays in the pause menu or moves to a main menu (there isn't one yet); `MultiplayerPanel` works in either.
- Changing the time and weather is allowed from any player for now (they're Gym debug keys). A real game would let only the host, or no one (TODO).
- A client that played offline before joining keeps the items it picked up then, and those items are gone from its world even though the host still has them.
- Whether to make `NetworkSession` an autoload once there's more than one level, so a game survives changing scenes. It's a node in the Gym for now (no `project.godot` change).
