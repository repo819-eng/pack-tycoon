# ChargeBar - la barra de la espera de un paquete, debajo de su dibujo.
#
# Aqui hubo un anillo alrededor del paquete, y tapaba la mesa con un circulo mas
# grande que la caja. La barra dice lo mismo sin ponerse detras ni encima de nada.
class_name ChargeBar
extends Control

const EDGE := 4.0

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
