# Game - la pantalla de juego.
#
# Aqui esta el bucle entero:
#   1. se compra un sobre en la COLUMNA DE LA IZQUIERDA y cae en la mesa
#   2. se le hace clic y se espera (los items acortan la espera)
#   3. sale la tarjeta de revelado
#   4. el objeto cae en la mesa y se vende
#
# La mesa tiene tope de 8 elementos, que es el "limite maximo de elementos
# simultaneos" del Idea.pdf. Cuando esta llena no se puede comprar mas.
#
# Los sobres se compran aqui y no en la tienda a proposito: abrir y comprar es
# el 90 % de lo que se hace en una partida, y tener que abrir un panel para
# comprar el siguiente sobre convierte cada ciclo en tres clics de mas.
extends Control

const SHOP_SCENE := preload("res://scenes/ShopPanel.tscn")
const REVEAL_SCENE := preload("res://scenes/RevealCard.tscn")
const SETTINGS_SCENE := preload("res://scenes/SettingsPanel.tscn")
const AUTO_BUY_SCENE := preload("res://scenes/AutoBuyPanel.tscn")
const LOCKER_SCENE := preload("res://scenes/LockerPanel.tscn")
const REBIRTH_SCENE := preload("res://scenes/RebirthPanel.tscn")

## La tira de abajo, debajo de la mesa: LA VITRINA. Antes eran los diez huecos
## del inventario, que ahora vive en su panel (ver LockerPanel) junto al armario.
##
## Lo que se enseña aqui es lo que hay EXPUESTO, que es la informacion que hacia
## falta tener a la vista mientras se juega: los cuatro bonus del armario
## (dano, velocidad, dinero y rebirth) estan puestos justo por esto, asi que
## saber que hay dentro sin abrir nada es parte de la partida. Del inventario, en
## cambio, no hay nada que mirar mientras se abre: se vacia en su panel.
##
## Los huecos empiezan donde la mesa; la papelera se queda con la otra esquina.
const LOCK_X0 := 608.0
const LOCK_STEP := 132.0
const LOCK_Y := 988.0
const LOCK_SIDE := 128.0
## La papelera, debajo de la esquina derecha de la mesa: se le arrastra encima lo
## que no se quiere. Los sobres devuelven una parte (Game.trash_refund) y el botin
## se vende por lo que vale.
const TRASH_RECT := Rect2(1696, 884, 192, 188)
const TRASH_ART := Vector2(136, 136)

## EL PANEL DE LA IZQUIERDA. Todo lo que se COMPRA o se CONSULTA vive aqui, de
## arriba abajo: el dinero, lo que falta para el rebirth, las dos pestanas (sobres
## y mejoras), la lista y las dos puertas grandes (armario y rebirth). A la derecha
## queda la mesa con lo que se hace SOBRE ella y los ajustes en su esquina.
##
## Antes estaba repartido entre una barra de ocho cosas arriba, la columna y una
## chapa abajo, y habia que buscar cada cosa en un sitio distinto.
const SIDE := Rect2(0, 0, 512, 1080)
const SIDE_HEAD := Rect2(12, 12, 488, 88)
const SIDE_BAR := Rect2(12, 108, 488, 32)
## La meta es del rebirth, y va en su morado.
const GOAL := Color8(96, 52, 140)
const GOAL_READY := Color8(150, 84, 206)
const TAB_SIZE := Vector2(240, 48)
const TAB_Y := 152.0
const TAB_ON := Color8(38, 112, 144)
enum Tab { PACKS, ITEMS }

## Las dos puertas del pie del panel, del mismo tamano.
const SIDE_BTN_W := 256.0
const LOCK_BTN_CENTER := Vector2(130, 1014)
## El rebirth se hace JUGANDO (el requisito es el dinero que tienes), y por eso su
## chapa esta aqui y no en el menu.
const REBIRTH_CENTER := Vector2(382, 1014)

## El cerdito que marca las monedas de rebirth en la barra, pegado al dinero.
##
## A 0.17, que es la MISMA escala de la moneda del contador: la tinta del cerdito
## (406x448 de un lienzo de 512) sale a 69x76 px y la de la moneda (448x448) a
## 76x76, asi que los dos se ven del mismo tamano. A 0.12 media 49 px y al lado de
## la moneda de verdad se leia como un icono de segunda fila.
##
## LA X NO ES FIJA: se pega al numero del dinero alli donde acaba (ver
## _coloca_monedas_rebirth()). Antes estaba clavada en 458, o sea a la derecha del
## hueco que el dinero PUEDE llegar a ocupar: con 500 en el contador el cerdito
## flotaba a 210 px del ultimo digito, solo en medio de la barra.
const REBIRTH_COIN_SCALE := 0.17
## Aire entre el ultimo digito del dinero y el cerdito, y entre el cerdito y su
## numero.
const REBIRTH_COIN_GAP := 14.0
const REBIRTH_COINS_GAP := 8.0
## El numero de monedas: mas pequeno que el del dinero, que es el que se mira
## todo el rato. Cabe en dos cifras sin encogerse.
const REBIRTH_COUNT_SCALE := 0.40
const REBIRTH_COUNT_MAX_W := 44.0
## Donde empieza el contador del dinero y cuanto puede crecer antes de encogerse.
## 232: a su derecha todavia tienen que caber el cerdito y su numero sin salirse de
## la cabecera del panel.
const MONEY_X := 104.0
## La moneda del contador, que es a donde vuelan las monedas de una venta.
const COIN_CENTER := Vector2(60, 56)
## La altura a la que va todo lo de la barra de encima de la mesa.
const TOP_Y := 56.0
const MONEY_MAX_W := 232.0

## La mesa: donde caen los objetos. Es el rectangulo ENTERO de la superficie
## (el mismo que ocupa el sprite bg_table), y de ahi para dentro se recorta
## todo: el sitio donde nace un objeto, hasta donde se puede arrastrar y por
## donde se pasea. 1344 y 752 son multiplos de 8, que es lo que mide un pixel de
## arte de la mesa, para que el sprite no se deforme al dibujarlo: el fondo se
## genera con estas MISMAS medidas (tools/make_background.py, TABLE_W/TABLE_H),
## asi que si cambia una hay que cambiar la otra y volver a generarlo.
##
## La mesa empieza donde acaba el panel de la izquierda (ver SIDE).
const TABLE_RECT := Rect2(544, 116, 1344, 752)

## La ventana de la lista, entre las pestanas y el pie del panel. Dentro van los
## doce sobres agrupados en tres catalogos, y lo que no cabe se baja con la rueda.
const PACK_ZONE := Rect2(16, 212, 480, 732)
## Alto de fila. Es el de SideRow, que comparten las dos pestanas.
const PACK_ROW_STEP := SideRow.STEP
## Los catalogos: cuatro sobres cada uno, con su rotulo arriba y su color.
const CATALOG_SIZE := 4
const CATALOG_HEAD := 44.0
const CATALOG_GAP := 12.0
const CATALOG_STEP := CATALOG_HEAD + CATALOG_SIZE * PACK_ROW_STEP + CATALOG_GAP
const CATALOGS := [
	{"name": "CATALOGO BASICO", "color": Color8(40, 72, 120)},
	{"name": "CATALOGO ORO", "color": Color8(150, 92, 12)},
	{"name": "CATALOGO LUJO", "color": Color8(74, 52, 120)},
]
## El hueco del dibujo: el sobre se escala por su DIBUJO hasta tocarlo (ver
## UIKit.fit_art), asi los cuatro tipos se ven del mismo tamano.
const PACK_ART_BOX := SideRow.ART
## El nombre va encima del precio, los dos a la derecha del dibujo. A 21 el mas
## largo ("ELECTRONICA LUJO", 16 caracteres) mide 336 y entra.
const PACK_NAME_BOX := Vector2(344, 28)
## La chapita del precio. ALTA A PROPOSITO: la cinta solo pinta una banda en medio
## (ver PACK_TAG_INK) y el numero tiene que caber en la banda.
const PACK_TAG_SIZE := Vector2(212, 52)
const PACK_TAG_X := SideRow.TEXT_X + 100.0
const LEVEL_X := 316.0
const LEVEL_W := 124.0
## Fraccion del alto de la chapa que ocupa su BANDA BLANCA de verdad.
##
## No es 1: el sprite de la cinta (ui_tag_price) deja arriba y abajo un borde que
## se desvanece, y sobre el fondo negro eso no se lee como banda blanca. Medido
## sobre una captura (bbox de los pixeles claros contra el alto con el que se
## dibuja), la banda util es un 59 %. La usa el smoke test para comprobar que el
## numero cabe DENTRO de la banda, que es otra cosa que caber en el hueco del
## sprite: con la chapa baja el precio cabia en el sprite y se salia de la banda.
const PACK_TAG_INK := 0.59

