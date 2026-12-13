class_name WorldReplicator
extends Node
## Makes the host's world everyone's, while a NetworkSession is in a game:
## doors and gates, items on the ground and NPCs.
##
## The host decides; the other games show what it decided. Every entity under
## world_root is found by its node path from there, which is the same in every
## game (the level builds it the same way), so messages name entities by that
## path. Anything from the network is checked on arrival: a path must name an
## entity of the right kind, and a request must come from a player whose
## character is close enough to it (MAX_REACH).
##
## - Doors and gates (Door): on a client, using one only asks the host
##   (InteractableComponent.is_remote). The host uses it for that player's
##   character (a gate swings away from them) and tells everyone it's opening
##   or closing, and to which side; the host's own use is told the same way.
## - Items on the ground (ItemPickup): on a client, picking one up asks the
##   host, once the bag has room (a full bag shakes the item right away). The
##   first player to ask gets it: the host tells everyone who took it, their
##   game puts it in their bag, and every other game shows it flying to them.
##   A player asks for one item at a time. Bags stay with each player.
## - NPCs (Npc): each player has their own conversation on their own screen,
##   but the host decides which way an NPC faces (toward whoever talked to it
##   last, Npc.is_remote on clients) and when its umbrella comes out
##   (HeldUmbrella.is_remote).
## - A player who joins gets the whole world state: every door, the items
##   already taken and every NPC's facing and umbrella.
##
## TODO: only entities that exist when the level is ready are known: items
## dropped or NPCs spawned later need a message that makes them on every
## game. A client that played offline before joining keeps what it picked up
## then, and items it took are gone from its world.
## Must be at the same node path in every game, since RPCs find their node by
## path. Documentation/Multiplayer.md.

## World message keys.
const DOORS: String = "doors"
const TAKEN: String = "taken"
const NPCS: String = "npcs"
## How far a player's feet may be from what they use, in pixels: the
## Interactor's reach (20) plus slack for their character lagging behind on
## the host.
const MAX_REACH: float = 48.0
## Seconds to wait for the host's answer to a pickup before asking again is
## allowed.
const PICKUP_TIMEOUT: float = 2.0

@export var session: NetworkSession
## Gives the character of the player who sent a request.
@export var players: PlayerReplicator
## The level's world: doors, items and NPCs are found under it.
@export var world_root: Node
## This game's player: the one who puts items in their bag here.
@export var local_player: GridCharacter

## Path from world_root -> Door, ItemPickup or Npc.
var _entities: Dictionary[String, Node] = {}
## Host only: paths of the items that were taken.
var _taken: Dictionary[String, bool] = {}
## The item this player asked the host for, and seconds left to wait.
var _pending_pickup: String = ""
var _pending_left: float = 0.0


## Returns true if a value from the network is a world message from
## _make_world(); the entries are checked one by one as they're used.
static func _is_world(value: Variant) -> bool:
	return (
			value is Dictionary and value.get(DOORS) is Dictionary
			and value.get(TAKEN) is Array and value.get(NPCS) is Dictionary
	)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if session == null or players == null or world_root == null or local_player == null:
		push_warning("WorldReplicator: session, players, world_root or local_player isn't "
				+ "set, doing nothing.")
		return
	session.state_changed.connect(_on_session_state_changed)
	session.peer_joined.connect(_on_session_peer_joined)
	# After the level has placed its doors (and NPCs without data have gone).
	_collect.call_deferred()


func _process(delta: float) -> void:
	_pending_left -= delta
	if _pending_left <= 0.0:
		_pending_pickup = ""
		set_process(false)


## Finds every door, item and NPC under world_root and listens to them.
func _collect() -> void:
	for node: Node in world_root.find_children("*", "", true, false):
		if node.is_queued_for_deletion():
			continue
		var key := String(world_root.get_path_to(node))
		if node is Door:
			var door := node as Door
			door.interactable.interact_requested.connect(_on_door_requested.bind(key))
			door.openable.opening_started.connect(_on_door_moved.bind(key))
			door.openable.closing_started.connect(_on_door_moved.bind(key))
		elif node is ItemPickup:
			var pickup := node as ItemPickup
			pickup.interactable.interact_requested.connect(_on_pickup_requested.bind(key))
			pickup.collectible.collected.connect(_on_pickup_collected.bind(key))
		elif node is Npc:
			var npc := node as Npc
			npc.talked_to.connect(_on_npc_talked_to.bind(key))
			npc.turned.connect(_on_npc_turned.bind(key))
			if npc.umbrella != null:
				npc.umbrella.out_changed.connect(_on_umbrella_out_changed.bind(key))
		else:
			continue
		_entities[key] = node
	_set_remote(session.get_state() == NetworkSession.State.JOINED)


