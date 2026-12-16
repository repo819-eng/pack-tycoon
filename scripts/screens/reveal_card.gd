# RevealCard - lo que sale cuando un paquete se abre.
#
# El objeto salta del paquete al centro de la pantalla, con rayos del color de su
# rareza, y debajo se lee de arriba abajo lo que importa: que es, en que estado esta
# (la nota PSA en estrellas) y cuanto vale. Los raros traen ademas lluvia de gemas y
# monedas. Es modal: hasta que no se cierra no se puede tocar la mesa.
#
# NO HAY PANEL. Antes todo iba en una ventana con dos columnas de datos y abrir un
# sobre parecia rellenar un formulario; ahora manda el objeto.
#
# Los botones responden desde el primer frame: se abren cientos de sobres por partida
# y ninguna animacion puede hacer esperar.
class_name RevealCard
extends Control

## Que ha decidido el jugador con el objeto: "store" (al inventario), "sell"
## (venderlo) o "later" (cerrar sin decidir, y el objeto se queda en la mesa).
signal resolved(action: String)

const ACTION_STORE := "store"
const ACTION_SELL := "sell"
const ACTION_LATER := "later"

const CX := 960.0
const ART_CENTER := Vector2(CX, 380)
const ART_SIZE := Vector2(448, 448)
const TITLE_Y := 128.0
const NAME_Y := 640.0
const STARS_Y := 706.0
const STATE_Y := 758.0
const VALUE_Y := 832.0
const BUTTONS_Y := 950.0
const BUTTON := Vector2(304, 152)
const STAR := 46.0
## La placa del valor, amarilla con el numero oscuro: es lo que mas se tiene que ver
## despues del objeto.
const VALUE_H := 72.0
const VALUE_BG := Color8(255, 200, 32)

## Cuanto brillan los rayos y cuanto llueve, por rareza.
const RAYS := {"common": 0.16, "rare": 0.42, "epic": 0.55, "legendary": 0.7}
const RAIN := {"rare": 14, "epic": 44, "legendary": 110}
const COUNT_TIME := 0.45

var item: Dictionary = {}
## De donde sale el objeto: el sitio del paquete en la mesa.
var origin := ART_CENTER

var _value: PixelNumber = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rarity_id := str(item.get("rarity", "common"))
	var veil := UIKit.veil(0.84)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	var rays := SunRays.new()
	rays.color = Palette.rarity(rarity_id, float(RAYS.get(rarity_id, 0.2)))
	rays.position = ART_CENTER
	add_child(rays)
	rays.scale = Vector2(0.4, 0.4)
	Motion.to(rays, "grow", rays, "scale", Vector2.ONE, 0.45)

	_build_flash(rarity_id)
	_build_title(rarity_id)
	_build_object()
	_build_state()
	_build_value()
	_build_buttons()
	if RAIN.has(rarity_id):
		Burst.rain(self, ["currency_coin", "rarity_gem_" + rarity_id], RAIN[rarity_id])


func show_item(data: Dictionary) -> void:
	item = data


## Un fogonazo del color de la rareza al romperse el paquete.
func _build_flash(rarity_id: String) -> void:
	var flash := ColorRect.new()
	flash.color = Palette.rarity(rarity_id, 0.5)
	flash.size = Vector2(1920, 1080)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	Motion.to(flash, "fade", flash, "color:a", 0.0, 0.4)


## La rareza, en grande y arriba: es la noticia. Entra creciendo de golpe.
func _build_title(rarity_id: String) -> void:
	var title := UIKit.label_at(str(Palette.RARITY_NAME.get(rarity_id, "COMUN")),
			Vector2(CX, TITLE_Y), Vector2(1400, 100), 84,
			Palette.rarity(rarity_id).lightened(0.25))
	title.pivot_offset = title.size * 0.5
	add_child(title)
	title.scale = Vector2(1.5, 1.5)
	Motion.to(title, "pop", title, "scale", Vector2.ONE, 0.3)


func _build_object() -> void:
	var art := UIKit.image(str(item.get("art", "loot_vinyl")), ART_CENTER, ART_SIZE)
	add_child(art)
	# Sale del sitio del paquete, pequeno y girando, y se planta en el centro.
	art.position = origin - ART_SIZE * 0.5
	art.scale = Vector2(0.4, 0.4)
	art.rotation = -0.6
	var tw := create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(art, "position", ART_CENTER - ART_SIZE * 0.5, 0.34)
	tw.tween_property(art, "scale", Vector2.ONE, 0.34)
	tw.tween_property(art, "rotation", 0.0, 0.34)
	tw.chain().tween_callback(_float.bind(art))

	add_child(UIKit.label_at(str(item.get("name", "OBJETO")), Vector2(CX, NAME_Y),
			Vector2(1200, 60), 42, Palette.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 0, true))


