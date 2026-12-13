class_name SkyReplicator
extends Node
## Makes the host's time of day and weather everyone's, while a NetworkSession
## is in a game.
##
## - The host's DayNightCycle and WeatherCycle decide. The host sends the sky
##   (the time, how fast it runs, the weather and whether a debug tool holds
##   it) SEND_RATE times a second, unreliably (a lost one is replaced by the
##   next), and reliably when the weather changes and to each player who joins.
## - On a client the clock keeps running by itself between messages, at the
##   host's speed, so the light moves smoothly (predicted); a message only
##   moves it when it has drifted more than a little (confirmed). The weather
##   never changes by itself there (WeatherCycle.is_remote): it fades to
##   whatever the host has.
## - Changing the sky goes through request_time(), request_speed() and
##   request_weather(). They change it here at once (on a client that's a
##   prediction), and a client also asks the host, which checks the request,
##   changes its sky and tells everyone. For QUIET_SECONDS after a request a
##   client doesn't move its clock back to an older message from the host,
##   so scrubbing through time doesn't stutter. TODO: anyone may change the sky for now
##   (they're debug tools); a real game would let only the host, or no one.
##
## Must be at the same node path in every game, since RPCs find their node by
## path. Documentation/Multiplayer.md.

## Sky field indexes, in order.
enum Field {
	TIME,
	SPEED,
	WEATHER,
	IS_HELD,
}

## Sky messages sent per second while hosting.
const SEND_RATE: float = 10.0
## Seconds of the cycle a client's clock may be off from the host's before it's
## moved, plus a share of the clock's speed (seconds per real second), since
## messages arrive a little unevenly.
const TIME_TOLERANCE: float = 0.25
const SPEED_TOLERANCE_SHARE: float = 0.15
## Seconds after a client's own request during which the host's messages
## don't move its clock (they were sent before the host had the request).
const QUIET_SECONDS: float = 0.5
## Fastest clock the host accepts, in seconds of the cycle per real second.
const MAX_SPEED: float = 1000.0

@export var session: NetworkSession
@export var day_night: DayNightCycle
@export var weather: WeatherCycle

var _until_send: float = 0.0
## Client only: the time of this game's last request, in milliseconds.
var _requested_at: int = -100000
## Client only: a clock time still to ask the host for, or NAN for none.
## Scrubbing asks every frame; this sends the latest at most SEND_RATE times
## a second instead of one message per frame.
var _pending_time: float = NAN


## Returns true if a value from the network is a sky from _make_sky().
static func _is_sky(value: Variant) -> bool:
	if not value is Array:
		return false
	var sky: Array = value
	return (
			sky.size() == Field.size()
			and sky[Field.TIME] is float and is_finite(sky[Field.TIME])
			and sky[Field.SPEED] is float and is_finite(sky[Field.SPEED])
			and sky[Field.WEATHER] is String and sky[Field.IS_HELD] is bool
	)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if session == null or day_night == null or weather == null:
		push_warning("SkyReplicator: session, day_night or weather isn't set, doing nothing.")
		return
	session.state_changed.connect(_on_session_state_changed)
	session.peer_joined.connect(_on_session_peer_joined)
	weather.weather_started.connect(_on_weather_started)


func _process(delta: float) -> void:
	_until_send -= delta
	if _until_send > 0.0:
		return
	_until_send = 1.0 / SEND_RATE
	if _is_client():
		if not is_nan(_pending_time):
			_request_time.rpc_id(1, _pending_time)
			_pending_time = NAN
	elif not multiplayer.get_peers().is_empty():
		_receive_sky.rpc(_make_sky(), false)


## Moves the clock to a number of seconds after sunrise.
func request_time(seconds: float) -> void:
	if not is_finite(seconds) or day_night.settings == null:
		return
	day_night.set_time(seconds)
	_after_request()
	if _is_client():
		# Sent by _process(), batched with any more requests this tick.
		_pending_time = seconds


## Sets how fast the clock (and the weather) runs: 1 is real time, 0 stops it.
func request_speed(speed: float) -> void:
	if not is_finite(speed):
		return
	day_night.speed = clampf(speed, 0.0, MAX_SPEED)
	_after_request()
	if _is_client():
		_request_speed.rpc_id(1, speed)


