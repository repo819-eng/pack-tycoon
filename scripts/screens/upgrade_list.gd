# UpgradeList - la pestana MEJORAS del panel de la izquierda.
#
# Los diez items de la tienda grande (ShopPanel) y la papelera, en filas: se ven y se
# suben sin tapar la mesa. El clic abre la ficha del item, que es donde se explica
# y se compra, igual que desde la tienda.
class_name UpgradeList
extends RefCounted

const PIP := Vector2(12.0, 8.0)
const PIP_STEP := 15.0

var view: ScrollContainer
var cells: Array = []
var trash: Dictionary = {}

var _card: ItemCard = null


func _init(rect: Rect2) -> void:
	view = SideRow.scroll(rect, float(LootDB.item_count() + 1) * SideRow.STEP + 8.0)
	for i in LootDB.item_count():
		var item := LootDB.item_at(i)
		cells.append(_row(i, str(item["name"]), str(item["art"]), LootDB.item_max_level(i),
				Game.item_cost.bind(i), _open_card.bind(i)))
	# La papelera no es un item (no mejora la apertura), asi que no tiene ficha: se
	# compra de un clic y el aviso dice lo que devuelve.
	trash = _row(LootDB.item_count(), "PAPELERA", "ui_icon_trash",
			LootDB.TRASH_COSTS.size(), Game.trash_cost, _buy_trash)


## Una fila: dibujo, nombre, puntos de nivel y precio. `cost` devuelve lo que vale
## el siguiente nivel, o un negativo si ya no queda ninguno.
func _row(index: int, title: String, art_name: String, levels: int, cost: Callable,
		on_press: Callable) -> Dictionary:
	var list := view.get_child(0) as Control
	var mid := (float(index) + 0.5) * SideRow.STEP + 4.0
	var panel := SideRow.card(mid)
	list.add_child(panel)
	var art := UIKit.fit_art(art_name, Vector2(SideRow.ART_X, mid), SideRow.ART)
	list.add_child(art)
	list.add_child(UIKit.label_at(title,
			Vector2(SideRow.TEXT_X + 120.0, mid - SideRow.TEXT_DY), Vector2(240, 28), 21,
			Palette.CREAM, HORIZONTAL_ALIGNMENT_LEFT))

	# Los puntos a la derecha del nombre, solo en lo que sube de nivel.
	var pips: Array = []
	for j in (levels if levels > 1 else 0):
		var pip := ColorRect.new()
		pip.size = PIP
		pip.position = Vector2(SideRow.CARD_X + SideRow.CARD.x - 16.0
				- float(levels - j) * PIP_STEP, mid - SideRow.TEXT_DY - PIP.y * 0.5)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		list.add_child(pip)
		pips.append(pip)

	var price := PixelNumber.new()
	price.scale_factor = 0.32
	list.add_child(price)
	var done := UIKit.label_at("AL TOPE" if levels > 1 else "COMPRADO",
			Vector2(SideRow.TEXT_X + 120.0, mid + SideRow.TEXT_DY),
			Vector2(240, 28), 21, Palette.GOLD_XL, HORIZONTAL_ALIGNMENT_LEFT)
	list.add_child(done)

	var b := SideRow.button(list, mid, "Mejorar " + title)
	b.pressed.connect(on_press)
	SideRow.hover(b, panel, art, func() -> bool:
		var now: int = cost.call()
		return now >= 0 and Game.can_afford(now))
	return {"art": art, "price": price, "done": done, "pips": pips, "button": b, "mid": mid}


func refresh() -> void:
	for i in cells.size():
		_paint(cells[i], Game.item_level(i), Game.item_cost(i))
	_paint(trash, Game.trash_level, Game.trash_cost())


func _paint(cell: Dictionary, level: int, cost: int) -> void:
	var price: PixelNumber = cell["price"]
	for j in (cell["pips"] as Array).size():
		(cell["pips"][j] as ColorRect).color = Palette.LEVEL if j < level \
				else ShopPanel.PIP_OFF
	price.visible = cost >= 0
	(cell["done"] as Label).visible = cost < 0
	var pay := cost < 0 or Game.can_afford(cost)
	(cell["art"] as TextureRect).modulate = Color.WHITE if pay \
			else Color(0.55, 0.55, 0.62, 1.0)
	if cost < 0:
		return
	price.recolor(Palette.CREAM if pay else Palette.CANT_PAY)
	price.set_number(cost)
	price.position = Vector2(SideRow.TEXT_X,
			float(cell["mid"]) + SideRow.TEXT_DY - price.size.y * 0.5)


func _buy_trash() -> void:
	if Game.trash_cost() < 0:
		Sound.play("sfx_error")
		Game.notice.emit("YA ESTA AL TOPE", Palette.GOLD)
		return
	if not Game.buy_trash():
		Sound.play("sfx_error")
		Game.notice.emit("NO TE LLEGA", Palette.RUST_L)
		return
	Sound.play("sfx_tool")
	Game.notice.emit("LA PAPELERA DEVUELVE UN %d %%" % roundi(Game.trash_rate() * 100.0),
			Palette.GOLD_XL)


## Baja la lista hasta la papelera, que es la ultima fila.
func show_trash() -> void:
	view.set_deferred("scroll_vertical", int(LootDB.item_count() * SideRow.STEP))


func _open_card(index: int) -> void:
	var root := MainRoot.get_root()
	if _card != null or root == null:
		return
	Sound.click()
	_card = ShopPanel.ITEM_CARD_SCENE.instantiate() as ItemCard
	_card.closed.connect(close_card)
	_card.buy_requested.connect(ShopPanel.buy)
	_card.show_item(index)
	root.push_overlay(_card)


func close_card() -> void:
	if _card == null:
		return
	MainRoot.get_root().pop_overlay(_card)
	_card = null


func has_card() -> bool:
	return _card != null
