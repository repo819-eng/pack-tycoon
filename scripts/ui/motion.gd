# Motion - las animaciones cortas de la interfaz, todas en un sitio.
#
# Existe para que los botones, los paneles y los objetos de la mesa respondan al
# raton con los mismos tiempos y la misma curva. Todo dura menos de 0,3 s y sale
# deprisa y frena (EASE_OUT): una interfaz que tarda en arrancar parece lenta.
#
# Cada animacion se guarda en su nodo con un nombre (`key`). Si llega otra igual
# antes de que acabe, la vieja se corta y la nueva sigue desde donde estaba: sin
# eso, pasar el raton deprisa por una lista deja dos tweens peleando.
class_name Motion
extends RefCounted

const FAST := 0.12
const ENTER := 0.2
const HOVER_SCALE := 1.05
const HOVER_LIGHT := Color(1.15, 1.15, 1.15)
const PRESS_DARK := Color(0.82, 0.82, 0.82)


## Lleva `prop` de `target` hasta `value`. `owner` es el nodo que guarda el tween
## (y con el que muere); `target` puede ser un recurso, como un StyleBox.
static func to(owner: Node, key: String, target: Object, prop: String,
		value: Variant, time: float = FAST) -> void:
	if not is_instance_valid(owner) or not owner.is_inside_tree():
		return
	_stop(owner, key)
	var tw := owner.create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, prop, value, time)
	owner.set_meta("motion_" + key, tw)


## Hace que un boton crezca un poco y se aclare al pasar el raton.
##
## Al pulsar NO encoge, solo se oscurece: encoger el boton mueve tambien su zona
## de clic, y un clic en el borde se quedaria fuera justo al soltar.
static func hover(b: Button, plate: CanvasItem = null) -> void:
	b.mouse_entered.connect(func() -> void:
		point(b)
		if b.disabled:
			return
		to(b, "scale", b, "scale", Vector2.ONE * HOVER_SCALE)
		if plate != null:
			to(b, "light", plate, "modulate", HOVER_LIGHT))
	b.mouse_exited.connect(func() -> void:
		to(b, "scale", b, "scale", Vector2.ONE)
		if plate != null:
			to(b, "light", plate, "modulate", Color.WHITE))
	if plate != null:
		b.button_down.connect(func() -> void:
			to(b, "light", plate, "modulate", PRESS_DARK, 0.05))
		b.button_up.connect(func() -> void:
			to(b, "light", plate, "modulate",
					HOVER_LIGHT if b.is_hovered() else Color.WHITE))


## La mano del raton, solo si el boton se puede pulsar.
static func point(b: Button) -> void:
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW if b.disabled \
			else Control.CURSOR_POINTING_HAND


## Un panel que entra: aparece y crece desde casi su tamano (nunca desde cero).
static func enter(panel: Control) -> void:
	panel.pivot_offset = Vector2(960, 540)
	panel.scale = Vector2.ONE * 0.96
	panel.modulate.a = 0.0
	to(panel, "enter_scale", panel, "scale", Vector2.ONE, ENTER)
	to(panel, "enter_alpha", panel, "modulate:a", 1.0, ENTER * 0.7)


## Una pieza que entra desde un poco mas arriba, con su turno (`delay`).
static func drop_in(c: Control, delay: float) -> void:
	var y := c.position.y
	c.position.y = y - 16.0
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position:y", y, 0.3).set_delay(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(delay)


## Un latido: salta a `peak` y vuelve a su tamano.
static func pulse(c: Control, peak: float) -> void:
	if not c.is_inside_tree():
		return
	c.scale = Vector2.ONE * peak
	to(c, "pulse", c, "scale", Vector2.ONE, 0.22)


## Una sacudida corta alrededor del sitio de reposo (`home`).
static func shake(c: Control, home: Vector2, strength: float) -> void:
	if not c.is_inside_tree():
		return
	_stop(c, "shake")
	var tw := c.create_tween()
	for i in 4:
		var power := strength * (1.0 - float(i) / 4.0)
		tw.tween_property(c, "position", home + Vector2.from_angle(randf() * TAU) * power,
				0.035)
	tw.tween_property(c, "position", home, 0.035)
	c.set_meta("motion_shake", tw)


## Un destello: se enciende de golpe y vuelve a su color.
static func flash(c: CanvasItem) -> void:
	if not c.is_inside_tree():
		return
	c.modulate = Color(1.6, 1.6, 1.6)
	to(c, "flash", c, "modulate", Color.WHITE, 0.3)


static func _stop(owner: Node, key: String) -> void:
	if not owner.has_meta("motion_" + key):
		return
	var old := owner.get_meta("motion_" + key) as Tween
	if old != null and old.is_valid():
		old.kill()
