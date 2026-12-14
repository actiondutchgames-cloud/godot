class_name PlayerReplicator
extends Node
## Shows every player's character in every game, while a NetworkSession is in
## a game, and keeps their movement in step with netfox.
##
## - Each other player gets a puppet (puppet_scene, a GridCharacter with a
##   RemoteCharacterComponent) under puppet_parent, made when they join and
##   freed when they leave. puppet_added lets the level hook it up to its map
##   (ground height, grid size).
## - Movement is netfox rollback (Documentation/Netcode.md). Every player's
##   character, the local one included, gets the same netfox nodes in every
##   game (make_networked()): its input (PlayerNetInput, owned by that
##   player), a RollbackMovementComponent that steps it on netfox's ticks, a
##   RollbackSynchronizer and a TickInterpolator. The host owns every
##   character's state and steps it from the inputs it receives; each player's
##   own game steps its character at once (prediction) and replays from the
##   host's state when that arrives. netfox finds nodes by path, so the local
##   player is renamed to match its puppets elsewhere (CHARACTER_NAME) while
##   in a game, and puppets and a joining player start at spawn_cell.
## - What's only shown, not simulated, goes as a small pose
##   (RemoteCharacterComponent): the action playing (a jump, a crouch) and
##   whether the weapons are out. Sent reliably when it changes, and to each
##   player who joins.
## - The local player's look (appearance and what they wear) goes reliably
##   when it changes, and to each player who joins.
## - Poses and looks are only looks, so the host relays them unchecked
##   (SceneMultiplayer's server relay); each game checks them on arrival.
##
## Must be at the same node path in every game, since RPCs find their node by
## path. Documentation/Multiplayer.md.

## Emitted when another player's puppet is added to puppet_parent, or about
## to be freed.
signal puppet_added(puppet: GridCharacter)
signal puppet_removed(puppet: GridCharacter)

## Look message keys.
const LOOK_APPEARANCE: String = "appearance"
const LOOK_ITEMS: String = "items"
const LOOK_HIDDEN: String = "hidden"
## Name of every player's character in a game, by peer id, so it has the same
## path in every game.
const CHARACTER_NAME: String = "Player%d"
## Names of the netfox nodes added to a networked character. The state
## paths below are relative to the character.
const INPUT_NAME: String = "NetInput"
const MOVEMENT_NAME: String = "NetMovement"
const SYNC_NAME: String = "NetSync"
const INTERPOLATOR_NAME: String = "NetInterpolator"
## The character's state netfox saves, restores and sends (see
## GridCharacter.step()), and the dodge's (DodgeComponent), added when the
## character has one.
const STATE_PROPERTIES: Array[String] = [
	":position", ":facing", ":velocity", ":gait", ":gait_scale",
]
const DODGE_STATE: Array[String] = ["time_left", "cooldown_left", "direction"]
const INPUT_PROPERTIES: Array[String] = ["move_direction", "is_running", "wants_dodge"]
## netfox's autoloads, kept running while the pause menu pauses the game, so
## a host behind a menu doesn't stop the game for everyone.
const NETFOX_AUTOLOADS: Array[String] = [
	"NetworkTime", "NetworkTimeSynchronizer", "NetworkRollback", "NetworkEvents",
	"NetworkPerformance", "RollbackSimulationServer", "NetworkHistoryServer",
	"NetworkSynchronizationServer", "NetworkIdentityServer", "NetworkCommandServer",
	"RollbackLivenessServer", "InterpolationServer",
]

@export var session: NetworkSession
## This game's player, sent to the others.
@export var local_player: GridCharacter
## The local player's look: their appearance and what they wear.
@export var local_look: EquipmentLook
## The scene of another player's character: a GridCharacter root with a
## RemoteCharacterComponent, an EquipmentComponent and an EquipmentLook.
@export var puppet_scene: PackedScene
## Where puppets are added (the level's y-sorted map).
@export var puppet_parent: Node2D
## Parts and palettes the looks are baked from.
@export var options: CharacterOptions

## The cell puppets start on, and the local player when joining a game, until
## the host's state says where they are. Set by the level.
var spawn_cell: Vector2i = Vector2i.ZERO

## Peer id -> that player's puppet, and the component that shows its poses.
var _puppets: Dictionary[int, GridCharacter] = {}
var _remotes: Dictionary[int, RemoteCharacterComponent] = {}
## Peer id -> a look that arrived before that player's puppet was made (the
## host's news of a new player and the player's own first message can cross).
var _early_looks: Dictionary[int, Dictionary] = {}
## The local player's name outside a game, given back when it ends.
var _local_name: StringName = &""
var _last_pose: Array = []


func _ready() -> void:
	# Other players keep moving while this one has the pause menu open.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if session == null or local_player == null or puppet_scene == null or puppet_parent == null:
		push_warning("PlayerReplicator: session, local_player, puppet_scene or puppet_parent "
				+ "isn't set, doing nothing.")
		return
	for autoload: String in NETFOX_AUTOLOADS:
		var node := get_node_or_null(NodePath("/root/" + autoload))
		if node != null:
			node.process_mode = Node.PROCESS_MODE_ALWAYS
	session.state_changed.connect(_on_session_state_changed)
	session.peer_joined.connect(_on_session_peer_joined)
	session.peer_left.connect(_remove_puppet)
	if local_look != null:
		local_look.look_changed.connect(_send_look)


