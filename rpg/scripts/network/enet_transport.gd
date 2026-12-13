class_name EnetTransport
extends NetworkTransport
## Connects players directly over UDP with ENet (Godot's built-in high-level
## networking). The host's port must be reachable: open on their firewall,
## and forwarded on their router for players outside their home network
## (Documentation/Multiplayer.md → "Playing over the internet").


func create_host(port: int, max_clients: int) -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, max_clients)
	if error != OK:
		push_warning("EnetTransport: couldn't host on port %d (error %d)." % [port, error])
		return null
	return peer


func create_client(address: String, port: int) -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port)
	if error != OK:
		push_warning("EnetTransport: couldn't connect to %s:%d (error %d)."
				% [address, port, error])
		return null
	return peer
