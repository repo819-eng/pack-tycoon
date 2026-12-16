# TrashCan - la papelera de la esquina de la mesa.
#
# El cubo y la tapa son dos sprites: la tapa se levanta cuando se le acerca algo y
# cae de golpe cuando se lo traga. Lo que se tira (y lo que paga) lo decide game.gd;
# aqui solo esta el dibujo.
class_name TrashCan
extends Control

## 8 px por pixel de arte, el mismo grano que la mesa y lo que hay encima.
const BODY := Vector2(224, 240)
const LID := Vector2(224, 96)
const LID_Y := -16.0
const SIGN := Rect2(52, 132, 120, 44)
## El color de cada nivel: se ve de un vistazo lo mejorada que esta.
const TINTS: Array[Color] = [
	Color(0.45, 0.45, 0.55), Color.WHITE, Color(0.72, 1.12, 0.85),
	Color(0.72, 0.98, 1.3), Color(1.12, 0.78, 1.3), Color(1.5, 1.2, 0.62),
]

var _lid: TextureRect
var _metal: Control
var _sign: Label
var _open := false


func _init() -> void:
	size = BODY
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = Vector2(BODY.x * 0.5, BODY.y)
	_metal = Control.new()
	_metal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_metal)
	_metal.add_child(UIKit.image("ui_trash_body", BODY * 0.5, BODY))
	_lid = UIKit.image("ui_trash_lid", Vector2(LID.x * 0.5, LID_Y + LID.y * 0.5), LID)
	# Gira por su borde derecho, como si tuviera ahi la bisagra.
	_lid.pivot_offset = Vector2(LID.x * 0.9, LID.y * 0.85)
	_metal.add_child(_lid)

	_sign = UIKit.label_at("", SIGN.get_center(), SIGN.size, 28, Palette.CREAM)
	var plate := SideRow.flat(Palette.NIGHT_D)
	plate.border_color = Palette.OUTLINE
	plate.set_border_width_all(4)
	_sign.add_theme_stylebox_override("normal", plate)
	add_child(_sign)


## El cartel: lo que devuelve, o lo que cuesta si todavia no se tiene.
func show_level(level: int) -> void:
	_metal.modulate = TINTS[clampi(level, 0, TINTS.size() - 1)]
	_sign.text = "%d %%" % roundi(Game.trash_rate() * 100.0) if level > 0 \
			else PixelNumber.format(Game.trash_cost())
	_sign.add_theme_color_override("font_color",
			Palette.LEVEL if level > 0 else Palette.CREAM_D)


func set_open(open: bool) -> void:
	if open == _open:
		return
	_open = open
	Motion.to(_lid, "lid", _lid, "rotation", deg_to_rad(38.0 if open else 0.0))
	Motion.to(_lid, "lid_y", _lid, "position:y", LID_Y - (26.0 if open else 0.0))


## Se traga un dibujo: `ghost` vuela a la boca encogiendose, la tapa cae de golpe y
## el cubo se aplasta un momento. Se queda con el nodo y lo borra.
func swallow(ghost: Control) -> void:
	set_open(true)
	var mouth := global_position + Vector2(BODY.x * 0.5, 66.0)
	var tw := ghost.create_tween().set_parallel(true)
	tw.tween_property(ghost, "position", mouth - ghost.size * 0.5, 0.28) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(ghost, "scale", Vector2(0.3, 0.3), 0.28)
	tw.tween_property(ghost, "rotation", 1.2, 0.28)
	tw.chain().tween_callback(ghost.queue_free)
	tw.tween_callback(_slam)


func _slam() -> void:
	set_open(false)
	scale = Vector2(1.1, 0.88)
	Motion.to(self, "slam", self, "scale", Vector2.ONE, 0.28)
	Burst.pop(get_parent(), global_position + Vector2(BODY.x * 0.5, 50.0),
			Palette.CREAM_D, 10, 300.0)
