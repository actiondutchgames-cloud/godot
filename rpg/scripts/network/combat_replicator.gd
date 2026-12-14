class_name CombatReplicator
extends Node
## Makes combat the host's, while a NetworkSession is in a game: who is
## locked onto what, and every auto attack (AutoAttackComponent).
##
## The host decides (Netcode.md, owner's rules); the other games show what it
## decided:
## - A client's player right-clicks a target: their AutoAttackComponent is
##   remote, so it only asks (target_requested). This node sends the target's
##   path to the host, which runs the same checks on that player's character
##   there (AutoAttackComponent.request_target()) and, if it locks, tells
##   everyone. Each game then sets the lock on that character (so it faces its
##   target the same way everywhere) and the player's own game shows the
##   selection.
## - The host runs every player's auto attacks: timer, range, damage. Each
##   attack goes to everyone as one event (attacker, target, damage, the
##   target's health after it); each game plays the swing and the hit from it
##   (Netcode.md: effects come from the gameplay event, never as visuals).
## - A client's base Dexterity is sent to the host when it changes, since the
##   host times that player's attacks. Their weapon is already known there
##   (PlayerReplicator's look).
## - A player who joins gets every lock and every target's health.
##
## Targets (TargetableComponent) are named by their path from world_root, the
## same in every game, and looked up in the list made when the level is
## ready. Anything from the network is checked on arrival.
##
## TODO: like WorldReplicator, only targets that exist when the level is
## ready are known (enemies spawned later will need a spawn message). The
## Dexterity a client reports is trusted until stats live on the host.
## Must be at the same node path in every game, since RPCs find their node by
## path. Documentation/Multiplayer.md, Combat.md.

## Join message keys.
const LOCKS: String = "locks"
const HEALTH: String = "health"
## The highest base Dexterity a client may report (far above what levelling
## can reach), so a bad value can't make attacks instant.
const MAX_DEXTERITY: int = 2000
## The hands an attack event may name.
const ATTACK_HANDS: Array[int] = [
	EquipmentComponent.Slot.MAIN_HAND,
	EquipmentComponent.Slot.OFF_HAND,
]

@export var session: NetworkSession
## Gives other players' characters.
@export var players: PlayerReplicator
## The level's world: targets are found under it.
@export var world_root: Node
## This game's player's auto attack and stats.
@export var local_attack: AutoAttackComponent
@export var local_stats: StatsComponent

## Path from world_root -> target, and back.
var _targets: Dictionary[String, TargetableComponent] = {}
var _keys: Dictionary[TargetableComponent, String] = {}
## Peer id -> another player's auto attack (on their puppet).
var _puppet_attacks: Dictionary[int, AutoAttackComponent] = {}
## Host: peer id -> Dexterity that arrived before that player's character
## was made here (a joining player sends it at once).
var _early_dexterity: Dictionary[int, int] = {}


## Returns true if a value from the network is a join message from
## _make_state(); its entries are checked one by one as they're used.
static func _is_state(value: Variant) -> bool:
	return (
			value is Dictionary and value.get(LOCKS) is Dictionary
			and value.get(HEALTH) is Dictionary
	)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if session == null or players == null or world_root == null or local_attack == null:
		push_warning("CombatReplicator: session, players, world_root or local_attack isn't "
				+ "set, doing nothing.")
		return
	session.state_changed.connect(_on_session_state_changed)
	session.peer_joined.connect(_on_session_peer_joined)
	session.peer_left.connect(_on_session_peer_left)
	players.puppet_added.connect(_on_players_puppet_added)
	players.puppet_removed.connect(_on_players_puppet_removed)
	local_attack.target_requested.connect(_on_local_target_requested)
	local_attack.target_changed.connect(_on_attack_target_changed.bind(0))
	local_attack.attacked.connect(_on_attack_attacked.bind(0))
	local_attack.attack_shown.connect(_on_attack_shown.bind(0))
	if local_stats != null:
		local_stats.changed.connect(_send_dexterity)
	# After the level has placed its targets.
	_collect.call_deferred()


