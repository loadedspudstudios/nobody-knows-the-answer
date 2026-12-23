class_name NamePlate
extends StaticBody3D
## P28-09/10: your name on the desk you claimed, where the plain role plate was. Its owner presses the button on top to
## call everything they own back from wherever the others took it.

var desk: String = ""
var _name: Label3D
var _under: Label3D


static func make(desk_id: String, under: String) -> NamePlate:
	var n := NamePlate.new()
	n.name = "NamePlate"
	n.desk = desk_id
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.42, 0.075, 0.062)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.0375
	n.add_child(col)
	n.add_child(Toon.model("PROP_NamePlate"))
	n._name = n._line(66, Vector3(0, 0.036, 0.0195))
	n._under = n._line(20, Vector3(0, 0.011, 0.0320))
	n._under.text = under
	n.show_owner(0)
	return n


func _line(size: int, at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.font_size = size
	l.pixel_size = 0.0007
	l.outline_size = 0
	l.modulate = Look.INK
	l.position = at
	l.rotation.x = -0.53
	add_child(l)
	return l


func show_owner(peer: int) -> void:
	visible = peer != 0
	collision_layer = 1 if visible else 0
	if visible:
		_name.text = Net.display_name(peer)
		_name.font_size = mini(66, int(900.0 / maxi(_name.text.length(), 1)))


func _items() -> DeskItems:
	return DeskItems.of(self)


func get_prompt(player: Player) -> String:
	var owner_id := _items().owner_of(desk)
	if player.ghost or player.is_holding():
		return ""
	return "[E] Call your things back" if owner_id == player.peer_id else "%s's desk" % Net.display_name(owner_id)


func host_interact(player: Player) -> void:
	if _items().owner_of(desk) == player.peer_id and not player.ghost:
		_items().host_call_back(player.peer_id)
