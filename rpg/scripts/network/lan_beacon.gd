class_name LanBeacon
extends Node
## While a game is hosted, tells the local network about it: a small UDP
## broadcast every interval seconds that LanServerList picks up, so players
## on the same network see the game without typing an address.
##
## Broadcasts don't cross routers, so this only reaches the same home or
## office network; games over the internet are joined by address (or, later,
## a master server or Steam).

## UDP port the beacon broadcasts to and LanServerList listens on. One above
## NetworkSession.DEFAULT_PORT.
const PORT: int = NetworkSession.DEFAULT_PORT + 1
## Where broadcasts go: everyone on the local network.
const BROADCAST_ADDRESS: String = "255.255.255.255"
## Marks our packets (the value under MAGIC_KEY), so a stray packet on the
## port is ignored.
const MAGIC_KEY: String = "magic"
const MAGIC: String = "weros-lan"

## Seconds between broadcasts.
@export var interval: float = 1.0

var _socket: PacketPeerUDP = null
var _info: ServerInfo = null
var _until_next: float = 0.0


func _ready() -> void:
	# Keeps announcing while the host has the pause menu open.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func _process(delta: float) -> void:
	_until_next -= delta
	if _until_next > 0.0:
		return
	_until_next = interval
	_send()


func _exit_tree() -> void:
	stop()


## Starts announcing a game, or updates what's announced (the player count).
func announce(info: ServerInfo) -> void:
	_info = info
	if _socket == null:
		_socket = PacketPeerUDP.new()
		_socket.set_broadcast_enabled(true)
		var error := _socket.set_dest_address(BROADCAST_ADDRESS, PORT)
		if error != OK:
			push_warning("LanBeacon: can't broadcast (error %d); LAN games won't see this one."
					% error)
			_socket = null
			return
	_until_next = 0.0
	set_process(true)


## Stops announcing.
func stop() -> void:
	set_process(false)
	_info = null
	if _socket != null:
		_socket.close()
		_socket = null


func _send() -> void:
	if _socket == null or _info == null:
		return
	var packet: Dictionary = _info.to_dictionary()
	packet[MAGIC_KEY] = MAGIC
	_socket.put_var(packet)
