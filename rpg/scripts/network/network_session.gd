class_name NetworkSession
extends Node
## Hosts or joins a networked game: one player hosts (the server), the others
## join them (clients). Owns the connection; what's sent over it (players'
## positions, looks) is up to other nodes, such as PlayerReplicator.
##
## - host() starts a game on a port, with an optional password, and announces
##   it on the local network (LanBeacon).
## - join() connects to a host's address and port. The host checks the game's
##   version and the password before letting the player in (SceneMultiplayer
##   authentication), so a wrong password never reaches the game.
## - leave() ends it, for the host or a client.
##
## How players reach each other is a NetworkTransport (EnetTransport now; a
## Steam one later), so this class doesn't change when that's added.
## Documentation/Multiplayer.md.
##
## Uses the scene tree's MultiplayerAPI, so RPCs on any node in the tree go
## through this connection. Keeps working while the game is paused (the menu
## that hosts and joins is in the pause menu).

## Emitted when the state changes (see State).
signal state_changed(state: State)
## Emitted when hosting or joining fails, or a game ends without leave():
## reason is a localization key the menu shows (ui.network.error.*).
signal failed(reason: StringName)
## Emitted when another player is in the game (authenticated), and when they
## leave. Not emitted for this game's own player.
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)

enum State {
	## Not in a networked game: single player.
	OFFLINE,
	## Hosting a game others can join.
	HOSTING,
	## Joining a game: connecting, then having the password checked.
	JOINING,
	## In someone else's game.
	JOINED,
}

## What the host answers a joining player (one byte, sent with send_auth).
enum Answer {
	ACCEPTED,
	WRONG_PASSWORD,
	WRONG_VERSION,
}

## The port games are hosted on unless another is typed.
## TODO: placeholder, any free port works; pick the game's own when it ships.
const DEFAULT_PORT: int = 24565
## Players a hosted game takes besides the host.
## TODO: placeholder (owner to decide the party size).
const MAX_CLIENTS: int = 7
## Bump when what's sent over the network changes, so old and new builds
## refuse each other instead of misreading each other's messages.
const PROTOCOL_VERSION: int = 3
## Seconds a joining player has to pass the password check.
const AUTH_TIMEOUT: float = 5.0
## Seconds before giving up on reaching a host.
const CONNECT_TIMEOUT: float = 10.0
## Field names in a joining player's hello (_make_hello()).
const HELLO_VERSION: String = "version"
const HELLO_PASSWORD: String = "password"
## Localization key of each failure.
const REASON_CANT_HOST: StringName = &"ui.network.error.cant_host"
const REASON_BAD_ADDRESS: StringName = &"ui.network.error.bad_address"
const REASON_NO_ANSWER: StringName = &"ui.network.error.no_answer"
const REASON_LOST: StringName = &"ui.network.error.lost"
const REASON_ANSWERS: Dictionary[Answer, StringName] = {
	Answer.WRONG_PASSWORD: &"ui.network.error.wrong_password",
	Answer.WRONG_VERSION: &"ui.network.error.wrong_version",
}

## How players reach each other. Set it before host() or join().
var transport: NetworkTransport = EnetTransport.new()

var _state: State = State.OFFLINE
## The hosted game, for the LAN beacon. Null unless hosting.
var _info: ServerInfo = null
## SHA-256 of the hosted game's password, or empty for none.
var _password_hash: String = ""
## Seconds left to reach the host while joining.
var _connect_time_left: float = 0.0

@onready var _scene_multiplayer: SceneMultiplayer = multiplayer as SceneMultiplayer
## Optional: announces a hosted game on the local network.
@onready var _beacon: LanBeacon = NodeUtils.find_child_of_type(self, LanBeacon) as LanBeacon


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if _scene_multiplayer == null:
		push_error("NetworkSession: the scene tree's MultiplayerAPI isn't a SceneMultiplayer.")
		return
	_scene_multiplayer.auth_callback = _on_auth_received
	_scene_multiplayer.auth_timeout = AUTH_TIMEOUT
	_scene_multiplayer.peer_authenticating.connect(_on_peer_authenticating)
	_scene_multiplayer.peer_connected.connect(_on_peer_connected)
	_scene_multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	_scene_multiplayer.connected_to_server.connect(_on_connected_to_server)
	_scene_multiplayer.connection_failed.connect(_fail.bind(REASON_NO_ANSWER))
	_scene_multiplayer.server_disconnected.connect(_fail.bind(REASON_LOST))


## Counts down the time to reach a host, while joining.
func _process(delta: float) -> void:
	_connect_time_left -= delta
	if _connect_time_left <= 0.0:
		_fail(REASON_NO_ANSWER)


func _exit_tree() -> void:
	leave()


## Hosts a game on port. An empty password lets anyone join. Returns false
## (and emits failed) if the port can't be used.
func host(port: int, password: String) -> bool:
	leave()
	var peer := transport.create_host(port, MAX_CLIENTS)
	if peer == null:
		failed.emit(REASON_CANT_HOST)
		return false
	_password_hash = _hash_password(password)
	_info = ServerInfo.new()
	_info.port = port
	_info.has_password = not password.is_empty()
	_info.max_players = MAX_CLIENTS + 1
	_info.version = PROTOCOL_VERSION
	multiplayer.multiplayer_peer = peer
	_set_state(State.HOSTING)
	_update_beacon()
	return true


