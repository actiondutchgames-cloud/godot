class_name OpenableComponent
extends Node
## Component: something that opens and closes, like a door or a gate.
##
## Holds whether it is open and animates open_amount from 0 (closed) to 1
## (open) over open_duration. It doesn't draw or block anything itself: the
## entity connects its signals to a view (open_amount_changed) and to whatever
## blocks the way (opened, closing_started). Variants that open differently
## (slide, fade, change scene) can extend this class.

## Emitted when it starts opening.
signal opening_started
## Emitted when it is fully open. The way through is clear from here on.
signal opened
## Emitted when it starts closing. The way through should be blocked from here.
signal closing_started
## Emitted when it is fully closed.
signal closed
## Emitted every frame while it moves, and once when set up.
signal open_amount_changed(amount: float)

## Seconds to open or close fully.
@export var open_duration: float = 0.25
@export var is_open_at_start: bool = false

## True once open() is called, until close() is called. Opening counts as open.
var is_open: bool = false
## How far open it is drawn: 0 closed, 1 open.
var open_amount: float = 0.0


func _ready() -> void:
	is_open = is_open_at_start
	open_amount = 1.0 if is_open else 0.0
	set_process(false)
	open_amount_changed.emit.call_deferred(open_amount)


func _process(delta: float) -> void:
	var target: float = 1.0 if is_open else 0.0
	open_amount = move_toward(open_amount, target, delta / maxf(open_duration, 0.001))
	open_amount_changed.emit(open_amount)
	if open_amount != target:
		return
	set_process(false)
	if is_open:
		opened.emit()
	else:
		closed.emit()


## Starts opening. Does nothing if already open or opening.
func open() -> void:
	if is_open:
		return
	is_open = true
	set_process(true)
	opening_started.emit()


## Starts closing. Does nothing if already closed or closing.
func close() -> void:
	if not is_open:
		return
	is_open = false
	set_process(true)
	closing_started.emit()


## Opens if closed, closes if open.
func toggle() -> void:
	if is_open:
		close()
	else:
		open()
