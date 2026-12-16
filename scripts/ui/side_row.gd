# SideRow - las piezas de una fila del panel de la izquierda.
#
# Las usan las dos pestanas (los sobres en game.gd y las mejoras en upgrade_list.gd)
# para que una fila mida y responda al raton igual en las dos.
class_name SideRow
extends RefCounted

## De una fila a la siguiente, y lo que mide su tarjeta: entre dos quedan 12 px.
const STEP := 124.0
const CARD := Vector2(440.0, 112.0)
const CARD_X := 12.0
## El dibujo a la izquierda y, a su derecha, el nombre encima del precio.
const ART := Vector2(76.0, 76.0)
const ART_X := 62.0
const TEXT_X := 114.0
const TEXT_DY := 22.0

const BG := Color8(20, 16, 30)
const BG_HOVER := Color8(44, 35, 56)
const EDGE := Color8(48, 38, 56)


static func flat(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	return sb


## La tarjeta de una fila. `mid` es el centro de la fila en la lista.
static func card(mid: float) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = CARD
	p.position = Vector2(CARD_X, mid - CARD.y * 0.5)
	var sb := flat(BG)
	sb.border_color = EDGE
	sb.set_border_width_all(4)
	p.add_theme_stylebox_override("panel", sb)
	return p


## La zona de clic de una fila: la tarjeta entera. PASS y no STOP, para que la
## rueda del raton llegue a la lista que hay detras.
static func button(list: Control, mid: float, tooltip: String = "") -> Button:
	var b := UIKit.hit_area(list, Rect2(
			Vector2(CARD_X, mid - STEP * 0.5), Vector2(CARD.x, STEP)), tooltip)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


## La respuesta al raton: se enciende la tarjeta y crece el dibujo. El filete sale
## dorado si te llega el dinero (`can_pay`) y rojizo si no, antes de gastar el clic.
##
## Crece el DIBUJO y no el boton, para que la zona de clic no se mueva.
static func hover(b: Button, panel: Panel, art: TextureRect, can_pay: Callable) -> void:
	var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
	b.mouse_entered.connect(func() -> void:
		Motion.to(panel, "edge", sb, "border_color",
				Palette.GOLD_L if can_pay.call() else Palette.RUST_L)
		Motion.to(panel, "bg", sb, "bg_color", BG_HOVER)
		Motion.to(art, "scale", art, "scale", Vector2.ONE * 1.12))
	b.mouse_exited.connect(func() -> void:
		Motion.to(panel, "edge", sb, "border_color", EDGE)
		Motion.to(panel, "bg", sb, "bg_color", BG)
		Motion.to(art, "scale", art, "scale", Vector2.ONE))
	b.button_down.connect(func() -> void:
		Motion.to(art, "scale", art, "scale", Vector2.ONE * 0.92, 0.06))
	b.button_up.connect(func() -> void:
		Motion.to(art, "scale", art, "scale",
				Vector2.ONE * (1.12 if b.is_hovered() else 1.0)))


## Una lista con scroll y la barra con los colores del juego: fina y atenuada, que
## es una ayuda y no lo mas llamativo de la pantalla.
static func scroll(rect: Rect2, height: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.position = rect.position
	s.size = rect.size
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var list := Control.new()
	list.name = "List"
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.custom_minimum_size = Vector2(0.0, height)
	s.add_child(list)
	var bar := s.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(10.0, 0.0)
	bar.add_theme_stylebox_override("scroll", flat(Color(0.02, 0.015, 0.04, 0.45)))
	bar.add_theme_stylebox_override("grabber", flat(Color(Palette.GOLD_D, 0.7)))
	bar.add_theme_stylebox_override("grabber_highlight", flat(Color(Palette.GOLD, 0.9)))
	bar.add_theme_stylebox_override("grabber_pressed", flat(Palette.GOLD_XL))
	return s