## Starts joining the game at address and port with a password (empty if it
## has none). Returns false (and emits failed) if it can't even start; later
## problems come through failed too, and success as state JOINED.
func join(address: String, port: int, password: String) -> bool:
	leave()
	var peer := transport.create_client(address.strip_edges(), port)
	if peer == null:
		failed.emit(REASON_BAD_ADDRESS)
		return false
	_password_hash = _hash_password(password)
	multiplayer.multiplayer_peer = peer
	_connect_time_left = CONNECT_TIMEOUT
	set_process(true)
	_set_state(State.JOINING)
	return true


## Leaves the game (or stops hosting it, which ends it for everyone). Back to
## single player.
func leave() -> void:
	set_process(false)
	if _beacon != null:
		_beacon.stop()
	_info = null
	_password_hash = ""
	if _state == State.OFFLINE:
		return
	# Offline before closing, so the disconnect signals that closing may send
	# right away aren't taken for a lost connection (_fail()).
	_state = State.OFFLINE
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	state_changed.emit(_state)


## Returns what the session is doing (see State).
func get_state() -> State:
	return _state


## Returns true while in a game with others possible: hosting or joined.
func is_in_game() -> bool:
	return _state == State.HOSTING or _state == State.JOINED


## Returns the players in the game, this one included (1 when offline).
func get_player_count() -> int:
	return multiplayer.get_peers().size() + 1 if is_in_game() else 1


## Returns the port of the hosted game, or 0 when not hosting.
func get_hosted_port() -> int:
	return _info.port if _info != null else 0


## Returns the hash sent instead of the password, so the password itself never
## crosses the network. An empty password stays empty.
## TODO: ENet isn't encrypted; the hash keeps the password unreadable but
## could be replayed. Fine for friends' games; revisit with Steam or DTLS.
static func _hash_password(password: String) -> String:
	return "" if password.is_empty() else password.sha256_text()


func _set_state(state: State) -> void:
	if state == _state:
		return
	_state = state
	state_changed.emit(_state)


## Ends the game and reports why.
func _fail(reason: StringName) -> void:
	if _state == State.OFFLINE:
		return
	leave()
	failed.emit(reason)


## Tells the local network about the hosted game and its player count.
func _update_beacon() -> void:
	if _beacon == null or _info == null:
		return
	_info.player_count = get_player_count()
	_beacon.announce(_info)


## Returns what a joining player sends the host: the game's version and the
## password's hash.
func _make_hello() -> PackedByteArray:
	return var_to_bytes({HELLO_VERSION: PROTOCOL_VERSION, HELLO_PASSWORD: _password_hash})


## Returns the host's answer to a joining player's hello (see Answer).
func _check_hello(data: PackedByteArray) -> Answer:
	# bytes_to_var() never decodes objects, so a hello can't run code.
	var hello: Variant = bytes_to_var(data)
	if not hello is Dictionary:
		return Answer.WRONG_VERSION
	var fields: Dictionary = hello
	if fields.get(HELLO_VERSION) != PROTOCOL_VERSION:
		return Answer.WRONG_VERSION
	if not _password_hash.is_empty() and fields.get(HELLO_PASSWORD) != _password_hash:
		return Answer.WRONG_PASSWORD
	return Answer.ACCEPTED


## A player reached the host (on the host), or the host answered (on the
## joining player). Only the host is ever checked against, peer 1.
func _on_peer_authenticating(peer_id: int) -> void:
	if _state == State.JOINING and peer_id == MultiplayerPeer.TARGET_PEER_SERVER:
		_scene_multiplayer.send_auth(peer_id, _make_hello())


## Authentication data arrived: a hello (on the host) or the host's answer
## (on the joining player).
func _on_auth_received(peer_id: int, data: PackedByteArray) -> void:
	if _state == State.HOSTING:
		var answer := _check_hello(data)
		_scene_multiplayer.send_auth(peer_id, PackedByteArray([answer]))
		# A refused player is dropped by the auth timeout, after the answer
		# has reached them (they also leave as soon as they read it).
		if answer == Answer.ACCEPTED:
			_scene_multiplayer.complete_auth(peer_id)
		return
	if _state != State.JOINING or peer_id != MultiplayerPeer.TARGET_PEER_SERVER:
		return
	var answer: int = data[0] if data.size() == 1 else Answer.WRONG_VERSION
	if answer == Answer.ACCEPTED:
		_scene_multiplayer.complete_auth(peer_id)
	else:
		_fail(REASON_ANSWERS.get(answer, REASON_ANSWERS[Answer.WRONG_VERSION]))


func _on_connected_to_server() -> void:
	set_process(false)
	_set_state(State.JOINED)


func _on_peer_connected(peer_id: int) -> void:
	_update_beacon()
	peer_joined.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	_update_beacon()
	peer_left.emit(peer_id)