func _is_hosting() -> bool:
	return session.get_state() == NetworkSession.State.HOSTING


func _is_client() -> bool:
	return session.get_state() == NetworkSession.State.JOINED


## Returns the entity at a path if it's still there and of the given kind,
## else null.
func _find(key: Variant, kind: Variant) -> Node:
	if not key is String:
		return null
	var node: Variant = _entities.get(key, null)
	if not is_instance_valid(node) or (node as Node).is_queued_for_deletion():
		return null
	return node if is_instance_of(node, kind) else null


## Host only: returns the character of the player who sent the request being
## handled if their feet are within MAX_REACH of an interactable's area, else
## null.
func _find_requester(interactable: InteractableComponent) -> GridCharacter:
	if not multiplayer.is_server():
		return null
	var puppet := players.get_puppet(multiplayer.get_remote_sender_id())
	if puppet == null:
		return null
	var distance := ShapeUtils.distance_to_rect(
			puppet.get_global_feet_position(), interactable.get_global_area())
	return puppet if distance <= MAX_REACH else null


## Hands the world's shared parts to the host (on a client), or takes them
## back.
func _set_remote(is_remote: bool) -> void:
	for key: String in _entities.keys():
		var node: Variant = _entities[key]
		if not is_instance_valid(node):
			# An item that was picked up.
			_entities.erase(key)
			continue
		if node is Door:
			(node as Door).interactable.is_remote = is_remote
		elif node is ItemPickup:
			(node as ItemPickup).interactable.is_remote = is_remote
		elif node is Npc:
			var npc := node as Npc
			npc.is_remote = is_remote
			if npc.umbrella != null:
				npc.umbrella.is_remote = is_remote


## Returns the whole world state, for a player who joins.
func _make_world() -> Dictionary:
	var doors := {}
	var npcs := {}
	for key: String in _entities:
		var node: Variant = _entities[key]
		if not is_instance_valid(node):
			continue
		if node is Door:
			var door := node as Door
			doors[key] = [door.openable.is_open, door.get_swing()]
		elif node is Npc:
			var npc := node as Npc
			var is_out: bool = npc.umbrella != null and npc.umbrella.is_out()
			npcs[key] = [String(npc.facing), is_out]
	return {DOORS: doors, TAKEN: _taken.keys(), NPCS: npcs}


func _apply_world(world: Dictionary) -> void:
	var doors: Dictionary = world[DOORS]
	for key: Variant in doors:
		var state: Variant = doors[key]
		var door := _find(key, Door) as Door
		if (
				door != null and state is Array and state.size() == 2
				and state[0] is bool and state[1] is int
		):
			door.set_open(state[0], state[1], true)
	for key: Variant in world[TAKEN]:
		var pickup := _find(key, ItemPickup) as ItemPickup
		if pickup != null:
			pickup.queue_free()
	var npcs: Dictionary = world[NPCS]
	for key: Variant in npcs:
		var npc := _find(key, Npc) as Npc
		var state: Variant = npcs[key]
		if npc == null or not (state is Array and state.size() == 2):
			continue
		if state[0] is String:
			npc.turn_to(StringName(state[0]))
		if state[1] is bool and npc.umbrella != null:
			npc.umbrella.set_out(state[1], true)


## Host only: a client asks to use a door or gate.
@rpc("any_peer", "call_remote", "reliable")
func _request_door(key: String) -> void:
	var door := _find(key, Door) as Door
	if door == null:
		return
	var requester := _find_requester(door.interactable)
	if requester != null:
		# Not remote on the host: it opens or closes, and _on_door_moved tells
		# everyone.
		door.interactable.interact(requester)


## From the host: a door or gate starts opening (swinging to swing) or
## closing.
@rpc("authority", "call_remote", "reliable")
func _receive_door(key: String, is_open: bool, swing: int) -> void:
	var door := _find(key, Door) as Door
	if door != null and _is_client():
		door.set_open(is_open, swing)


## Host only: a client asks to pick up an item. The first to ask gets it.
@rpc("any_peer", "call_remote", "reliable")
func _request_pickup(key: String) -> void:
	var pickup := _find(key, ItemPickup) as ItemPickup
	var peer_id := multiplayer.get_remote_sender_id()
	var requester: GridCharacter = null
	if pickup != null and not _taken.has(key) and pickup.interactable.is_enabled:
		requester = _find_requester(pickup.interactable)
	if requester == null:
		_refuse_pickup.rpc_id(peer_id, key)
		return
	_taken[key] = true
	pickup.play_taken(requester)
	_receive_pickup_taken.rpc(key, peer_id)


