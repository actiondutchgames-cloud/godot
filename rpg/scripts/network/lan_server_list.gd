class_name LanServerList
extends ServerList
## The games hosted on the local network: listens for LanBeacon broadcasts.
## A game that stops broadcasting drops off the list after forget_after
## seconds.
##
## Only one program on a computer can listen on the beacon's port, so when two
## copies of the game run on one computer only the first one to look sees LAN
## games (start() returns false in the other). Typing 127.0.0.1 joins a game
## on the same computer anyway.

## Most games listed at once, so a flood of fake broadcasts on the local
## network can't grow the list (and the menu) without end.
const MAX_SERVERS: int = 64

## Seconds without a broadcast before a game is dropped.
@export var forget_after: float = 3.5

var _socket: PacketPeerUDP = null
## ServerInfo.get_key() -> the game.
var _servers: Dictionary[String, ServerInfo] = {}
## ServerInfo.get_key() -> seconds since its last broadcast.
var _ages: Dictionary[String, float] = {}


func _ready() -> void:
	# The panel that shows it is open while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func _process(delta: float) -> void:
	var has_changed := _receive()
	for key: String in _ages.keys():
		_ages[key] += delta
		if _ages[key] > forget_after:
			_ages.erase(key)
			_servers.erase(key)
			has_changed = true
	if has_changed:
		changed.emit()


func _exit_tree() -> void:
	stop()


func start() -> bool:
	if _socket != null:
		return true
	_socket = PacketPeerUDP.new()
	var error := _socket.bind(LanBeacon.PORT)
	if error != OK:
		# Another program (often a second copy of the game) is listening.
		_socket = null
		return false
	set_process(true)
	return true


func stop() -> void:
	set_process(false)
	if _socket != null:
		_socket.close()
		_socket = null
	if not _servers.is_empty():
		_servers.clear()
		_ages.clear()
		changed.emit()


func get_servers() -> Array[ServerInfo]:
	var servers: Array[ServerInfo] = []
	servers.assign(_servers.values())
	return servers


## Reads every packet waiting. Returns true if the list changed.
func _receive() -> bool:
	var has_changed := false
	while _socket.get_available_packet_count() > 0:
		# get_var() never decodes objects, so a packet can't run code.
		var packet: Variant = _socket.get_var()
		var from_address := _socket.get_packet_ip()
		if (
				not packet is Dictionary
				or (packet as Dictionary).get(LanBeacon.MAGIC_KEY) != LanBeacon.MAGIC
		):
			continue
		var info := ServerInfo.from_dictionary(packet, from_address)
		if info == null:
			continue
		var key := info.get_key()
		var old: ServerInfo = _servers.get(key, null)
		if old == null and _servers.size() >= MAX_SERVERS:
			continue
		if old == null or old.to_dictionary() != info.to_dictionary():
			has_changed = true
		_servers[key] = info
		_ages[key] = 0.0
	return has_changed