## Cada cuanto se prueban sitios para colocar un objeto nuevo, y cuanto aire
## tiene que quedar entre las cajas. Ver _free_spot().
const SPOT_STEP := 32.0
## Las cajas son de 300x340 y el dibujo de dentro de 256x256, asi que 16 px de
## hueco entre cajas son 44 px de aire a la vista. Con este paso y este hueco los
## OCHO objetos que caben en la mesa entran sin pisarse.
const SPOT_PAD := 16.0

## Cada cuanto se aplica el dano de los Pinchos a la mesa (segundos).
const SPIKE_TICK := 0.25

var _table: Control
var _fx: Control
var _coin: TextureRect
var _money: PixelNumber
## El dinero del ultimo repintado, para saber si ha subido.
var _last_money := 0
## El contador de monedas de rebirth de la barra: el cerdito y, a su derecha, el
## numero. Es la unica moneda del juego que no se gasta, asi que se lee de reojo
## mientras se juega. El cerdito se guarda para poder moverlo: va pegado al
## dinero, y el dinero cambia de ancho (ver _coloca_monedas_rebirth).
var _rebirth_coin: TextureRect
var _rebirth_count: PixelNumber
var _table_label: Label
var _locker_label: Label
var _locker_slots: Array = []
var _elements: Array = []
## Las celdas de la columna de sobres, para poder repintarlas (precio,
## apagado si no te llega y GRATIS en el gratuito).
var _pack_cells: Array = []
var _pack_name_size := 21
## La ventana de la columna de sobres: es lo que se mueve con la rueda.
var _pack_scroll: ScrollContainer = null
## La pestana MEJORAS y los dos botones que cambian de pestana.
var _items: UpgradeList = null
var _tabs: Array[Button] = []
## La barra de lo que falta para el rebirth.
var _goal_fill: ColorRect = null
var _goal_label: Label = null
var _trash_art: TextureRect = null
var _trash_label: Label = null
var _shop: ShopPanel = null
var _settings: SettingsPanel = null
var _auto_buy_panel: AutoBuyPanel = null
var _locker: LockerPanel = null
var _rebirth: RebirthPanel = null
var _reveal: RevealCard = null
var _auto_open_btn: Button = null
var _auto_buy_btn: Button = null
var _rebirth_btn: Button = null
var _sell_btn: Button = null
var _rng := RandomNumberGenerator.new()

## Los paquetes que el jugador ha empezado a abrir y que siguen en la mesa.
##
## Es el "turno": el paquete que se empieza NO se suelta hasta que se rompe o
## sale de la mesa, y el cupo de cuantos caben aqui a la vez es el de la mesa
## (ver LootDB.open_count()). Un clic arranca un solo paquete (el pulsado), no
## varios: ver _on_open_requested().
var _worked: Array = []

var _buy_timer := 0.0
var _spike_timer := 0.0
## Cuanto lleva cada botin quieto en la mesa, en segundos, para la mejora MESA
## LIMPIA. Se lleva por elemento y no se le pregunta al elemento porque el reloj
## es de la pantalla: el objeto no sabe si el jugador esta mirando su ficha o
## comprando, y los dos son motivos para no venderlo.
var _loot_age := {}


func _ready() -> void:
	_rng.randomize()
	add_child(UIKit.image("bg_menu_backroom", Vector2(960, 540), Vector2(1920, 1080)))

	# El orden de add_child es el orden de capas: primero lo que va detras.
	_build_table_area()
	_build_side()

	_table = Control.new()
	_table.name = "Table"
	_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_table)

	_fx = Control.new()
	_fx.name = "Fx"
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)

	_build_top_bar()
	_build_locker()
	_build_trash()

	Game.money_changed.connect(_on_money_changed)
	# La tira de abajo se repinta con las DOS senales: con los objetos expuestos
	# (locker_changed) y con los niveles comprados (items_changed), porque un
	# nivel mas de armario son huecos nuevos que dejan de estar apagados. Sin la
	# segunda, comprar el armario no se notaba hasta el siguiente objeto expuesto.
	Game.locker_changed.connect(_refresh_locker)
	Game.items_changed.connect(_refresh_locker)
	Game.items_changed.connect(_refresh_top)
	# El Dolar cambia el PRECIO de los sobres, no solo el nivel de un item: la
	# columna de la izquierda tiene que seguir diciendo lo que se cobra.
	Game.items_changed.connect(_refresh_packs)
	Game.open_requested.connect(_on_open_requested)
	Game.settings_changed.connect(_refresh_top)
	Game.items_changed.connect(_items.refresh)
	Game.items_changed.connect(_refresh_trash)
	_refresh_trash()
	_show_tab(Tab.PACKS)
	_refresh_locker()
	_refresh_top()
	_last_money = Game.money
	_on_money_changed(Game.money)


# --------------------------------------------------------------------------- #
# Montaje
# --------------------------------------------------------------------------- #

func _build_table_area() -> void:
	# La mesa. Antes esto era una franja oscura con ocho ranuras fijas en
	# rejilla, y los objetos caian siempre en las mismas casillas. Ahora es una
	# superficie (sprite generado con tools/make_background.py --table) y los
	# objetos caen donde quieren y se pueden mover.
	add_child(UIKit.image("bg_table", TABLE_RECT.get_center(), TABLE_RECT.size))

	var line := ColorRect.new()
	line.color = Color(Palette.GOLD_D, 0.55)
	line.position = Vector2(TABLE_RECT.position.x, 876)
	line.size = Vector2(TABLE_RECT.size.x, 4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)


## El panel de la izquierda, de arriba abajo. El dinero y las chapas del pie se
## pintan despues, con la barra (ver _build_top_bar): las monedas de una venta
## vuelan por encima de este panel y por debajo del contador.
func _build_side() -> void:
	# FONDO OPACO: sobre las monedas y las baldas de la trastienda los nombres y
	# los precios no se leian.
	var backdrop := _rect(SIDE, Color(0.02, 0.015, 0.04, 1.0))
	backdrop.name = "PackBackdrop"
	var edge := _rect(Rect2(SIDE.end.x, 0, 4, SIDE.size.y), Color(Palette.GOLD_D, 0.7))
	edge.name = "PackEdge"
	_rect(SIDE_HEAD, Palette.NIGHT_LL)

	_rect(SIDE_BAR, Palette.NIGHT_LL)
	_goal_fill = _rect(SIDE_BAR, GOAL)
	_goal_label = UIKit.label_at("", SIDE_BAR.get_center(), SIDE_BAR.size, 21,
			Palette.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 0)
	add_child(_goal_label)

	for tab in [[Tab.PACKS, "SOBRES"], [Tab.ITEMS, "MEJORAS"]]:
		_tabs.append(_build_tab(int(tab[0]), str(tab[1])))
	_build_packs()
	_items = UpgradeList.new(PACK_ZONE)
	add_child(_items.view)


