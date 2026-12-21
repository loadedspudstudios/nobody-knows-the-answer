extends Node
## P1-03: the session state machine. Lives on the host, replicated as one enum.
## The office is never unloaded; states are overlays on top of it.

signal state_changed(new_state: State, old_state: State)

enum State { LOBBY, VOTE, REVEAL, BRIEFING, INVESTIGATION, RESULTS }

const TRANSITIONS: Dictionary = {
	State.LOBBY: [State.VOTE],
	State.VOTE: [State.LOBBY, State.REVEAL],
	State.REVEAL: [State.BRIEFING],
	State.BRIEFING: [State.INVESTIGATION],
	State.INVESTIGATION: [State.RESULTS],
	State.RESULTS: [State.LOBBY],
}

var state: State = State.LOBBY


static func state_name(s: State) -> String:
	return State.keys()[s]


func can_transition(to: State) -> bool:
	return to in TRANSITIONS[state]


## Host only. Returns false if the move isn't allowed from the current state.
func request_state(to: State) -> bool:
	if not multiplayer.is_server() or not can_transition(to):
		return false
	_apply.rpc(to)
	return true


## Host only: P16-04 jumps straight from the lobby into the investigation when a crashed case is resumed.
func host_resume_investigation() -> void:
	if multiplayer.is_server() and state == State.LOBBY:
		_apply.rpc(State.INVESTIGATION)


func sync_to_peer(peer_id: int) -> void:
	_apply.rpc_id(peer_id, state)


func reset() -> void:
	var old := state
	state = State.LOBBY
	if old != state:
		state_changed.emit(state, old)


@rpc("authority", "call_local", "reliable")
func _apply(to: int) -> void:
	var old := state
	state = to as State
	if old != state:
		state_changed.emit(state, old)