## From the host: someone else got the item first (or it's gone).
@rpc("authority", "call_remote", "reliable")
func _refuse_pickup(key: String) -> void:
	if key == _pending_pickup:
		_pending_pickup = ""


## From the host: a player (peer_id) took an item. Into this player's bag if
## it's theirs; otherwise it flies to that player's character.
@rpc("authority", "call_remote", "reliable")
func _receive_pickup_taken(key: String, peer_id: int) -> void:
	if key == _pending_pickup:
		_pending_pickup = ""
	var pickup := _find(key, ItemPickup) as ItemPickup
	if pickup == null or not _is_client():
		return
	if peer_id != multiplayer.get_unique_id():
		pickup.play_taken(players.get_puppet(peer_id))
	elif not pickup.collectible.collect(local_player):
		# The bag filled up while waiting for the host.
		# TODO: hand the item back to the host to put down again.
		push_warning("WorldReplicator: no room for %s, it's lost." % key)
		# Gone from the ground here too, as it is in every other game.
		pickup.play_taken(null)


## Host only: a client asks an NPC to face them (they started talking to it).
@rpc("any_peer", "call_remote", "reliable")
func _request_npc_face(key: String) -> void:
	var npc := _find(key, Npc) as Npc
	if npc == null:
		return
	var requester := _find_requester(npc.interactable)
	if requester != null:
		# Emits turned if it turns, which tells everyone.
		npc.face_toward(requester.get_feet_position())


## From the host: an NPC turned.
@rpc("authority", "call_remote", "reliable")
func _receive_npc_facing(key: String, facing: String) -> void:
	var npc := _find(key, Npc) as Npc
	if npc != null and _is_client():
		npc.turn_to(StringName(facing))


## From the host: an NPC's umbrella starts coming out or going away.
@rpc("authority", "call_remote", "reliable")
func _receive_umbrella(key: String, is_out: bool) -> void:
	var npc := _find(key, Npc) as Npc
	if npc != null and npc.umbrella != null and _is_client():
		npc.umbrella.set_out(is_out)


## From the host, to a player who just joined: the whole world state.
@rpc("authority", "call_remote", "reliable")
func _receive_world(world: Dictionary) -> void:
	if _is_client() and _is_world(world):
		_apply_world(world)


func _on_session_state_changed(state: NetworkSession.State) -> void:
	_set_remote(state == NetworkSession.State.JOINED)
	if state == NetworkSession.State.OFFLINE:
		_taken.clear()
		_pending_pickup = ""


func _on_session_peer_joined(peer_id: int) -> void:
	if _is_hosting():
		_receive_world.rpc_id(peer_id, _make_world())


func _on_door_requested(actor: GridCharacter, key: String) -> void:
	if actor == local_player and _is_client():
		_request_door.rpc_id(1, key)


func _on_door_moved(key: String) -> void:
	var door := _find(key, Door) as Door
	if door != null and _is_hosting():
		_receive_door.rpc(key, door.openable.is_open, door.get_swing())


## A client's player wants an item: ask the host if the bag has room.
func _on_pickup_requested(actor: GridCharacter, key: String) -> void:
	var pickup := _find(key, ItemPickup) as ItemPickup
	if actor != local_player or pickup == null or not _is_client():
		return
	if not _pending_pickup.is_empty():
		return
	var inventory := InventoryComponent.find_on(local_player)
	if inventory == null or not inventory.has_space():
		pickup.show_full()
		return
	_pending_pickup = key
	_pending_left = PICKUP_TIMEOUT
	set_process(true)
	_request_pickup.rpc_id(1, key)


## The host's player took an item: tell everyone.
func _on_pickup_collected(_actor: GridCharacter, key: String) -> void:
	if _is_hosting():
		_taken[key] = true
		_receive_pickup_taken.rpc(key, multiplayer.get_unique_id())


func _on_npc_talked_to(listener: GridCharacter, key: String) -> void:
	if listener == local_player and _is_client():
		_request_npc_face.rpc_id(1, key)


func _on_npc_turned(new_facing: StringName, key: String) -> void:
	if _is_hosting():
		_receive_npc_facing.rpc(key, String(new_facing))


func _on_umbrella_out_changed(is_now_out: bool, key: String) -> void:
	if _is_hosting():
		_receive_umbrella.rpc(key, is_now_out)
