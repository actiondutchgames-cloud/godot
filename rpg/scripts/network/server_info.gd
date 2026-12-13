class_name ServerInfo
extends RefCounted
## One game someone is hosting, as a server list shows it: where to join it,
## whether it needs a password, and how full it is. Made by a ServerList
## (LanServerList from a LanBeacon's packets; later a master server or Steam
## lobbies).

## Field names in to_dictionary().
const KEY_PORT: String = "port"
const KEY_HAS_PASSWORD: String = "has_password"
const KEY_PLAYER_COUNT: String = "player_count"
const KEY_MAX_PLAYERS: String = "max_players"
const KEY_VERSION: String = "version"

## Where to join: an IP address (or host name) and port.
var address: String = ""
var port: int = 0
## Whether joining asks for a password.
var has_password: bool = false
## Players in the game, the host included, and how many fit.
var player_count: int = 0
var max_players: int = 0
## NetworkSession.PROTOCOL_VERSION of the host's game. A different version
## can't join.
var version: int = 0


## Returns the fields sent over the network (not the address: the receiver
## knows where a packet came from).
func to_dictionary() -> Dictionary:
	return {
		KEY_PORT: port,
		KEY_HAS_PASSWORD: has_password,
		KEY_PLAYER_COUNT: player_count,
		KEY_MAX_PLAYERS: max_players,
		KEY_VERSION: version,
	}


## Returns a ServerInfo read from to_dictionary()'s fields, received from
## address, or null if anything is missing or the wrong type (the data came
## from the network, so it isn't trusted).
static func from_dictionary(data: Variant, from_address: String) -> ServerInfo:
	if not data is Dictionary:
		return null
	var fields: Dictionary = data
	var port_value: Variant = fields.get(KEY_PORT)
	var has_password_value: Variant = fields.get(KEY_HAS_PASSWORD)
	var player_count_value: Variant = fields.get(KEY_PLAYER_COUNT)
	var max_players_value: Variant = fields.get(KEY_MAX_PLAYERS)
	var version_value: Variant = fields.get(KEY_VERSION)
	if (
			not port_value is int or not has_password_value is bool
			or not player_count_value is int or not max_players_value is int
			or not version_value is int
	):
		return null
	var info := ServerInfo.new()
	info.address = from_address
	info.port = clampi(port_value, 1, 65535)
	info.has_password = has_password_value
	info.player_count = maxi(0, player_count_value)
	info.max_players = maxi(0, max_players_value)
	info.version = version_value
	return info


## Returns a key that is the same for the same game: "address:port".
func get_key() -> String:
	return "%s:%d" % [address, port]
