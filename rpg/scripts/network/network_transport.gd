class_name NetworkTransport
extends RefCounted
## Base for how players reach each other: makes the MultiplayerPeer that a
## NetworkSession hosts or joins with. Everything above it (the session, the
## password check, syncing players) works the same whatever the transport.
##
## EnetTransport (direct connection to an address and port) is the only one
## so far. A Steam transport (connecting through Steam's relays by lobby, no
## port forwarding) would be another subclass, so the session and the game
## don't change when it's added. Documentation/Multiplayer.md.


## Returns a peer that hosts a game on port for up to max_clients others, or
## null if it can't (the port is taken, for example). Subclasses override it.
func create_host(_port: int, _max_clients: int) -> MultiplayerPeer:
	push_error("NetworkTransport: create_host() isn't implemented by %s."
			% get_script().get_global_name())
	return null


## Returns a peer that starts connecting to a game at address and port, or
## null if it can't start. Whether it gets there comes later, through the
## MultiplayerAPI's signals. Subclasses override it.
func create_client(_address: String, _port: int) -> MultiplayerPeer:
	push_error("NetworkTransport: create_client() isn't implemented by %s."
			% get_script().get_global_name())
	return null


## Returns true if players join by typing an address and port (the menu shows
## those fields). A Steam transport would join by lobby instead.
func uses_address() -> bool:
	return true
