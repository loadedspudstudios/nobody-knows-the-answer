class_name BreakStation
extends Fixture
## Phase 18: something in the Break Room you press E on. The activity decides what the prompt says and what happens.

var game: BreakGame
var key: String = ""


func get_prompt(player: Player) -> String:
	if not game.hub.is_open():
		return game.hub.closed_line(game.verb_ing())
	return game.prompt(key, player)


func host_interact(player: Player) -> void:
	if game.hub.is_open():
		game.host_use(key, player)


## Host: a line of floating text over this thing, for everyone nearby.
func say(text: String) -> void:
	_show_line.rpc(text)