## Sends the local player's pose when it changes.
func _process(_delta: float) -> void:
	var pose := RemoteCharacterComponent.capture(local_player, local_look)
	if pose != _last_pose:
		_send_pose(pose)


## Returns the puppet of another player, or null if there's none (yet).
func get_puppet(peer_id: int) -> GridCharacter:
	return _puppets.get(peer_id, null)


## Returns the peer id of the player whose puppet this is, or 0 if it isn't
## one.
func get_peer_id(puppet: GridCharacter) -> int:
	var peer_id: Variant = _puppets.find_key(puppet)
	return peer_id if peer_id is int else 0


## Gives a character the netfox nodes that step it on netfox's ticks from
## peer_id's input (see the class description), names it for peer_id and
## stops it stepping itself. Must happen for the same player in every game.
static func make_networked(character: GridCharacter, peer_id: int) -> void:
	character.name = CHARACTER_NAME % peer_id
	character.steps_itself = false
	var input := PlayerNetInput.new()
	input.name = INPUT_NAME
	input.character = character
	character.add_child(input)
	input.set_multiplayer_authority(peer_id)
	var movement := RollbackMovementComponent.new()
	movement.name = MOVEMENT_NAME
	movement.character = character
	movement.input = input
	character.add_child(movement)
	var state_properties: Array[String] = STATE_PROPERTIES.duplicate()
	if character.dodge != null:
		var dodge_path := String(character.get_path_to(character.dodge))
		for property: String in DODGE_STATE:
			state_properties.append("%s:%s" % [dodge_path, property])
	var input_properties: Array[String] = []
	for property: String in INPUT_PROPERTIES:
		input_properties.append("%s:%s" % [INPUT_NAME, property])
	var sync := RollbackSynchronizer.new()
	sync.name = SYNC_NAME
	sync.root = character
	sync.state_properties = state_properties
	sync.input_properties = input_properties
	character.add_child(sync)
	var interpolator := TickInterpolator.new()
	interpolator.name = INTERPOLATOR_NAME
	interpolator.root = character
	interpolator.properties = [":position"]
	character.add_child(interpolator)


## Takes the netfox nodes off a character again (make_networked()); it steps
## itself from then on.
static func make_local(character: GridCharacter) -> void:
	for node_name: String in [INTERPOLATOR_NAME, SYNC_NAME, MOVEMENT_NAME, INPUT_NAME]:
		var node := character.get_node_or_null(NodePath(node_name))
		if node != null:
			character.remove_child(node)
			node.queue_free()
	character.steps_itself = true


## Returns the local player's look as a message: appearance ids, worn item
## ids by slot, and the slots they hid.
func _make_look() -> Dictionary:
	var look := {}
	var appearance := local_look.get_appearance() if local_look != null else null
	if appearance != null:
		look[LOOK_APPEARANCE] = appearance.to_dictionary()
	var equipment := EquipmentComponent.find_on(local_player)
	if equipment == null:
		return look
	var items := {}
	var hidden: Array[int] = []
	for slot: EquipmentComponent.Slot in EquipmentComponent.Slot.values():
		var item := equipment.get_item(slot)
		if item != null:
			items[slot] = String(item.id)
		if not equipment.is_look_shown(slot):
			hidden.append(slot)
	look[LOOK_ITEMS] = items
	look[LOOK_HIDDEN] = hidden
	return look


## Sends the local player's look to everyone, or to one player (peer_id).
func _send_look(peer_id: int = 0) -> void:
	if not session.is_in_game() or local_look == null:
		return
	if peer_id == 0:
		_receive_look.rpc(_make_look())
	else:
		_receive_look.rpc_id(peer_id, _make_look())


func _add_puppet(peer_id: int) -> void:
	if _puppets.has(peer_id):
		return
	var puppet := puppet_scene.instantiate() as GridCharacter
	if puppet == null:
		push_error("PlayerReplicator: puppet_scene's root isn't a GridCharacter.")
		return
	puppet.process_mode = Node.PROCESS_MODE_ALWAYS
	puppet.name = CHARACTER_NAME % peer_id
	puppet_parent.add_child(puppet)
	_puppets[peer_id] = puppet
	var remote := NodeUtils.find_child_of_type(puppet, RemoteCharacterComponent)
	if remote == null:
		push_warning("PlayerReplicator: the puppet has no RemoteCharacterComponent; it won't move.")
	else:
		_remotes[peer_id] = remote as RemoteCharacterComponent
	puppet_added.emit(puppet)
	# Hooked up to the map first (puppet_added), so it lands on the ground.
	puppet.place_at(spawn_cell)
	make_networked(puppet, peer_id)
	if _early_looks.has(peer_id):
		_apply_look(puppet, _early_looks[peer_id])
		_early_looks.erase(peer_id)


