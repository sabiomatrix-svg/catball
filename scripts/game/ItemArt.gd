extends RefCounted

## Предметы, которые мыши сталкивают с полок. Рисуются одним кодом и на
## полке (ShelfItem), и в падении (FallingItem) — иначе предмет менял бы
## вид в момент падения.

const KINDS := 5


static func radius_for(kind: int) -> float:
	match kind % KINDS:
		0: return 22.0   # ваза
		1: return 20.0   # чашка
		2: return 24.0   # книга
		3: return 19.0   # клубок
		_: return 21.0   # банка


static func draw_item(ci: CanvasItem, center: Vector2, kind: int, spin: float = 0.0) -> void:
	var r := radius_for(kind)
	match kind % KINDS:
		0:
			_draw_vase(ci, center, r, spin)
		1:
			_draw_cup(ci, center, r, spin)
		2:
			_draw_book(ci, center, r, spin)
		3:
			_draw_yarn(ci, center, r, spin)
		_:
			_draw_jar(ci, center, r, spin)


static func _rot(p: Vector2, spin: float) -> Vector2:
	return p.rotated(spin)


static func _poly(ci: CanvasItem, center: Vector2, pts: Array, spin: float, col: Color) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(center + _rot(p, spin))
	ci.draw_colored_polygon(out, col)


static func _draw_vase(ci: CanvasItem, c: Vector2, r: float, spin: float) -> void:
	_poly(ci, c, [
		Vector2(-r * 0.45, -r), Vector2(r * 0.45, -r),
		Vector2(r * 0.7, r * 0.6), Vector2(-r * 0.7, r * 0.6),
	], spin, Color8(104, 164, 196))
	_poly(ci, c, [
		Vector2(-r * 0.5, -r), Vector2(r * 0.5, -r),
		Vector2(r * 0.5, -r * 0.7), Vector2(-r * 0.5, -r * 0.7),
	], spin, Color8(142, 194, 220))


static func _draw_cup(ci: CanvasItem, c: Vector2, r: float, spin: float) -> void:
	_poly(ci, c, [
		Vector2(-r * 0.6, -r * 0.7), Vector2(r * 0.6, -r * 0.7),
		Vector2(r * 0.45, r * 0.8), Vector2(-r * 0.45, r * 0.8),
	], spin, Color8(236, 232, 224))
	ci.draw_arc(c + _rot(Vector2(r * 0.72, 0), spin), r * 0.34, 0, TAU, 14,
		Color8(236, 232, 224), 4.0, true)


static func _draw_book(ci: CanvasItem, c: Vector2, r: float, spin: float) -> void:
	_poly(ci, c, [
		Vector2(-r, -r * 0.6), Vector2(r, -r * 0.6),
		Vector2(r, r * 0.6), Vector2(-r, r * 0.6),
	], spin, Color8(176, 84, 72))
	_poly(ci, c, [
		Vector2(-r * 0.86, -r * 0.42), Vector2(r * 0.9, -r * 0.42),
		Vector2(r * 0.9, -r * 0.2), Vector2(-r * 0.86, -r * 0.2),
	], spin, Color8(232, 224, 206))


static func _draw_yarn(ci: CanvasItem, c: Vector2, r: float, spin: float) -> void:
	ci.draw_circle(c, r, Color8(196, 128, 176))
	for i in range(3):
		var a := spin + float(i) * PI / 3.0
		ci.draw_arc(c, r * 0.68, a, a + PI * 1.1, 14, Color8(164, 96, 146), 3.0, true)


static func _draw_jar(ci: CanvasItem, c: Vector2, r: float, spin: float) -> void:
	_poly(ci, c, [
		Vector2(-r * 0.62, -r * 0.8), Vector2(r * 0.62, -r * 0.8),
		Vector2(r * 0.62, r * 0.85), Vector2(-r * 0.62, r * 0.85),
	], spin, Color8(150, 196, 142))
	_poly(ci, c, [
		Vector2(-r * 0.7, -r), Vector2(r * 0.7, -r),
		Vector2(r * 0.7, -r * 0.74), Vector2(-r * 0.7, -r * 0.74),
	], spin, Color8(116, 100, 86))