## Ya en el centro, flota despacio.
func _float(art: Control) -> void:
	var tw := art.create_tween().set_loops()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(art, "position:y", art.position.y - 12.0, 1.1)
	tw.tween_property(art, "position:y", art.position.y, 1.1)


## La nota PSA en diez estrellas, y debajo en numero con su estado.
func _build_state() -> void:
	var grade := int(item.get("grade", 1))
	var lit := LootDB.grade_stars(grade)
	for i in 10:
		var star := UIKit.image("grade_star_full" if i < lit else "grade_star_empty",
				Vector2(CX + (float(i) - 4.5) * (STAR + 8.0), STARS_Y), Vector2(STAR, STAR))
		add_child(star)
		if i < lit:
			_light_star(star, float(i) * 0.04)
	var cond: Dictionary = item.get("condition", {})
	add_child(UIKit.label_at("NOTA PSA %d - %s" % [grade, cond.get("name", "BUEN ESTADO")],
			Vector2(CX, STATE_Y), Vector2(900, 30), 21, Palette.CREAM_D))


## Las estrellas ganadas se encienden una detras de otra, de izquierda a derecha.
func _light_star(star: TextureRect, delay: float) -> void:
	star.scale = Vector2.ONE * 1.6
	star.modulate.a = 0.0
	var tw := star.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(star, "scale", Vector2.ONE, 0.2).set_delay(0.15 + delay)
	tw.tween_property(star, "modulate:a", 1.0, 0.1).set_delay(0.15 + delay)


## Lo que vale, en su placa, contando desde cero.
func _build_value() -> void:
	var total := int(item.get("value", 0))
	_value = PixelNumber.new()
	_value.scale_factor = 0.6
	_value.shadow = false
	_value.color = Palette.PRICE
	_value.set_number(total)

	var width := _value.size.x + 120.0
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size = Vector2(width, VALUE_H)
	plate.position = Vector2(CX - width * 0.5, VALUE_Y - VALUE_H * 0.5)
	var sb := SideRow.flat(VALUE_BG)
	sb.border_color = Palette.OUTLINE
	sb.set_border_width_all(6)
	plate.add_theme_stylebox_override("panel", sb)
	add_child(plate)
	add_child(UIKit.square("currency_coin", Vector2(plate.position.x + 44.0, VALUE_Y), 0.11))
	_value.position = Vector2(plate.position.x + 88.0, VALUE_Y - _value.size.y * 0.5)
	add_child(_value)
	create_tween().tween_method(func(v: float) -> void:
		_value.set_number(roundi(v)), 0.0, float(total), COUNT_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## GUARDAR (al inventario) y VENDER (dinero ahora). Debajo, lo que hace la tercera
## salida: cerrar sin elegir deja el objeto en la mesa.
func _build_buttons() -> void:
	var guardar := UIKit.plate_button("GUARDAR", "", Vector2(CX - 176.0, BUTTONS_Y),
			BUTTON, 35)
	guardar.pressed.connect(_store)
	add_child(guardar)
	var vender := UIKit.plate_button("VENDER", "", Vector2(CX + 176.0, BUTTONS_Y),
			BUTTON, 35)
	vender.pressed.connect(_sell)
	add_child(vender)
	add_child(UIKit.label_at("ESPACIO O CLIC PARA DEJARLO EN LA MESA", Vector2(CX, 1050),
			Vector2(1000, 30), 21, Palette.CREAM_D))


# --------------------------------------------------------------------------- #

## Al inventario. Si esta lleno, Game.store() lo vende y avisa el solo.
func _store() -> void:
	_finish(ACTION_STORE)


## Dinero ahora.
func _sell() -> void:
	_finish(ACTION_SELL)


## Cerrar sin elegir: el objeto se queda en la mesa, donde se puede mover y
## vender con un clic, como cualquier otro botin.
func _dismiss() -> void:
	_finish(ACTION_LATER)


func _finish(action: String) -> void:
	resolved.emit(action)
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_dismiss()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_dismiss()
		get_viewport().set_input_as_handled()
