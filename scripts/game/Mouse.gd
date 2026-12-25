extends Node2D

## Мышь, бегущая по полке. Пробегая мимо предмета, сталкивает его вниз
## (пересечение ловит Arena по смене знака: предмет был справа — стал слева).
##
## МЫШЬ С УРОВНЯ НЕ УХОДИТ. Убежав за край, она возвращается с другой
## стороны и бежит по кругу, пока её не собьют кокосом: уровень засчитан
## только когда перебиты все, и «пересидеть» мышей нельзя.
##
## Три размера: чем мышь БОЛЬШЕ, тем больше очков за попадание и тем
## крупнее у неё габарит, то есть попасть легче. Баланс держится редкостью:
## большие выпадают заметно реже мелких (веса в Arena).

const EDGE_MARGIN := 70.0

const SIZES := [
	{"radius": 15.0, "points": 1, "speed": 215.0, "color": Color8(170, 170, 178)},
	{"radius": 21.0, "points": 2, "speed": 180.0, "color": Color8(150, 146, 162)},
	{"radius": 28.0, "points": 3, "speed": 150.0, "color": Color8(128, 124, 146)},
]

var size_index: int = 0
var points: int = 1
var radius: float = 15.0
var speed: float = 200.0
var dir: int = 1
var prev_x: float = 0.0

var _fur: Color = Color8(170, 170, 178)
var _t: float = 0.0


func setup(index: int, direction: int) -> void:
	size_index = clampi(index, 0, SIZES.size() - 1)
	var conf: Dictionary = SIZES[size_index]
	radius = float(conf["radius"])
	points = int(conf["points"])
	speed = float(conf["speed"])
	_fur = conf["color"]
	dir = direction
	add_to_group("mouse")
	queue_redraw()


func hit_radius() -> float:
	return radius * 1.15


## Ставит мышь за краем экрана с той стороны, откуда она побежит.
## prev_x приравнивается новому x — иначе Arena увидит «переход через
## предмет» на скачке координаты и столкнёт всё, что стоит на полке.
func enter_from_edge(shelf_top: float, viewport_width: float) -> void:
	var x := -EDGE_MARGIN if dir > 0 else viewport_width + EDGE_MARGIN
	position = Vector2(x, shelf_top - radius * 0.95)
	prev_x = x


func _process(delta: float) -> void:
	prev_x = position.x
	position.x += float(dir) * speed * delta
	_t += delta
	queue_redraw()
	var vp := get_viewport_rect().size
	# по кругу: за краем — обратно с противоположной стороны
	if position.x < -EDGE_MARGIN:
		position.x = vp.x + EDGE_MARGIN
		prev_x = position.x
	elif position.x > vp.x + EDGE_MARGIN:
		position.x = -EDGE_MARGIN
		prev_x = position.x


func _draw() -> void:
	var r := radius
	var facing := float(dir)
	var dark := _fur.darkened(0.18)
	var ear := Color8(236, 186, 190)

	# хвост — виляет на бегу
	var tail_wag := sin(_t * 9.0) * r * 0.25
	draw_polyline(PackedVector2Array([
		Vector2(-facing * r * 0.85, r * 0.1),
		Vector2(-facing * r * 1.5, r * 0.1 + tail_wag),
		Vector2(-facing * r * 1.95, r * 0.45 + tail_wag),
	]), dark, maxf(2.0, r * 0.14), true)

	# тело
	draw_set_transform(Vector2(0, r * 0.1), 0.0, Vector2(1.25, 0.95))
	draw_circle(Vector2.ZERO, r * 0.82, _fur)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# ухо
	draw_circle(Vector2(-facing * r * 0.1, -r * 0.55), r * 0.38, _fur)
	draw_circle(Vector2(-facing * r * 0.1, -r * 0.55), r * 0.22, ear)

	# голова и мордочка
	draw_circle(Vector2(facing * r * 0.72, -r * 0.05), r * 0.52, _fur)
	draw_circle(Vector2(facing * r * 1.1, -r * 0.08), r * 0.12, Color8(40, 36, 40))
	draw_circle(Vector2(facing * r * 0.88, -r * 0.22), r * 0.1, Color(0.1, 0.1, 0.12))

	# лапы — простая перебежка
	var step := sin(_t * 12.0) * r * 0.22
	for side in [-1.0, 1.0]:
		draw_line(
			Vector2(facing * side * r * 0.3, r * 0.6),
			Vector2(facing * side * r * 0.3 + step * side, r * 0.95),
			dark, maxf(2.0, r * 0.12)
		)
