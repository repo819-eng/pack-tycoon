# SunRays - los rayos de luz que giran detras de un premio.
class_name SunRays
extends Control

const RAYS := 14
const SPEED := 0.25

var color := Color.WHITE
var radius := 620.0
var _turn := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_turn += delta * SPEED
	queue_redraw()


func _draw() -> void:
	var edge := Color(color, 0.0)
	var half := PI / float(RAYS) * 0.5
	for i in RAYS:
		var a := _turn + TAU * float(i) / float(RAYS)
		# Los rayos alternan largo y corto, que es lo que hace que brillen al girar.
		var far := radius * (1.0 if i % 2 == 0 else 0.72)
		draw_polygon(PackedVector2Array([Vector2.ZERO,
				Vector2.from_angle(a - half) * far, Vector2.from_angle(a + half) * far]),
				PackedColorArray([color, edge, edge]))
