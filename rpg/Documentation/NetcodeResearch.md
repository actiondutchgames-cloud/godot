# Netcode research

Background research behind Netcode.md: what the build got wrong before netfox, alternatives, netfox versus GD-Sync, and sources. Moved out of Netcode.md (2026-12-14) because day-to-day network code only needs the rules there.

## What contradicted the build before netfox

Items 1 to 3 were fixed by moving movement onto netfox ("What's built" below); 4 is still open. What the code did before:

1. **Each player sends their own position, and everyone believes it** (`PlayerReplicator` sends this player's pose; the host relays it). That's *client authority* for movement. It's fine for walking around the Gym, but once combat exists the host must know where everyone is from its own simulation, or a dodge, a knockback or a speed hack can't be checked. **Change:** clients send *inputs* (move direction, run, attack, dodge, cast, each stamped with a tick number); the host moves every character and sends the results back. See "Player movement" below.
2. **Movement runs in `_process` with the frame's delta.** Prediction and correction need every game to step a character the same way, so movement has to run on a **fixed tick** (for example 30 times a second) with a fixed delta, separate from the frame rate. Drawing can still be smooth by interpolating between ticks. The good news: `GridCharacter` moves with its own grid collision, not Godot physics, so it can be re-run several times in one frame for corrections. Godot's physics bodies can't be stepped by hand, which is the main limit of rollback addons in Godot ([netfox: Rollback caveats](https://raw.githubusercontent.com/foxssake/netfox/main/docs/netfox/tutorials/rollback-caveats.md)).
3. **Remote players ease toward the latest pose and jump if more than 96 px away** (`RemoteCharacterComponent`). That works, but it moves at whatever pace packets arrive, so jitter shows. **Change:** keep a short buffer of timed snapshots and draw other players about 100 ms in the past, interpolating between two known snapshots. See "Other players".
4. **Clients' messages are relayed through the host to other clients** (Godot's `server_relay`). Under server authority clients only talk to the host, and the host sends everyone the state. Turning relay off also stops one client sending RPCs to another.

Nothing found argues against the owner's rules for this game. The one serious alternative, letting each player own their own character ("distributed authority"), is what many co-op games ship with because it's simple and hides lag completely, but it trusts every client and makes combat between players and shared enemies hard to keep fair ([Fiedler: Choosing the right network model](https://mas-bandwidth.com/choosing-the-right-network-model-for-your-multiplayer-game/)). It's noted in "Alternatives" in case the work proves too heavy.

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