## Holds the weather with an id, or with an empty id lets it change by itself
## again.
func request_weather(id: StringName) -> void:
	if id.is_empty():
		weather.release()
	elif weather.settings != null and weather.settings.find(id) != null:
		weather.set_weather(id, true)
	else:
		return
	_after_request()
	if _is_client():
		_request_weather.rpc_id(1, String(id))


func _is_client() -> bool:
	return session.get_state() == NetworkSession.State.JOINED


## Sends the sky on the next frame when hosting, so a change shows everywhere
## at once; on a client, holds off the host's older messages for a moment.
func _after_request() -> void:
	_requested_at = Time.get_ticks_msec()
	if not _is_client():
		_until_send = 0.0


func _make_sky() -> Array:
	var current := weather.get_current()
	return [
		day_night.time,
		day_night.speed,
		String(current.id) if current != null else "",
		weather.is_held,
	]


## Shows the host's sky here. is_instant: just joined, so the weather is
## there at once instead of fading in.
func _apply_sky(sky: Array, is_instant: bool) -> void:
	var is_quiet: bool = not is_instant and _is_quiet()
	var speed: float = clampf(sky[Field.SPEED], 0.0, MAX_SPEED)
	if not is_quiet:
		day_night.speed = speed
	if day_night.settings != null and not is_quiet:
		var cycle: float = day_night.settings.get_cycle_duration()
		var half: float = cycle * 0.5
		var drift: float = fposmod(sky[Field.TIME] - day_night.time + half, cycle) - half
		if is_instant or absf(drift) > TIME_TOLERANCE + speed * SPEED_TOLERANCE_SHARE:
			day_night.set_time(sky[Field.TIME])
	var id := StringName(sky[Field.WEATHER])
	if is_quiet or weather.settings == null or weather.settings.find(id) == null:
		return
	var current := weather.get_current()
	var is_new: bool = current == null or current.id != id
	if is_instant or is_new or weather.is_held != sky[Field.IS_HELD]:
		weather.set_weather(id, sky[Field.IS_HELD], is_instant)


## Returns true for QUIET_SECONDS after this game's last request.
func _is_quiet() -> bool:
	return Time.get_ticks_msec() - _requested_at < QUIET_SECONDS * 1000.0


## From the host: its sky. is_instant: sent to a player who just joined.
@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_sky(sky: Array, is_instant: bool) -> void:
	if _is_client() and _is_sky(sky):
		_apply_sky(sky, is_instant)


## From the host, reliably: its sky after the weather changed or someone
## joined.
@rpc("authority", "call_remote", "reliable")
func _receive_sky_reliable(sky: Array, is_instant: bool) -> void:
	_receive_sky(sky, is_instant)


## Host only: a client asks to move the clock.
@rpc("any_peer", "call_remote", "reliable")
func _request_time(seconds: float) -> void:
	if multiplayer.is_server():
		request_time(seconds)


## Host only: a client asks to change the clock's speed.
@rpc("any_peer", "call_remote", "reliable")
func _request_speed(speed: float) -> void:
	if multiplayer.is_server():
		request_speed(speed)


## Host only: a client asks to hold a weather (or release it, with "").
@rpc("any_peer", "call_remote", "reliable")
func _request_weather(id: String) -> void:
	if multiplayer.is_server():
		request_weather(StringName(id))


func _on_session_state_changed(state: NetworkSession.State) -> void:
	# The host sends the sky; a client sends its batched clock requests.
	set_process(state == NetworkSession.State.HOSTING or state == NetworkSession.State.JOINED)
	_pending_time = NAN
	var was_remote: bool = weather.is_remote
	weather.is_remote = (
			state == NetworkSession.State.JOINED or state == NetworkSession.State.JOINING)
	if was_remote and not weather.is_remote:
		# Back on our own: let the weather change by itself again.
		weather.release()


func _on_session_peer_joined(peer_id: int) -> void:
	if session.get_state() == NetworkSession.State.HOSTING:
		_receive_sky_reliable.rpc_id(peer_id, _make_sky(), true)


func _on_weather_started(_weather: WeatherData) -> void:
	var is_hosting: bool = session.get_state() == NetworkSession.State.HOSTING
	if is_hosting and not multiplayer.get_peers().is_empty():
		_receive_sky_reliable.rpc(_make_sky(), false)
