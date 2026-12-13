class_name MultiplayerPanel
extends PanelContainer
## The multiplayer box in the pause menu: host a game or join one by address,
## port and optional password, see games on the local network, and leave.
## Works a NetworkSession (session); the players themselves are synced by a
## PlayerReplicator. Documentation/Multiplayer.md.
##
## - Host: hosts on the port, with the password if one is typed.
## - Join: joins the address and port with the password.
## - Games on your network (a ServerList, LanServerList for now): click one to
##   fill in its address and port, double-click (or Enter) to join it.
##   Searched only while this box is shown and not in a game.
## - Leave: back to single player.
## The address and port are remembered between runs (GameSettings); the
## password isn't.
##
## The box has a fixed size, set in its scene: it never resizes (Items.md →
## "Windows never resize"). Messages are clipped to the room the status line
## has.

## Emitted when the player presses Back.
signal closed

## Saved settings.
const SETTING_ADDRESS: String = "network_address"
const SETTING_PORT: String = "network_port"
## Address typed in when none was saved: this computer.
const DEFAULT_ADDRESS: String = "127.0.0.1"
## Status line keys by session state.
const STATE_KEYS: Dictionary[NetworkSession.State, StringName] = {
	NetworkSession.State.OFFLINE: &"ui.multiplayer.status.offline",
	NetworkSession.State.HOSTING: &"ui.multiplayer.status.hosting",
	NetworkSession.State.JOINING: &"ui.multiplayer.status.joining",
	NetworkSession.State.JOINED: &"ui.multiplayer.status.joined",
}
## A game in the list, with or without a password, or from another version.
const GAME_KEY: StringName = &"ui.multiplayer.game"
const GAME_LOCKED_KEY: StringName = &"ui.multiplayer.game_locked"
const GAME_OTHER_VERSION_KEY: StringName = &"ui.multiplayer.game_other_version"
## Under the list: when the list can't search here, and when it's empty.
const LIST_UNAVAILABLE_KEY: StringName = &"ui.multiplayer.lan_unavailable"
const LIST_EMPTY_KEY: StringName = &"ui.multiplayer.lan_empty"

## The session this box hosts, joins and leaves with. Without one the box
## only shows its fields.
var session: NetworkSession = null:
	set(value):
		session = value
		if is_node_ready():
			_connect_session()

## The failure to show until the state changes (a localization key), or empty.
var _failure: StringName = &""
## Whether the list was able to start searching.
var _is_list_searching: bool = false

@onready var _address: LineEdit = %Address
@onready var _port: SpinBox = %Port
@onready var _password: LineEdit = %Password
@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _leave_button: Button = %LeaveButton
@onready var _status: Label = %Status
@onready var _games: ItemList = %Games
@onready var _games_note: Label = %GamesNote
@onready var _back: Button = %Back
@onready var _server_list: ServerList = %ServerList


func _ready() -> void:
	_address.text = GameSettings.get_value(SETTING_ADDRESS, DEFAULT_ADDRESS)
	_port.value = GameSettings.get_value(SETTING_PORT, NetworkSession.DEFAULT_PORT)
	_host_button.pressed.connect(_on_host_button_pressed)
	_join_button.pressed.connect(_join)
	_leave_button.pressed.connect(_on_leave_button_pressed)
	_back.pressed.connect(closed.emit)
	_games.item_selected.connect(_on_games_item_selected)
	_games.item_activated.connect(_on_games_item_activated)
	_server_list.changed.connect(_update_games)
	visibility_changed.connect(_update_search)
	_connect_session()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_status()
		_update_games()


## Puts keyboard focus on the first field, for players without a mouse.
func focus_first() -> void:
	_address.grab_focus()


func _connect_session() -> void:
	if session != null and not session.state_changed.is_connected(_on_session_state_changed):
		session.state_changed.connect(_on_session_state_changed)
		session.failed.connect(_on_session_failed)
		session.peer_joined.connect(_on_session_players_changed)
		session.peer_left.connect(_on_session_players_changed)
	_update_status()
	_update_search()


## Shows the session's state (or the last failure) and enables what can be
## done in it.
func _update_status() -> void:
	var state := session.get_state() if session != null else NetworkSession.State.OFFLINE
	var is_offline: bool = state == NetworkSession.State.OFFLINE
	var can_start: bool = is_offline and session != null
	_address.editable = is_offline
	_port.editable = is_offline
	_password.editable = is_offline
	_host_button.disabled = not can_start
	_join_button.disabled = not can_start
	_leave_button.disabled = is_offline
	if is_offline and not _failure.is_empty():
		_status.text = LocalizationDB.localize(_failure)
		return
	_status.text = LocalizationDB.localize_format(STATE_KEYS[state], {
		"port": session.get_hosted_port() if session != null else 0,
		"address": _address.text.strip_edges(),
		"players": session.get_player_count() if session != null else 1,
	})


## Searches for games on the network while the box is shown and not in a
## game; stops otherwise.
func _update_search() -> void:
	var is_offline: bool = session == null or session.get_state() == NetworkSession.State.OFFLINE
	if is_visible_in_tree() and is_offline:
		_is_list_searching = _server_list.start()
	else:
		_server_list.stop()
		_is_list_searching = false
	_update_games()


## Lists the games found, keeping each one's ServerInfo as its metadata.
func _update_games() -> void:
	_games.clear()
	var servers: Array[ServerInfo] = []
	if _is_list_searching:
		servers = _server_list.get_servers()
	for info: ServerInfo in servers:
		var key := GAME_LOCKED_KEY if info.has_password else GAME_KEY
		if info.version != NetworkSession.PROTOCOL_VERSION:
			key = GAME_OTHER_VERSION_KEY
		var index := _games.add_item(LocalizationDB.localize_format(key, {
			"address": info.address,
			"port": info.port,
			"players": info.player_count,
			"max": info.max_players,
		}))
		_games.set_item_metadata(index, info)
	if not _is_list_searching:
		_games_note.text = LocalizationDB.localize(LIST_UNAVAILABLE_KEY)
	elif servers.is_empty():
		_games_note.text = LocalizationDB.localize(LIST_EMPTY_KEY)
	else:
		_games_note.text = ""


## Remembers the address and port typed, for next time.
func _save_fields() -> void:
	GameSettings.set_value(SETTING_ADDRESS, _address.text.strip_edges())
	GameSettings.set_value(SETTING_PORT, int(_port.value))


func _join() -> void:
	if session == null:
		return
	_failure = &""
	_save_fields()
	session.join(_address.text, int(_port.value), _password.text)


func _on_host_button_pressed() -> void:
	if session == null:
		return
	_failure = &""
	_save_fields()
	session.host(int(_port.value), _password.text)


func _on_leave_button_pressed() -> void:
	_failure = &""
	if session != null:
		session.leave()


func _on_session_state_changed(_state: NetworkSession.State) -> void:
	_update_status()
	_update_search()


func _on_session_failed(reason: StringName) -> void:
	_failure = reason
	_update_status()


func _on_session_players_changed(_peer_id: int) -> void:
	_update_status()


func _on_games_item_selected(index: int) -> void:
	var info: ServerInfo = _games.get_item_metadata(index)
	_address.text = info.address
	_port.value = info.port


func _on_games_item_activated(index: int) -> void:
	_on_games_item_selected(index)
	_join()