func _rect(r: Rect2, color: Color) -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _build_tab(tab: int, text: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size = TAB_SIZE
	b.position = Vector2(SIDE_HEAD.position.x + float(tab) * (TAB_SIZE.x + 8.0), TAB_Y)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_child(UIKit.label_at(text, TAB_SIZE * 0.5, TAB_SIZE, 21, Palette.CREAM,
			HORIZONTAL_ALIGNMENT_CENTER, 0))
	b.pressed.connect(func() -> void:
		Sound.click()
		_show_tab(tab))
	add_child(b)
	return b


## Cambia de pestana: la elegida va en azul y la otra apagada.
func _show_tab(tab: int) -> void:
	_pack_scroll.visible = tab == Tab.PACKS
	_items.view.visible = tab == Tab.ITEMS
	for i in _tabs.size():
		var on := i == tab
		var color := TAB_ON if on else Palette.NIGHT_LL
		_tabs[i].add_theme_stylebox_override("normal", SideRow.flat(color))
		_tabs[i].add_theme_stylebox_override("pressed", SideRow.flat(color))
		_tabs[i].add_theme_stylebox_override("hover", SideRow.flat(color.lightened(0.12)))
		(_tabs[i].get_child(0) as Label).modulate = Color.WHITE if on \
				else Color(0.65, 0.65, 0.7)


## La lista de sobres: tres catalogos de cuatro, uno debajo de otro. Comprar es el
## 90 % de la partida, asi que se hace de un clic y sin abrir ningun panel.
func _build_packs() -> void:
	_pack_scroll = SideRow.scroll(PACK_ZONE, CATALOG_STEP * CATALOGS.size())
	add_child(_pack_scroll)
	# Las filas cuelgan de la LISTA y no de la pantalla: si no, al hacer scroll se
	# quedarian quietas.
	var list := _pack_scroll.get_child(0) as Control

	# Un solo tamano para los doce nombres, y manda el mas largo: con uno por fila
	# la columna se leeria como un fallo en vez de como una lista.
	var nombres: Array = []
	for i in LootDB.pack_count():
		nombres.append(LootDB.pack_at(i)["name"])
	_pack_name_size = UIKit.row_size(nombres, PACK_NAME_BOX.x, 21)

	for c in CATALOGS.size():
		_build_catalog(list, CATALOGS[c], float(c) * CATALOG_STEP)
	for i in LootDB.pack_count():
		_pack_cells.append(_pack_cell(list, LootDB.pack_at(i), i))


## El fondo de un catalogo y su rotulo.
func _build_catalog(list: Control, catalog: Dictionary, top: float) -> void:
	var back := Panel.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.position = Vector2(0, top)
	back.size = Vector2(SideRow.CARD.x + SideRow.CARD_X * 2.0, CATALOG_STEP - CATALOG_GAP)
	back.add_theme_stylebox_override("panel", SideRow.flat(catalog["color"]))
	list.add_child(back)
	list.add_child(UIKit.label_at(str(catalog["name"]),
			Vector2(back.size.x * 0.5, top + CATALOG_HEAD * 0.5),
			Vector2(back.size.x, CATALOG_HEAD), 21, Palette.GOLD_HI))


## Una fila: el dibujo a la izquierda, y a su derecha el nombre con el precio
## debajo. Las coordenadas son de la LISTA, no de la pantalla.
func _pack_cell(list: Control, pack: Dictionary, index: int) -> Dictionary:
	var mid := float(index / CATALOG_SIZE) * CATALOG_STEP + CATALOG_HEAD \
			+ (float(index % CATALOG_SIZE) + 0.5) * PACK_ROW_STEP - 4.0
	var card := SideRow.card(mid)
	list.add_child(card)
	var art := UIKit.fit_art(str(pack["art"]), Vector2(SideRow.ART_X, mid), PACK_ART_BOX)
	list.add_child(art)
	list.add_child(UIKit.label_at(str(pack["name"]),
			Vector2(SideRow.TEXT_X + PACK_NAME_BOX.x * 0.5, mid - SideRow.TEXT_DY),
			PACK_NAME_BOX, _pack_name_size, Palette.CREAM,
			HORIZONTAL_ALIGNMENT_LEFT, 0, true))

	var tag := Vector2(PACK_TAG_X, mid + SideRow.TEXT_DY - 1.0)
	var tag_node := UIKit.price_tag(tag, PACK_TAG_SIZE)
	list.add_child(tag_node)
	var price := PixelNumber.new()
	price.scale_factor = 0.3
	price.max_width = PACK_TAG_SIZE.x - 32.0
	list.add_child(price)
	# Game.pack_price() y NO pack["price"]: el Dolar descuenta el precio, y aqui se
	# enseña lo que se cobra de verdad.
	price.set_number(Game.pack_price(str(pack["id"])))
	price.position = tag - price.size * 0.5
	# El gratuito lleva el rotulo y no el numero: un "0" se lee como un fallo.
	var free_label := UIKit.label_at("GRATIS", tag,
			PACK_TAG_SIZE - Vector2(24, 4), 21, Palette.GOLD_XL,
			HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	free_label.visible = false
	list.add_child(free_label)

	# A la derecha del precio, el nivel de ese sobre y lo que falta para el
	# siguiente.
	var level := UIKit.label_at("", Vector2(LEVEL_X + LEVEL_W * 0.5, mid + 8.0),
			Vector2(LEVEL_W, 24), 21, Palette.CREAM_D, HORIZONTAL_ALIGNMENT_LEFT)
	list.add_child(level)
	var bars: Array = []
	for color in [Palette.NIGHT_LL, Palette.LEVEL]:
		var bar := ColorRect.new()
		bar.color = color
		bar.position = Vector2(LEVEL_X, mid + 26.0)
		bar.size = Vector2(LEVEL_W, 8)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		list.add_child(bar)
		bars.append(bar)

	var pack_id := str(pack["id"])
	var b := SideRow.button(list, mid)
	b.pressed.connect(_buy_pack.bind(pack_id))
	SideRow.hover(b, card, art, func() -> bool:
		return Game.can_afford(Game.pack_price(pack_id)))
	return {"art": art, "price": price, "tag": tag,
			"tag_node": tag_node, "free": free_label, "button": b,
			"level": level, "level_bar": bars[1]}


func _build_top_bar() -> void:
	_coin = UIKit.square("currency_coin", COIN_CENTER, 0.17)
	add_child(_coin)
	_money = PixelNumber.new()
	_money.scale_factor = 0.48
	# A partir de este ancho el numero se encoge en vez de comerse el cerdito.
	_money.max_width = MONEY_MAX_W
	add_child(_money)
	_money.set_number(Game.money)
	# El contador se ancla por su IZQUIERDA, no por su centro: si no, cuando el
	# numero crece se sale por la pantalla en vez de empujar lo de al lado.
	_money.position = Vector2(MONEY_X, COIN_CENTER.y - _money.size.y * 0.5)

	# LAS MONEDAS DE REBIRTH, AL LADO DE LAS NORMALES. Son la paga permanente y
	# hasta ahora solo se veian dentro del panel de la hucha (y en su tooltip): un
	# numero que decide cuanto valen TODAS las ventas no puede estar detras de un
	# clic. Se dibuja el mismo cerdito dorado que la moneda del panel, DEL TAMANO de
	# la moneda del contador, y los dos se colocan pegados al dinero en
	# _coloca_monedas_rebirth().
	_rebirth_coin = UIKit.square("currency_piggy", Vector2.ZERO, REBIRTH_COIN_SCALE)
	add_child(_rebirth_coin)
	_rebirth_count = PixelNumber.new()
	_rebirth_count.scale_factor = REBIRTH_COUNT_SCALE
	_rebirth_count.max_width = REBIRTH_COUNT_MAX_W
	add_child(_rebirth_count)
	# El numero va ANTES que la posicion: PixelNumber mide su texto al construir
	# los glifos, y sin texto el alto es cero.
	_rebirth_count.set_number(Game.rebirth_coins)
	_coloca_monedas_rebirth()

	_build_side_foot()

	# Franja oscura detras: sin ella los rotulos se leen encima de la lampara y de
	# las baldas. Acaba donde empieza la mesa.
	_rect(Rect2(SIDE.end.x + 4.0, 0, 1920.0 - SIDE.end.x - 4.0, TABLE_RECT.position.y),
			Color(0.02, 0.015, 0.04, 0.72))
	# Encima de la mesa, solo lo que se hace con ella: cuantos huecos quedan, las
	# dos automatizaciones y vender. Los ajustes van solos en su esquina.
	_table_label = UIKit.label_at("", Vector2(650, TOP_Y), Vector2(212, 50), 28,
			Palette.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 0)
	add_child(_table_label)

	# El tooltip dice CON QUE PIEZA se enciende cada una.
	_auto_open_btn = UIKit.icon_button("ui_icon_auto_open", Vector2(880, TOP_Y), 80.0,
			"Apertura automatica (con los Pinchos): abre sola los paquetes de la mesa")
	_auto_open_btn.pressed.connect(_toggle_auto_open)
	add_child(_auto_open_btn)
	_build_auto_label("ABRIR", 934.0)

	_auto_buy_btn = UIKit.icon_button("ui_icon_auto_buy", Vector2(1112, TOP_Y), 80.0,
			"Compra automatica (con el PC): elige que sobres se compran solos")
	_auto_buy_btn.pressed.connect(_open_auto_buy)
	add_child(_auto_buy_btn)
	_build_auto_label("COMPRAR", 1166.0)

	_sell_btn = UIKit.small_button("VENDER", "", Vector2(1480, TOP_Y), SIDE_BTN_W, 28,
			"ui_button_green", "ui_button_small_pressed")
	_sell_btn.pressed.connect(_sell_all_table)
	add_child(_sell_btn)

	var settings := UIKit.icon_button("ui_icon_settings", Vector2(1848, TOP_Y), 80.0,
			"Ajustes")
	settings.pressed.connect(_open_settings)
	add_child(settings)


## Lo que hace una automatizacion, escrito a su lado: el icono solo no se entendia.
func _build_auto_label(text: String, x: float) -> void:
	for linea in [["AUTO", -13.0, Palette.CREAM_D], [text, 13.0, Palette.CREAM]]:
		add_child(UIKit.label_at(str(linea[0]), Vector2(x + 74.0, TOP_Y + float(linea[1])),
				Vector2(148, 24), 21, linea[2], HORIZONTAL_ALIGNMENT_LEFT, 0))


## Las dos puertas del pie del panel: el armario (con el inventario) y el rebirth.
func _build_side_foot() -> void:
	var locker := UIKit.small_button("ARMARIO", "ui_icon_vitrine", LOCK_BTN_CENTER,
			SIDE_BTN_W, 21, "ui_button_teal", "ui_button_small_pressed")
	locker.tooltip_text = "Armario: expone objetos y da sus bonus (con la pieza comprada)"
	locker.pressed.connect(_open_locker)
	add_child(locker)
	_rebirth_btn = UIKit.small_button("REBIRTH", "currency_piggy", REBIRTH_CENTER,
			SIDE_BTN_W, 21, "ui_button_purple", "ui_button_small_pressed")
	_rebirth_btn.pressed.connect(_open_rebirth)
	add_child(_rebirth_btn)


## La vitrina que hay al lado de la mesa: los objetos EXPUESTOS en el armario,
## de un vistazo y sin abrir nada.
##
## Cada hueco abre el panel del armario, igual que la chapa del panel izquierdo.
func _build_locker() -> void:
	_locker_label = UIKit.label_at("", Vector2(LOCK_X0 - LOCK_SIDE * 0.5 + 200.0, 902), Vector2(400, 28), 21,
			Palette.CREAM_D, HORIZONTAL_ALIGNMENT_LEFT, 0)
	add_child(_locker_label)

	# Los ocho huecos del TOPE del armario, no los que se tienen: los que todavia
	# no son tuyos se dibujan apagados y asi se ve lo que da subirlo de nivel (un
	# hueco mas), que es justo lo que no se veia cuando el armario exponia solo.
	for i in LootDB.LOCKER_SLOTS_MAX:
		var holder := UIKit.slot(Vector2(LOCK_X0 + float(i) * LOCK_STEP, LOCK_Y),
				LOCK_SIDE)
		add_child(holder)
		var b := UIKit.hit_area(self, Rect2(
				Vector2(LOCK_X0 + float(i) * LOCK_STEP, LOCK_Y)
					- Vector2(LOCK_SIDE, LOCK_SIDE) * 0.5,
				Vector2(LOCK_SIDE, LOCK_SIDE)), "Armario: ver los objetos expuestos")
		b.pressed.connect(_open_locker)
		_locker_slots.append({"holder": holder, "button": b})


## La papelera se ve siempre, apagada hasta que se compra: asi se sabe que existe.
func _build_trash() -> void:
	var center := TRASH_RECT.get_center() - Vector2(0, 20)
	_trash_art = UIKit.image("ui_icon_trash", center, TRASH_ART)
	add_child(_trash_art)
	_trash_label = UIKit.label_at("", Vector2(center.x, TRASH_RECT.end.y - 18.0),
			Vector2(TRASH_RECT.size.x, 28), 21, Palette.CREAM)
	add_child(_trash_label)
	var b := UIKit.hit_area(self, TRASH_RECT, "Papelera")
	b.pressed.connect(_on_trash_pressed)


func _on_trash_pressed() -> void:
	Sound.click()
	if Game.trash_level > 0:
		Game.notice.emit("ARRASTRA AQUI LO QUE NO QUIERAS", Palette.CREAM)
		return
	_show_tab(Tab.ITEMS)
	_items.show_trash()
	Game.notice.emit("LA PAPELERA SE COMPRA EN MEJORAS", Palette.CREAM)


func _refresh_trash() -> void:
	var owned := Game.trash_level > 0
	_trash_art.modulate = Color.WHITE if owned else Color(0.45, 0.45, 0.55)
	_trash_label.text = "%d %%" % roundi(Game.trash_rate() * 100.0) if owned else "PAPELERA"
	for el in _elements:
		if is_instance_valid(el):
			el.reach = _table_reach()


# --------------------------------------------------------------------------- #
# La mesa
# --------------------------------------------------------------------------- #

## Las casillas donde caen los objetos, repartidas por toda la mesa.
##
## Son una rejilla con una casilla por objeto que cabe A LA VEZ (Game.table_slots())
## y ocupan la mesa entera, no el rincon que les dejan los que ya hay. Con los
## ocho huecos de serie salen cuatro columnas de 336 px y dos filas de 376, o sea
## cajas de 300x340 con 18 px de holgura por lado SIEMPRE, aunque las ocho esten
## puestas: es lo que hace que se vean y se puedan pulsar una por una.
##
## Con mas huecos (el Cajon) la rejilla se aprieta sola. Cuando la casilla se
## queda mas pequena que la caja, el objeto ya no cabe sin pisar al de al lado y
## eso no lo arregla el reparto: ahi se sigue colocando, pero encima.
func _slot_cells() -> Array:
	var n := maxi(1, Game.table_slots())
	var cols := clampi(int(floor(TABLE_RECT.size.x / TableElement.BOX.x)), 1, n)
	var rows := int(ceil(float(n) / float(cols)))
	var cell := Vector2(TABLE_RECT.size.x / float(cols), TABLE_RECT.size.y / float(rows))
	var celdas: Array = []
	for r in rows:
		for c in cols:
			if celdas.size() >= n:
				break
			celdas.append(Rect2(TABLE_RECT.position
					+ Vector2(float(c) * cell.x, float(r) * cell.y), cell))
	return celdas


## Un punto dentro de su casilla, con un temblor corto para que la mesa no parezca
## un tablero. El temblor deja SIEMPRE 8 px de aire hasta el borde de la casilla,
## asi que dos vecinos no se tocan ni en el peor caso (8 + 8).
func _jitter_in(cell: Rect2) -> Vector2:
	var margen := Vector2(
			maxf(0.0, (cell.size.x - TableElement.BOX.x) * 0.5 - 8.0),
			maxf(0.0, (cell.size.y - TableElement.BOX.y) * 0.5 - 8.0))
	var centro := cell.get_center() - TableElement.BOX * 0.5
	return centro + Vector2(_rng.randf_range(-margen.x, margen.x),
			_rng.randf_range(-margen.y, margen.y))


## Un sitio libre para un objeto nuevo, dentro de la mesa, CON AIRE alrededor.
##
## Se prueba primero en las casillas de la rejilla y se coge, al azar entre las
## que estan limpias, una. Eso es lo que hace que dos objetos que salen de dos
## sobres no caigan uno encima de otro: antes cada uno caia en uno de 40 puntos
## sorteados al azar y en las capturas salian tres apilados en un rincon, con los
## dibujos comiendose entre si, teniendo media mesa vacia al lado.
##
## Si no queda ninguna casilla limpia -la mesa llena, o el jugador ha arrastrado
## objetos encima de otras casillas- se barre la mesa entera en pasos de
## SPOT_STEP y se coge el sitio que menos pisa, contando SPOT_PAD de aire alrededor
## de cada objeto. De ahi solo se sale mejor si el jugador los separa arrastrando,
## que para eso se pueden mover.
func _free_spot() -> Vector2:
	var libres: Array = []
	for cell in _slot_cells():
		var p := _jitter_in(cell)
		if _spot_score(p) <= 0.0:
			libres.append(p)
	if not libres.is_empty():
		return libres[_rng.randi_range(0, libres.size() - 1)]

	var x0 := TABLE_RECT.position.x
	var y0 := TABLE_RECT.position.y
	var x1 := x0 + TABLE_RECT.size.x - TableElement.BOX.x
	var y1 := y0 + TABLE_RECT.size.y - TableElement.BOX.y
	var mejor := Vector2(x0, y0)
	var mejor_score := INF
	var y := y0
	while y <= y1 + 0.5:
		var x := x0
		while x <= x1 + 0.5:
			var score := _spot_score(Vector2(x, y))
			if score <= 0.0:
				libres.append(Vector2(x, y))
			elif score < mejor_score:
				mejor_score = score
				mejor = Vector2(x, y)
			x += SPOT_STEP
		y += SPOT_STEP
	if not libres.is_empty():
		return libres[_rng.randi_range(0, libres.size() - 1)]
	return mejor


## Cuanto pisa un candidato a los objetos que ya hay, con SPOT_PAD de aire.
## Cero es sitio limpio.
func _spot_score(p: Vector2) -> float:
	var mine := Rect2(p, TableElement.BOX)
	var score := 0.0
	for el in _elements:
		if is_instance_valid(el):
			score += _overlap(mine,
					Rect2(el.spot(), TableElement.BOX).grow(SPOT_PAD))
	return score


static func _overlap(a: Rect2, b: Rect2) -> float:
	var i := a.intersection(b)
	return maxf(0.0, i.size.x) * maxf(0.0, i.size.y)


## Un punto al azar de la mesa, para los avisos flotantes.
func _table_point() -> Vector2:
	return TABLE_RECT.position + Vector2(
			_rng.randf_range(80.0, TABLE_RECT.size.x - 80.0),
			_rng.randf_range(80.0, TABLE_RECT.size.y - 80.0))


func table_count() -> int:
	return _elements.size()


func table_free() -> bool:
	return _elements.size() < Game.table_slots()


func _add_element(el: TableElement) -> void:
	# El sitio se busca ANTES de meterlo en la lista: _free_spot() mira donde
	# estan los demas, y el que se esta colocando todavia no esta.
	var rest := _free_spot()
	_elements.append(el)
	if el.is_loot():
		_loot_age[el] = 0.0
	el.bounds = TABLE_RECT
	el.opened.connect(_on_element_opened.bind(el))
	el.sold.connect(_on_element_sold.bind(el))
	el.damaged.connect(_on_element_damaged.bind(el))
	el.dragged.connect(_on_dragged)
	el.dropped.connect(_on_dropped.bind(el))
	el.reach = _table_reach()
	_table.add_child(el)
	# La caida la lleva el elemento: asi se puede cortar si el jugador lo agarra
	# antes de que aterrice. Ver TableElement.play_drop().
	el.play_drop(rest)
	_refresh_top()


func _drop_element(el: TableElement) -> void:
	_elements.erase(el)
	_loot_age.erase(el)
	# El que se estaba trabajando suelta el turno al salir de la mesa: es lo que
	# deja empezar con otro (ver _on_open_requested).
	_worked.erase(el)
	_refresh_top()


func _spawn_pack(pack_id: String) -> TableElement:
	var el := TableElement.new()
	el.setup_pack(LootDB.pack_by_id(pack_id))
	_add_element(el)
	return el


## Crea el botin en la mesa y DEVUELVE el elemento: quien lo pide lo necesita
## para poder venderlo o quitarlo despues (la tarjeta de revelado, sin ir mas
## lejos, decide sobre el objeto que ya esta puesto).
func _spawn_loot(item: Dictionary) -> TableElement:
	var el := TableElement.new()
	el.setup_loot(item)
	_add_element(el)
	return el


# --------------------------------------------------------------------------- #
# Bucle: compra, apertura, revelado, venta
# --------------------------------------------------------------------------- #

## El armario: el inventario a la izquierda y las vitrinas a la derecha (ver
## LockerPanel). Se abre SIEMPRE, tenga o no la pieza el jugador: dentro esta
## tambien el inventario, y vender lo guardado no depende del armario.
func _open_locker() -> void:
	if _locker != null:
		return
	Sound.click()
	_locker = LOCKER_SCENE.instantiate() as LockerPanel
	_locker.closed.connect(_close_locker)
	_main().push_veil(_locker)


func _close_locker() -> void:
	Sound.click()
	if _locker != null:
		_main().pop_veil(_locker)
		_locker = null
	_refresh_top()


## La hucha: el panel del rebirth (ver RebirthPanel). Se abre SIEMPRE, tambien
## cuando la partida no da para reiniciarla: el panel es justo el que dice que
## falta, y una chapa que no hace nada no explica nada (misma regla que las dos
## automatizaciones y que la vitrina).
func _open_rebirth() -> void:
	if _rebirth != null:
		return
	Sound.click()
	_rebirth = REBIRTH_SCENE.instantiate() as RebirthPanel
	_rebirth.closed.connect(_close_rebirth)
	_main().push_veil(_rebirth)


func _close_rebirth() -> void:
	if _rebirth != null:
		_main().pop_veil(_rebirth)
		_rebirth = null
	_refresh_rebirth()


func _open_shop() -> void:
	if _shop != null:
		return
	Sound.click()
	_shop = SHOP_SCENE.instantiate() as ShopPanel
	_shop.closed.connect(_close_shop)
	_main().push_veil(_shop)


func _close_shop() -> void:
	Sound.click()
	if _shop != null:
		_main().pop_veil(_shop)
		_shop = null


## Comprar un sobre de la columna de la izquierda. Es la unica puerta de entrada
## de paquetes desde que la tienda se quedo con los items.
func _buy_pack(pack_id: String) -> void:
	# La mesa se mira ANTES de cobrar: es mas claro no cobrar que cobrar y
	# devolver, que es lo que hacia la tienda cuando el sobre no cabia.
	if not table_free():
		Sound.play("sfx_error")
		Game.notice.emit("MESA LLENA", Palette.RUST_L)
		return
	var price := Game.pack_price(pack_id)
	if not Game.can_afford(price):
		Sound.play("sfx_error")
		Game.notice.emit("NO TE LLEGA", Palette.RUST_L)
		return
	Game.spend(price)
	Sound.play("sfx_buy")
	_spawn_pack(pack_id)
	_refresh_packs()


func _on_element_opened(pack_id: String, el: TableElement) -> void:
	_drop_element(el)
	# El botin sale con el nivel que tenia el sobre ANTES de este.
	# La suerte (Trebol) engorda el botin no comun y el multiplicador del Armario
	# sube el valor de lo que sale.
	var item := LootDB.roll_pack(_rng, pack_id, Game.pack_luck(pack_id),
			Game.pack_value_multiplier(pack_id))
	if Game.register_opened(pack_id):
		Game.notice.emit("%s: NIVEL %d" % [LootDB.pack_by_id(pack_id)["name"],
				Game.pack_level(pack_id)], Palette.LEVEL)
	_refresh_packs()
	# Encontrado es una cosa y guardado es otra: se apunta aqui, cuando sale,
	# porque a partir de este punto puede venderse sin pasar por el inventario.
	Game.register_found(item)
	# Dos formas de vender sin pasar por la mesa: la venta automatica de los
	# ajustes (todo) y la mejora SIN FICHA del arbol (solo la chatarra, ver
	# Game.auto_sell_chaff). La de los ajustes va primero porque es la que pidio el
	# jugador para TODA la partida.
	if Game.auto_sell or Game.auto_sell_chaff(item):
		_sell_quietly(item)
		return
	_reveal_item(item)


## Venta automatica: el objeto se vende nada mas salir, sin tarjeta y sin mesa.
func _sell_quietly(item: Dictionary) -> void:
	var value := int(item.get("value", 0))
	Game.add_money(value)
	Sound.play("sfx_sell")
	_float_text("+" + PixelNumber.format(value), _table_point(), Palette.GOLD_XL)


func _reveal_item(item: Dictionary) -> void:
	# Primero el sonido de que se ha abierto, y ENCIMA el del premio si toca:
	# en ese orden se entiende "algo ha salido" y luego "y es bueno".
	Sound.play("sfx_open")
	var rarity_id := str(item.get("rarity", "common"))
	if rarity_id == "epic" or rarity_id == "legendary":
		Sound.play("sfx_rare")

	# El objeto cae en la mesa ANTES de la tarjeta, asi que cuando se cierra ya
	# esta puesto, en su sitio, y se puede mover y vender como cualquier otro.
	# Y NO se guarda solo en el inventario: eso lo decide el boton GUARDAR o
	# VENDER. Antes se hacia las dos cosas y el objeto acababa duplicado, en la
	# mesa y en el inventario a la vez.
	var el: TableElement = null
	if table_free():
		el = _spawn_loot(item)

	var card := REVEAL_SCENE.instantiate() as RevealCard
	card.show_item(item)
	card.resolved.connect(_on_reveal_resolved.bind(item, el))
	_reveal = card
	_main().push_overlay(card)


## Que hacer con el objeto cuando se cierra la tarjeta.
func _on_reveal_resolved(action: String, item: Dictionary, el: TableElement) -> void:
	if _reveal != null:
		_main().pop_overlay(_reveal)
		_reveal = null
	if action == RevealCard.ACTION_STORE:
		_store_revealed(item, el)
	elif action == RevealCard.ACTION_SELL:
		_sell_revealed(item, el)
	elif el == null:
		# Cerrada sin elegir y sin sitio en la mesa: se guarda, que es lo unico
		# que no pierde el objeto. Con sitio, se queda en la mesa y ya esta.
		_store_revealed(item, null)


## Al inventario. El objeto DEJA la mesa: no puede estar en los dos sitios.
func _store_revealed(item: Dictionary, el: TableElement) -> void:
	var stored := Game.store(item)
	_remove_from_table(el)
	# store() ya vende y avisa solo cuando el inventario esta lleno; el sonido lo
	# pone aqui para que se oiga igual que las demas ventas.
	Sound.play("sfx_click" if stored else "sfx_sell")


func _sell_revealed(item: Dictionary, el: TableElement) -> void:
	var value := int(item.get("value", 0))
	var at := TABLE_RECT.get_center()
	if el != null and is_instance_valid(el):
		at = el.global_position + el.size * 0.5
		# sell_instant() coge el valor del elemento y lo borra, pero no ingresa
		# nada: el dinero lo lleva siempre _sell_revealed.
		value = el.sell_instant()
		_drop_element(el)
	Game.add_money(value)
	Sound.play("sfx_sell")
	_float_text("+" + PixelNumber.format(value), at, Palette.GOLD_XL)
	_refresh_top()


func _remove_from_table(el: TableElement) -> void:
	if el == null or not is_instance_valid(el):
		return
	_drop_element(el)
	el.queue_free()
	_refresh_top()


func _on_element_sold(value: int, at: Vector2, el: TableElement) -> void:
	_drop_element(el)
	Game.add_money(value)
	Sound.play("sfx_sell")
	_float_text("+" + PixelNumber.format(value), at, Palette.GOLD_XL)


## Ha terminado una redonda de la carga de ese paquete: el numero del dano sale
## encima de su dibujo, en naranja o en amarillo si el golpe ha sido critico.
##
## Lo pinta esta capa (_fx) y no el elemento por el mismo motivo que los avisos
## de venta: el elemento que rompe la caja se va con un tween de escala y alfa
## (ver TableElement._finish()), y un numero colgado de el se iria con la caja
## justo en el golpe que mas interesa leer.
func _on_element_damaged(amount: float, crit: bool, el: TableElement) -> void:
	if _fx == null or not is_instance_valid(el):
		return
	# La capa de los avisos y la mesa son las dos hijos de esta pantalla puestos
	# en el origen, asi que las coordenadas de una valen en la otra: es lo mismo
	# que hace la venta, que pasa el global_position del elemento a _float_text().
	var at: Vector2 = el.global_position \
			+ Vector2(TableElement.BOX.x * 0.5, TableElement.ART_CENTER.y - 36.0)
	DamagePopup.pop(_fx, at, amount, crit)
	# Trozos de la caja que salta, mas si el golpe es critico.
	var rota := el.hp <= 0.0
	Burst.pop(_fx, el.global_position + TableElement.ART_CENTER,
			Palette.GOLD_XL if crit else Palette.CREAM_D,
			24 if rota else (14 if crit else 7), 420.0 if rota else 260.0)
	if crit or rota:
		Motion.shake(_table, Vector2.ZERO, 10.0 if rota else 6.0)


## Hasta donde se puede arrastrar: la mesa y, si se tiene, la papelera.
func _table_reach() -> Rect2:
	return TABLE_RECT.merge(TRASH_RECT) if Game.trash_level > 0 else Rect2()


func _on_dragged(point: Vector2) -> void:
	_open_trash(Game.trash_level > 0 and TRASH_RECT.has_point(point))


## Soltar encima de la papelera: el botin se vende y el sobre devuelve una parte.
## Uno que ya se esta rompiendo no se puede tirar (su botin esta a punto de salir).
func _on_dropped(point: Vector2, el: TableElement) -> void:
	_open_trash(false)
	if Game.trash_level <= 0 or not TRASH_RECT.has_point(point):
		return
	var value := 0
	if el.is_loot():
		value = el.sell_instant()
	elif el.is_unopened():
		value = Game.trash_refund(str(el.pack["id"]))
		el.queue_free()
	else:
		return
	_drop_element(el)
	Motion.pulse(_trash_art, 1.2)
	Sound.play("sfx_sell" if value > 0 else "sfx_click")
	if value > 0:
		Game.add_money(value)
		_float_text("+" + PixelNumber.format(value), TRASH_RECT.get_center(),
				Palette.GOLD_XL)


func _open_trash(open: bool) -> void:
	_trash_art.texture = Sprites.tex("ui_icon_trash_open" if open else "ui_icon_trash")


func _sell_all_table() -> void:
	var total := 0
	# Se suelta uno a uno con _drop_element() en vez de vaciar la lista de golpe:
	# asi un paquete que se estuviera abriendo deja libre su hueco en el turno, que
	# si no se queda ocupado por un elemento que ya no esta (ver _on_open_requested).
	for el in _elements.duplicate():
		if is_instance_valid(el):
			total += el.sell_instant()
		_drop_element(el)
	if total > 0:
		Game.add_money(total)
		Sound.play("sfx_sell_all")
		_float_text("+" + PixelNumber.format(total), Vector2(960, 500), Palette.GOLD_XL)
	_refresh_top()


# --------------------------------------------------------------------------- #
# Automatizaciones
# --------------------------------------------------------------------------- #

func _process(delta: float) -> void:
	if _reveal != null:
		return
	if Game.auto_buy:
		_buy_timer -= delta
		if _buy_timer <= 0.0:
			_buy_timer = Game.auto_buy_interval()
			_auto_buy_step()
	_spike_step(delta)
	_table_broom_step(delta)


## La mejora MESA LIMPIA: lo que lleva AUTO_SELL_TABLE_AFTER segundos quieto en la
## mesa se vende solo, al mismo precio que si se pulsara.
##
## El reloj no corre con la ficha de revelado abierta (ver _process, que sale
## antes), y esa es la mitad de la mejora: la mesa se vacia mientras el jugador
## esta en otra pantalla, no mientras esta decidiendo que hacer con lo que acaba
## de salir.
##
## Se vende con el camino de siempre (_on_element_sold) colgado de la venta
## instantanea: el dinero, el sonido y el aviso flotante son los mismos que los
## de un clic, que es lo que hace que la mejora no cambie las cuentas.
func _table_broom_step(delta: float) -> void:
	if not Game.skill_owned(SkillTree.QOL_TABLE):
		# Sin la mejora no se lleva la cuenta: apagarla y volver a encenderla no
		# puede vender de golpe lo que se acumulo mientras estaba apagada.
		_loot_age.clear()
		return
	for el in _loot_age.keys():
		if not is_instance_valid(el) or not _elements.has(el) or not el.is_loot():
			_loot_age.erase(el)
			continue
		_loot_age[el] = float(_loot_age[el]) + delta
		if float(_loot_age[el]) < LootDB.AUTO_SELL_TABLE_AFTER:
			continue
		var at: Vector2 = el.global_position + el.size * 0.5
		# Tipado a mano: `el` sale del diccionario y GDScript no sabe que es un
		# TableElement, asi que no puede deducir el tipo de lo que devuelve.
		var value: int = el.sell_instant()
		_on_element_sold(value, at, el)


## Los Pinchos: con la apertura automatica ENCENDIDA danan solos los paquetes
## de la mesa, sin que se les haga clic.
##
## Los Pinchos no van por su cuenta. Son la pieza que hace falta para poder
## encender la apertura automatica (ver LootDB.AUTO_ITEM_OPEN), y encenderla es
## lo que los pone a golpear: el jugador compra la pieza y le da al interruptor.
## Apagada, no hacen nada -la mesa se abre a clics, como siempre-, y por eso el
## dano se aplica AQUI y no en el propio item.
##
## EL DANO ES UN TOTAL QUE SE REPARTE entre los paquetes que hay en la mesa, no
## una cantidad por paquete. Es la diferencia entre una automatizacion y una
## barbaridad: dando a cada paquete el dano entero, ocho paquetes en la mesa eran
## ocho veces el dano del jugador y con el PC y la venta automatica la partida se
## terminaba sola. Repartido, la mesa entera avanza al ritmo de tu dedo (ver
## LootDB.SPIKE_SHARE).
##
## El dano se acumula y se aplica a tirones para que la barra de cada paquete
## baje de forma continua y no a saltos de frame.
func _spike_step(delta: float) -> void:
	if not Game.auto_open:
		# Se tira lo acumulado: si no, al encenderla se aplicaria de golpe todo
		# el tiempo que ha estado apagada.
		_spike_timer = 0.0
		return
	var dps := Game.spike_dps()
	if dps <= 0.0:
		return
	_spike_timer += delta
	if _spike_timer < SPIKE_TICK:
		return
	var packs: Array = []
	for el in _elements:
		if is_instance_valid(el) and not el.is_loot():
			packs.append(el)
	var amount := dps * _spike_timer / float(maxi(1, packs.size()))
	_spike_timer = 0.0
	for el in packs:
		el.take_damage(amount)


## Un paquete ha pedido abrirse (el jugador le ha hecho clic).
##
## UN CLIC ES UN PAQUETE, y solo el pulsado: aqui no se arranca ninguno de
## propina. Lo que sube el cupo es cuantos paquetes se pueden llevar A LA VEZ
## (Game.open_count(), que hoy es el de la mesa), que es otra cosa: el jugador
## tiene que ir pulsando uno y otro para que avancen todos, y machacar el mismo
## no adelanta mas que el suyo.
##
## El "turno" de cada paquete empezado no se suelta hasta que se rompe o sale de
## la mesa (ver _drop_element()), asi que el cupo se nota en CUANTOS caben, no en
## cuantas veces hay que pulsar.
func _on_open_requested(el: Object) -> void:
	if not (el is TableElement) or not is_instance_valid(el):
		return
	var pack := el as TableElement
	# Ya se esta cargando: el clic no hace nada (no se encola un segundo golpe).
	if not pack.can_open():
		return
	if not _worked.has(pack):
		var hueco := Game.open_count()
		if _worked.size() >= hueco:
			Sound.play("sfx_error")
			Game.notice.emit("YA LLEVAS %d A LA VEZ" % hueco, Palette.RUST_L)
			return
		_worked.append(pack)
	pack.start_opening()


## Un paso de la compra automatica: coge el sobre MAS BARATO de los que el
## jugador tiene marcados en su mini menu (ver AutoBuyPanel) que pueda pagar, y
## lo compra.
##
## "El mas barato de los marcados" es lo que hace que el menu sirva de algo: con
## los doce marcados va subiendo de escalon sola segun se enriquece, y marcando
## solo los de arriba se apunta a lo caro.
func _auto_buy_step() -> void:
	if not table_free() or _shop != null or _items.has_card() or _auto_buy_panel != null or _locker != null \
			or _reveal != null:
		return
	var best := ""
	var best_price := 1 << 60
	for i in LootDB.pack_count():
		var p: Dictionary = LootDB.pack_at(i)
		var pack_id := str(p["id"])
		if not Game.auto_buy_wants(pack_id):
			continue
		var price := Game.pack_price(pack_id)
		# El sobre gratuito se SALTA a proposito: si entrara, la automatizacion
		# se quedaria comprandolo para siempre y no gastaria un duro en los de
		# pago, que es justo para lo que sirve la compra automatica. El gratuito
		# es la red de seguridad y se compra a mano.
		if price <= 0:
			continue
		if price <= Game.money and price < best_price:
			best_price = price
			best = pack_id
	if best == "":
		return
	Game.spend(best_price)
	_spawn_pack(best)
	_refresh_packs()


## Enciende o apaga la apertura automatica: los Pinchos empiezan a golpear la
## mesa solos. Sin los Pinchos lo dice y no enciende nada (el PC no hace falta
## para esto: cada automatizacion va con su pieza).
func _toggle_auto_open() -> void:
	if not Game.auto_open_unlocked():
		_locked_notice(LootDB.AUTO_ITEM_OPEN)
		return
	Sound.play("sfx_toggle")
	Game.set_auto_open(not Game.auto_open)
	_refresh_top()
	var que := "PINCHOS ACTIVOS" if Game.auto_open else "NO"
	Game.notice.emit("AUTO APERTURA: " + que, Palette.CREAM_D)


## El boton de la compra automatica ABRE su mini menu en vez de encenderse y
## apagarse. La compra automatica no es solo SI o NO: tambien es QUE se compra,
## y eso no cabe en un boton de la barra (ver AutoBuyPanel).
func _open_auto_buy() -> void:
	if not Game.auto_buy_unlocked():
		_locked_notice(LootDB.AUTO_ITEM_BUY)
		return
	if _auto_buy_panel != null:
		return
	Sound.click()
	_auto_buy_panel = AUTO_BUY_SCENE.instantiate() as AutoBuyPanel
	_auto_buy_panel.closed.connect(_close_auto_buy)
	_main().push_veil(_auto_buy_panel)


func _close_auto_buy() -> void:
	Sound.click()
	if _auto_buy_panel != null:
		_main().pop_veil(_auto_buy_panel)
		_auto_buy_panel = null
	_refresh_top()


## Aviso de que esa automatizacion todavia no existe: dice QUE pieza falta, que
## es lo unico util ("no puedes" no lleva a ningun sitio). Se le pasa la pieza
## de ESE boton, asi que el de la apertura habla de los Pinchos y el de la compra
## del PC, y ninguno de los dos nombra a la del otro.
func _locked_notice(item_id: String) -> void:
	Sound.play("sfx_error")
	var name := str(LootDB.item_by_id(item_id)["name"])
	Game.notice.emit("HACEN FALTA: " + name, Palette.RUST_L)


# --------------------------------------------------------------------------- #
# Refresco de la interfaz
# --------------------------------------------------------------------------- #

func _on_money_changed(value: int) -> void:
	if is_instance_valid(_money):
		# Late solo al GANAR: al comprar ya se ve caer el sobre en la mesa.
		var sube := value > _last_money
		_last_money = value
		_money.set_number(value)
		if sube:
			# El numero destella pero no crece: creciendo pisaba el cerdito.
			Motion.flash(_money)
		# El dinero cambio de ancho (o de cifras): el cerdito se vuelve a pegar a
		# su ultimo digito.
		_coloca_monedas_rebirth()
	# Los sobres de la izquierda se apagan cuando no te llega su precio, asi que
	# cualquier cambio de dinero los tiene que repintar.
	_refresh_packs()
	_items.refresh()
	# Y la chapa de la hucha se enciende con lo GANADO en la partida: el dinero que
	# entra es justo lo que mueve el requisito del rebirth, asi que se repinta aqui.
	_refresh_rebirth()


## El estado de las celdas de sobres: apagadas si no te llega el precio y
## con GRATIS en el que todavia es gratuito.
func _refresh_packs() -> void:
	for i in _pack_cells.size():
		var cell: Dictionary = _pack_cells[i]
		if not is_instance_valid(cell["art"]):
			continue
		var pack_id := str(LootDB.pack_at(i)["id"])
		var nivel := Game.pack_level(pack_id)
		(cell["level"] as Label).text = "NV %d" % nivel
		(cell["level"] as Label).modulate = Palette.LEVEL if nivel > 0 else Color.WHITE
		(cell["level_bar"] as ColorRect).size.x = LEVEL_W \
				* LootDB.pack_level_progress(int(Game.pack_opens.get(pack_id, 0)))
		var free := Game.pack_free(pack_id)
		var affordable := free or Game.can_afford(Game.pack_price(pack_id))
		(cell["art"] as TextureRect).modulate = Color.WHITE if affordable \
				else Color(0.55, 0.55, 0.62, 1.0)
		var num: PixelNumber = cell["price"]
		var rotulo: Label = cell["free"]
		num.visible = not free
		rotulo.visible = free
		if free:
			continue
		# recolor() y no `color`: con las mismas cifras el numero no se rehace y se
		# quedaba con el color de antes.
		num.recolor(Palette.CREAM if affordable else Palette.CANT_PAY)
		# El numero se reescribe porque el Dolar abarata los sobres: set_number()
		# no reconstruye nada si el valor no ha cambiado (ver pixel_number.gd),
		# asi que repintar por cada moneda que entra no cuesta nada.
		num.set_number(Game.pack_price(pack_id))
		# El numero cambia de ancho al apagarse o al crecer: se vuelve a centrar.
		num.position = (cell["tag"] as Vector2) - num.size * 0.5


## Pone el cerdito y su numero justo detras del ultimo digito del dinero.
##
## El ancho del dinero se mide con _money.size.x, que es el de SUS CELDAS (ver
## PixelNumber._rebuild) y no cambia al subir un digito: solo cuando el contador
## gana o pierde una cifra. Por eso el cerdito se pega de verdad al numero y aun
## asi no baila con cada venta.
##
## Va SIN centrar en el hueco que le queda a la barra: los dos huecos que manda
## son los de arriba (REBIRTH_COIN_GAP y REBIRTH_COINS_GAP), y el cerdito puede
## acabar en cualquier sitio entre el dinero y el rotulo de la mesa. Es lo que
## pide el que mira el contador: las monedas se leen como parte del dinero.
func _coloca_monedas_rebirth() -> void:
	if not is_instance_valid(_money) or not is_instance_valid(_rebirth_coin) \
			or not is_instance_valid(_rebirth_count):
		return
	var x := MONEY_X + _money.size.x + REBIRTH_COIN_GAP
	# UIKit.image() coloca por centro y el nodo se mueve por su esquina: la
	# izquierda del cerdito es la x que se pide, sin restarle nada.
	_rebirth_coin.position = Vector2(x, COIN_CENTER.y - _rebirth_coin.size.y * 0.5)
	_rebirth_count.position = Vector2(x + _rebirth_coin.size.x + REBIRTH_COINS_GAP,
			COIN_CENTER.y - _rebirth_count.size.y * 0.5)


func _refresh_top() -> void:
	if is_instance_valid(_table_label):
		_table_label.text = "MESA %d/%d" % [table_count(), Game.table_slots()]
	# Las monedas de rebirth solo cambian al reiniciar, y eso emite
	# settings_changed; pero el repintado va aqui, con el resto de la barra, para
	# no tener un camino aparte que se pueda olvidar.
	if is_instance_valid(_rebirth_count):
		_rebirth_count.set_number(Game.rebirth_coins)
		_coloca_monedas_rebirth()
	# Cada boton de automatizacion se pinta bloqueado por SU pieza: el de abrir
	# espera a los Pinchos y el de comprar al PC. Apagado se ve que aun no sirve, y
	# el clic sigue llegando para poder decir cual falta (ver _locked_notice()).
	if is_instance_valid(_auto_open_btn):
		UIKit.set_icon_button_lit(_auto_open_btn, Game.auto_open)
		UIKit.dim_icon_button(_auto_open_btn, not Game.auto_open_unlocked())
	if is_instance_valid(_auto_buy_btn):
		UIKit.set_icon_button_lit(_auto_buy_btn, Game.auto_buy)
		UIKit.dim_icon_button(_auto_buy_btn, not Game.auto_buy_unlocked())
	if is_instance_valid(_sell_btn):
		_sell_btn.disabled = _count_table_loot() == 0
		# Sin botin que vender se apaga, como el REBIRTH: antes estaba desactivado
		# pero se veia igual que encendido.
		_sell_btn.modulate = Color(0.55, 0.55, 0.62, 1.0) if _sell_btn.disabled \
				else Color.WHITE
	_refresh_rebirth()


## La chapa del rebirth: apagada mientras la partida no de para reiniciarla.
##
## El tooltip dice QUE falta, que es lo unico util de una chapa apagada. Las
## monedas ya no viven aqui: tienen su propio contador en la barra, al lado del
## dinero (ver _build_top_bar), asi que el tooltip se queda con la explicacion de
## la chapa apagada y con el recuerdo de cuantas llevas.
##
## Depende del DINERO QUE HAY EN EL CONTADOR, que cambia con todo lo que entra y
## sale de la partida (ver _on_money_changed) y no solo con los items: por eso no
## basta con _refresh_top, que se llama por las otras senales.
func _refresh_rebirth() -> void:
	if not is_instance_valid(_rebirth_btn):
		return
	var puede := Game.can_rebirth()
	# La barra de la meta, debajo del dinero: lo que hay frente a lo que se pide.
	var parte := clampf(float(Game.money) / float(LootDB.REBIRTH_REQUIRE), 0.0, 1.0)
	_goal_fill.size.x = SIDE_BAR.size.x * parte
	_goal_fill.color = GOAL_READY if puede else GOAL
	_goal_label.text = "REBIRTH LISTO" if puede else "REBIRTH %s/%s" % [
			PixelNumber.format(Game.money), PixelNumber.format(LootDB.REBIRTH_REQUIRE)]
	_rebirth_btn.modulate = Color.WHITE if puede else Color(0.55, 0.55, 0.62, 1.0)
	if puede:
		_rebirth_btn.tooltip_text = "REBIRTH: la hucha (%d monedas): reinicia la partida a cambio de monedas" % Game.rebirth_coins
	else:
		_rebirth_btn.tooltip_text = ("REBIRTH: te faltan %s en el contador"
			% PixelNumber.format(Game.rebirth_missing()))


## La tira de la vitrina: el rotulo y los ocho huecos.
func _refresh_locker() -> void:
	if is_instance_valid(_locker_label):
		_locker_label.text = "ARMARIO %d/%d EXPUESTOS" % [Game.locker_size(),
				Game.locker_slots()]
	var slots := Game.locker_slots()
	for i in _locker_slots.size():
		var holder: Control = _locker_slots[i]["holder"]
		var b: Button = _locker_slots[i]["button"]
		for c in holder.get_children():
			if c.name != "Back":
				holder.remove_child(c)
				c.queue_free()
		var back := holder.get_node_or_null("Back") as TextureRect
		if back != null:
			back.modulate = Color.WHITE if i < slots else Color(0.35, 0.35, 0.4, 1.0)
		if i >= Game.locker.size():
			continue
		var item: Dictionary = Game.locker[i]
		# fit_art y no square: los objetos no llenan igual su lienzo y escalados
		# por el lienzo se verian de tres tamanos distintos en la misma fila.
		holder.add_child(UIKit.fit_art(str(item.get("art", "loot_vinyl")),
				Vector2(LOCK_SIDE * 0.5, LOCK_SIDE * 0.5 - 8.0),
				Vector2(LOCK_SIDE * 0.62, LOCK_SIDE * 0.62)))
		var num := PixelNumber.new()
		num.scale_factor = 0.2
		num.max_width = LOCK_SIDE - 12.0
		holder.add_child(num)
		num.set_number(int(item.get("value", 0)))
		num.position = Vector2(LOCK_SIDE * 0.5, LOCK_SIDE - 26.0) - num.size * 0.5
		b.tooltip_text = "Armario: %s expuesto" % str(item.get("name", ""))


func _count_table_loot() -> int:
	var n := 0
	for el in _elements:
		if is_instance_valid(el) and el.is_loot():
			n += 1
	return n


# --------------------------------------------------------------------------- #
# Detalles de pantalla
# --------------------------------------------------------------------------- #

## El aviso de una venta: el numero que sube y unas chispas de su color.
func _float_text(text: String, at: Vector2, color: Color) -> void:
	Burst.pop(_fx, at, color, 8, 340.0)
	# Mas monedas cuanto mas caro, pero contadas: una por cifra de lo vendido.
	Burst.coins(_fx, at, COIN_CENTER, clampi(text.length(), 2, 9),
			Motion.pulse.bind(_coin, 1.2))
	var num := PixelNumber.new()
	num.scale_factor = 0.5
	num.set_text(text)
	num.color = color
	_fx.add_child(num)
	num.position = at - num.size * 0.5
	var rise := num.position.y - 90.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(num, "position:y", rise, 0.9).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(num, "modulate:a", 0.0, 0.9).set_delay(0.25)
	tw.chain().tween_callback(num.queue_free)


func _open_settings() -> void:
	if _settings != null:
		return
	Sound.click()
	_settings = SETTINGS_SCENE.instantiate() as SettingsPanel
	_settings.closed.connect(_on_settings_closed)
	_main().push_veil(_settings)


func _on_settings_closed() -> void:
	_settings = null


func _main() -> MainRoot:
	return MainRoot.get_root()


## Los atajos de la mejora ATAJOS: T la tienda, A el armario, R el rebirth y V
## vende la mesa. Todo lo que estaba a un viaje de raton a la barra.
##
## SE MIRAN ANTES QUE EL ESC y solo con la partida DESPEJADA: si hay una ficha de
## revelado o cualquier panel abierto, la letra no hace nada. Si no fuera asi, la
## T abriria la tienda encima de la ficha del objeto que estas decidiendo -y peor:
## la V venderia la mesa desde dentro de una pantalla en la que la mesa ni se ve.
##
## La tecla se lee de `keycode` y, si viene a cero, de `physical_keycode`: con una
## distribucion que no sea la espanola, la tecla fisica es la que el jugador
## pulsa y la que esta escrita en el menu.
func _hotkey(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	if not Game.skill_owned(SkillTree.QOL_KEYS) or not _table_clear():
		return false
	var code := key.keycode if key.keycode != 0 else key.physical_keycode
	match code:
		KEY_T:
			_open_shop()
		KEY_A:
			_open_locker()
		KEY_R:
			_open_rebirth()
		KEY_V:
			_sell_all_table()
		_:
			return false
	return true


## ¿No hay nada abierto encima de la mesa? Es la condicion de los atajos.
func _table_clear() -> bool:
	return _reveal == null and _settings == null and _locker == null \
			and _shop == null and not _items.has_card() and _rebirth == null and _auto_buy_panel == null


## "2.10" -> "2.1"
static func _trim(v: float) -> String:
	var s := "%.2f" % v
	while s.ends_with("0"):
		s = s.substr(0, s.length() - 1)
	if s.ends_with("."):
		s = s.substr(0, s.length() - 1)
	return s


func _unhandled_input(event: InputEvent) -> void:
	if _hotkey(event):
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("ui_cancel"):
		return
	if _reveal != null:
		return
	if _settings != null:
		_main().pop_veil(_settings)
		_settings = null
	elif _locker != null:
		_close_locker()
	elif _auto_buy_panel != null:
		_close_auto_buy()
	elif _shop != null:
		_close_shop()
	else:
		Game.save_game()
		_main().show_menu()
	get_viewport().set_input_as_handled()