func _remove_puppet(peer_id: int) -> void:
	_early_looks.erase(peer_id)
	var puppet: GridCharacter = _puppets.get(peer_id, null)
	if puppet == null:
		return
	_puppets.erase(peer_id)
	_remotes.erase(peer_id)
	puppet_removed.emit(puppet)
	puppet.queue_free()


## Shows a look message on a puppet. Its equipment is filled before the look
## is set the first time, so a joining player's gear is baked once, not once
## per item; later only the slots that changed are swapped.
func _apply_look(puppet: GridCharacter, look: Dictionary) -> void:
	var puppet_look := NodeUtils.find_child_of_type(puppet, EquipmentLook) as EquipmentLook
	var equipment := EquipmentComponent.find_on(puppet)
	if equipment != null:
		_apply_items(equipment, look.get(LOOK_ITEMS), look.get(LOOK_HIDDEN))
	var fields: Variant = look.get(LOOK_APPEARANCE)
	if puppet_look == null or options == null or not fields is Dictionary:
		return
	var appearance := CharacterAppearance.new()
	appearance.set_from_dictionary(fields)
	puppet_look.set_look(appearance, options)


## Puts the listed items on a puppet's equipment (slot -> item id) and hides
## the listed slots. Anything malformed or unknown is skipped.
func _apply_items(equipment: EquipmentComponent, items: Variant, hidden: Variant) -> void:
	var slots: Array = EquipmentComponent.Slot.values()
	var wanted: Dictionary[EquipmentComponent.Slot, ItemData] = {}
	if items is Dictionary:
		for slot: Variant in items:
			if slot is int and slot in slots and items[slot] is String:
				var item := ItemData.load_by_id(items[slot])
				if item != null:
					wanted[slot] = item
	# Empty slots that change first, so a two-handed weapon finds the off
	# hand free.
	for slot: EquipmentComponent.Slot in slots:
		if equipment.get_item(slot) != null and not wanted.has(slot):
			equipment.equip(slot, null)
	# Then fill them in slot order (the main hand before the off hand), not in
	# the order the message lists them, so a one-handed weapon replaces a
	# two-handed one before a shield goes in the off hand.
	for slot: EquipmentComponent.Slot in slots:
		if wanted.has(slot) and equipment.get_item(slot) != wanted[slot]:
			equipment.equip(slot, wanted[slot])
	var hidden_slots: Array = hidden if hidden is Array else []
	for slot: EquipmentComponent.Slot in EquipmentComponent.HIDEABLE_SLOTS:
		equipment.set_look_shown(slot, not slot in hidden_slots)


## Sends the local player's pose (from RemoteCharacterComponent.capture()) to
## everyone, or to one player (peer_id).
func _send_pose(pose: Array, peer_id: int = 0) -> void:
	_last_pose = pose
	if peer_id == 0:
		_receive_pose.rpc(pose)
	else:
		_receive_pose.rpc_id(peer_id, pose)


## A player's pose arrived: the action they play, their weapons out or not.
@rpc("any_peer", "call_remote", "reliable")
func _receive_pose(pose: Array) -> void:
	var remote: RemoteCharacterComponent = _remotes.get(multiplayer.get_remote_sender_id(), null)
	if remote != null:
		remote.apply(pose)


## A player's look arrived (from _make_look()).
@rpc("any_peer", "call_remote", "reliable")
func _receive_look(look: Dictionary) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	var puppet: GridCharacter = _puppets.get(peer_id, null)
	if puppet != null:
		_apply_look(puppet, look)
	else:
		_early_looks[peer_id] = look


## In a game (hosting, or joined): the local player is networked; a joining
## player starts at spawn_cell, where the host puts them. Back offline: the
## puppets go and the local player steps itself again, under its own name.
func _on_session_state_changed(state: NetworkSession.State) -> void:
	if state == NetworkSession.State.HOSTING or state == NetworkSession.State.JOINED:
		if state == NetworkSession.State.JOINED:
			local_player.place_at(spawn_cell)
		_local_name = local_player.name
		make_networked(local_player, multiplayer.get_unique_id())
		_last_pose = []
		set_process(true)
		return
	if state != NetworkSession.State.OFFLINE:
		return
	set_process(false)
	# netfox stops its clock by itself when the host goes, but not when this
	# game leaves; a clock left running would carry old ticks into the next
	# game. Stopping it twice is harmless.
	NetworkTime.stop()
	_early_looks.clear()
	for peer_id: int in _puppets.keys():
		_remove_puppet(peer_id)
	if not local_player.steps_itself:
		make_local(local_player)
		local_player.name = _local_name


## Another player joined: give them a puppet here and send them this
## player's look and pose (they don't know it yet).
func _on_session_peer_joined(peer_id: int) -> void:
	_add_puppet(peer_id)
	_send_look(peer_id)
	_send_pose(RemoteCharacterComponent.capture(local_player, local_look), peer_id)
