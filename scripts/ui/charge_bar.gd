# ChargeBar - una barra que se llena: la espera de un paquete (debajo de su dibujo)
# y el nivel de un sobre (en su fila de la lista).
#
# Aqui hubo un anillo alrededor del paquete, y tapaba la mesa con un circulo mas
# grande que la caja. La barra dice lo mismo sin ponerse detras ni encima de nada.
class_name ChargeBar
extends Control

const EDGE := 3.0

var progress := 0.0:
	set(v):
		progress = clampf(v, 0.0, 1.0)
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.OUTLINE)
	var inner := Rect2(Vector2.ONE * EDGE, size - Vector2.ONE * EDGE * 2.0)
	draw_rect(inner, Palette.NIGHT_LL)
	inner.size.x *= progress
	draw_rect(inner, Palette.LEVEL)
	# El filo de luz de arriba, para que se lea como una barra llena y no plana.
	inner.size.y = 2.0
	draw_rect(inner, Palette.LEVEL.lightened(0.45))
