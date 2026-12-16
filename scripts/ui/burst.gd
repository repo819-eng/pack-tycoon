# Burst - un punado de cuadraditos que saltan: trozos de caja o chispas de venta.
#
# Son cuadrados planos y no un sprite, como los puntos de nivel de la tienda: a
# este tamano un pixel de arte ES un cuadrado. Se borra solo al terminar.
class_name Burst
extends RefCounted

const LIFE := 0.5
const COIN_SCALE := 0.1


static func pop(parent: Node, at: Vector2, color: Color, amount: int,
		speed: float = 260.0) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = amount
	p.lifetime = LIFE
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 75.0
	p.gravity = Vector2(0.0, 900.0)
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.scale_amount_min = 6.0
	p.scale_amount_max = 12.0
	p.color = color
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.emitting = true


## Monedas que saltan de `at` y vuelan hasta `goal` (el contador del dinero).
## `on_arrive` se llama al llegar cada una, que es lo que hace latir el contador.
static func coins(parent: Node, at: Vector2, goal: Vector2, amount: int,
		on_arrive: Callable) -> void:
	for i in amount:
		var coin := UIKit.square("currency_coin", at, COIN_SCALE)
		parent.add_child(coin)
		var half := coin.size * 0.5
		var jump := at + Vector2.from_angle(randf_range(-PI, 0.0)) \
				* randf_range(50.0, 130.0)
		var tw := coin.create_tween()
		tw.tween_property(coin, "position", jump - half, 0.18) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(coin, "position", goal - half, 0.38) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT) \
				.set_delay(float(i) * 0.03)
		tw.tween_callback(on_arrive)
		tw.tween_callback(coin.queue_free)