## Finds every target under world_root.
func _collect() -> void:
	for node: Node in world_root.find_children("*", "TargetableComponent", true, false):
		var target := node as TargetableComponent
		var key := String(world_root.get_path_to(target))
		_targets[key] = target
		_keys[target] = key


func _is_hosting() -> bool:
	return session.get_state() == NetworkSession.State.HOSTING


func _is_client() -> bool:
	return session.get_state() == NetworkSession.State.JOINED


## Returns the target at a path if it's still there, else null.
func _find(key: Variant) -> TargetableComponent:
	if not key is String:
		return null
	var target: TargetableComponent = _targets.get(key, null)
	return target if is_instance_valid(target) else null


## Returns a target's path, or "" for none (or one this node doesn't know).
func _key_of(target: TargetableComponent) -> String:
	return _keys.get(target, "") if is_instance_valid(target) else ""


## Returns a player's auto attack by peer id (this player's included), or
## null.
func _find_attack(peer_id: Variant) -> AutoAttackComponent:
	if not peer_id is int:
		return null
	if peer_id == multiplayer.get_unique_id():
		return local_attack
	var attack: AutoAttackComponent = _puppet_attacks.get(peer_id, null)
	return attack if is_instance_valid(attack) else null


## Returns the peer id an auto attack's events go out under: 0 stands for
## this game's player.
func _peer_of(bound_peer_id: int) -> int:
	return multiplayer.get_unique_id() if bound_peer_id == 0 else bound_peer_id


## Returns every lock and target health, for a player who joins.
func _make_state() -> Dictionary:
	var locks := {multiplayer.get_unique_id(): _key_of(local_attack.get_target())}
	for peer_id: int in _puppet_attacks:
		locks[peer_id] = _key_of(_puppet_attacks[peer_id].get_target())
	var health := {}
	for key: String in _targets:
		var target := _find(key)
		if target != null and target.health != null:
			health[key] = target.health.health
	return {LOCKS: locks, HEALTH: health}


## Sends this player's base Dexterity to the host (clients only).
func _send_dexterity() -> void:
	if _is_client() and local_stats != null:
		_receive_dexterity.rpc_id(1,
				local_stats.get_base_substat(Stats.Substat.DEXTERITY))


## Host only: a client asks to lock onto a target ("": to unlock).
@rpc("any_peer", "call_remote", "reliable")
func _request_target(key: String) -> void:
	if not _is_hosting():
		return
	var attack := _find_attack(multiplayer.get_remote_sender_id())
	if attack == null:
		return
	var target: TargetableComponent = null
	if not key.is_empty():
		target = _find(key)
		if target == null:
			return
	# Checks it like this game's own requests; a lock tells everyone
	# (_on_attack_target_changed).
	attack.request_target(target)


## Host only: a client's base Dexterity.
@rpc("any_peer", "call_remote", "reliable")
func _receive_dexterity(value: int) -> void:
	if not _is_hosting():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var dexterity := clampi(value, 0, MAX_DEXTERITY)
	var attack := _find_attack(peer_id)
	if attack == null:
		_early_dexterity[peer_id] = dexterity
	elif attack != local_attack:
		_set_dexterity(attack, dexterity)


func _set_dexterity(attack: AutoAttackComponent, dexterity: int) -> void:
	if attack.stats != null:
		attack.stats.set_base_substat(Stats.Substat.DEXTERITY, dexterity)


## From the host: a player locked onto a target ("": unlocked).
@rpc("authority", "call_remote", "reliable")
func _receive_target(peer_id: int, key: String) -> void:
	_show_lock(peer_id, key)


## From the host: a player attacked a target with a hand (the swing, or the
## shot of a projectile; the hit comes with _receive_hit()).
@rpc("authority", "call_remote", "reliable")
func _receive_attack(peer_id: int, key: String, hand: int) -> void:
	if not _is_client() or not hand in ATTACK_HANDS:
		return
	var target := _find(key)
	var attack := _find_attack(peer_id)
	if target != null and attack != null:
		attack.play_attack(target, hand as EquipmentComponent.Slot)


## From the host: an attack's hit landed on a target, which now has health
## left.
@rpc("authority", "call_remote", "reliable")
func _receive_hit(key: String, damage: int, health: int) -> void:
	if not _is_client():
		return
	var target := _find(key)
	if target != null:
		target.show_hit(maxi(damage, 0), health)


