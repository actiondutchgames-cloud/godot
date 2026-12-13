class_name ServerList
extends Node
## Base for a list of games that can be joined, shown by the multiplayer
## panel. Each kind of list is a subclass:
## - LanServerList: games hosted on the same local network (built).
## - Later: a master server's public list, Steam lobbies (friends' games and
##   public ones). Not built: they need a server or Steam (TODO,
##   Documentation/Multiplayer.md → "Later").
##
## The panel calls start() while it's shown and stop() when it's hidden, and
## redraws on changed.

## Emitted when games appear, disappear or change.
signal changed


## Starts looking for games. Returns false if this list can't work here (the
## panel says so).
func start() -> bool:
	return true


## Stops looking and forgets the games found.
func stop() -> void:
	pass


## Returns the games found so far.
func get_servers() -> Array[ServerInfo]:
	return []
