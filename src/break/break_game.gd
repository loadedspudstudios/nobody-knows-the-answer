class_name BreakGame
extends Node
## P18-01: base of every Break Room activity. Host logic lives here; clients only get what they need to draw.
## Lobby only: BreakGames calls host_stop() on all of them the moment a case starts.

var hub: BreakGames
var station: BreakStation  # where this activity's floating text appears


func id() -> String:
	return ""


func verb_ing() -> String:
	return "fun"


func prompt(_key: String, _player: Player) -> String:
	return ""


## Host: someone pressed E on one of this activity's stations.
func host_use(_key: String, _player: Player) -> void:
	pass


## Host: they answered the pick-1-of-3 panel this activity opened with hub.host_ask(). -1 = closed it.
func host_answer(_peer: int, _pick: int) -> void:
	pass


func host_drop(_peer: int) -> void:
	pass


func host_stop() -> void:
	pass


func host_sync(_peer: int) -> void:
	pass


func room() -> BreakRoom:
	return hub.room


func who(peer: int) -> String:
	return Net.display_name(peer)