## From the host, to a player who just joined: every lock and target health.
@rpc("authority", "call_remote", "reliable")
func _receive_state(state: Dictionary) -> void:
	if not _is_client() or not _is_state(state):
		return
	var health: Dictionary = state[HEALTH]
	for key: Variant in health:
		var target := _find(key)
		if target != null and target.health != null and health[key] is int:
			target.health.set_health(health[key])
	var locks: Dictionary = state[LOCKS]
	for peer_id: Variant in locks:
		# TODO: a lock of a player whose character isn't here yet is lost.
		_show_lock(peer_id, locks[peer_id])


## Shows a lock the host decided on a player's character (a client only).
func _show_lock(peer_id: Variant, key: Variant) -> void:
	var attack := _find_attack(peer_id)
	if attack == null or not key is String or not _is_client():
		return
	attack.set_target(null if key.is_empty() else _find(key))


## Hands this player's auto attack to the host (on a client), or takes it
## back.
func _set_remote(is_remote: bool) -> void:
	local_attack.set_target(null)
	local_attack.is_remote = is_remote


func _on_session_state_changed(state: NetworkSession.State) -> void:
	_set_remote(state == NetworkSession.State.JOINED)
	_early_dexterity.clear()
	_send_dexterity()


func _on_session_peer_joined(peer_id: int) -> void:
	if _is_hosting():
		_receive_state.rpc_id(peer_id, _make_state())


func _on_session_peer_left(peer_id: int) -> void:
	_early_dexterity.erase(peer_id)


## Another player's character arrived: the host runs its auto attack and
## tells everyone what it does; a client only shows it.
func _on_players_puppet_added(puppet: GridCharacter) -> void:
	var attack := NodeUtils.find_child_of_type(puppet, AutoAttackComponent) as AutoAttackComponent
	if attack == null:
		return
	var peer_id := players.get_peer_id(puppet)
	if peer_id == 0:
		return
	_puppet_attacks[peer_id] = attack
	# Not _is_client(): a client hears of the host (peer 1) before its state
	# is JOINED, and that puppet must not run its own attacks there.
	attack.is_remote = not _is_hosting()
	attack.target_changed.connect(_on_attack_target_changed.bind(peer_id))
	attack.attacked.connect(_on_attack_attacked.bind(peer_id))
	attack.attack_shown.connect(_on_attack_shown.bind(peer_id))
	if _early_dexterity.has(peer_id):
		_set_dexterity(attack, _early_dexterity[peer_id])
		_early_dexterity.erase(peer_id)


func _on_players_puppet_removed(puppet: GridCharacter) -> void:
	for peer_id: int in _puppet_attacks.keys():
		var attack := _puppet_attacks[peer_id]
		if not is_instance_valid(attack) or attack.character == puppet:
			_puppet_attacks.erase(peer_id)


## This client's player asks for a target: ask the host.
func _on_local_target_requested(target: TargetableComponent) -> void:
	if _is_client():
		_request_target.rpc_id(1, _key_of(target))


## Host: a player's lock changed; tell everyone.
func _on_attack_target_changed(target: TargetableComponent, bound_peer_id: int) -> void:
	if _is_hosting():
		_receive_target.rpc(_peer_of(bound_peer_id), _key_of(target))


## Host: a player attacked (the swing or shot); tell everyone, so they show it.
func _on_attack_shown(target: TargetableComponent, hand: EquipmentComponent.Slot,
		bound_peer_id: int) -> void:
	var key := _key_of(target)
	if _is_hosting() and not key.is_empty():
		_receive_attack.rpc(_peer_of(bound_peer_id), key, hand)


## Host: a player's attack hit; tell everyone the damage and health left.
func _on_attack_attacked(target: TargetableComponent, damage: int,
		_hand: EquipmentComponent.Slot, _bound_peer_id: int) -> void:
	var key := _key_of(target)
	if _is_hosting() and not key.is_empty() and target.health != null:
		_receive_hit.rpc(key, damage, target.health.health)
