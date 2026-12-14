extends Control
## Ikon bahan resep (burger, keju, telur, dst.) yang digambar lewat kode,
## jadi tidak butuh file gambar baru. Pakai: IngredientIcon.new("patty").

const OUTLINE := Color("6b4226")

var kind: String = "patty"
var _s: float = 1.0
var _o: Vector2 = Vector2.ZERO


func _init(k: String = "patty") -> void:
    kind = k
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _p(x: float, y: float) -> Vector2:
    return _o + Vector2(x, y) * _s


func _r(x: float, y: float, w: float, h: float) -> Rect2:
    return Rect2(_p(x, y), Vector2(w, h) * _s)


func _slab(rect: Rect2, col: Color, radius: int = 8) -> void:
    var sb := StyleBoxFlat.new()
    sb.bg_color = col
    sb.border_color = OUTLINE
    sb.set_border_width_all(2)
    sb.set_corner_radius_all(radius)
    draw_style_box(sb, rect)


func _fill(pts: PackedVector2Array, col: Color) -> void:
    draw_colored_polygon(pts, col)
    var closed := pts.duplicate()
    closed.append(pts[0])
    draw_polyline(closed, OUTLINE, 2.0, true)


func _ellipse(cx: float, cy: float, rx: float, ry: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in range(28):
        var a := TAU * float(i) / 28.0
        pts.append(_p(cx + cos(a) * rx, cy + sin(a) * ry))
    return pts


func _draw() -> void:
    _s = minf(size.x, size.y)
    _o = (size - Vector2(_s, _s)) / 2.0
    match kind:
        "bun_bottom":
            _slab(_r(0.05, 0.34, 0.90, 0.40), Color("e0a14a"), 12)
        "bun_top":
            var dome := PackedVector2Array()
            for i in range(21):
                var a := PI + PI * float(i) / 20.0
                dome.append(_p(0.5 + cos(a) * 0.46, 0.74 + sin(a) * 0.50))
            _fill(dome, Color("e8a94f"))
            for pt in [Vector2(0.32, 0.54), Vector2(0.5, 0.42), Vector2(0.68, 0.54), Vector2(0.5, 0.62)]:
                draw_circle(_p(pt.x, pt.y), 0.035 * _s, Color("fff1c9"))
        "patty":
            _slab(_r(0.05, 0.30, 0.90, 0.40), Color("7a4a2b"), 14)
            draw_circle(_p(0.30, 0.48), 0.03 * _s, Color("a56a42"))
            draw_circle(_p(0.55, 0.42), 0.03 * _s, Color("a56a42"))
            draw_circle(_p(0.75, 0.56), 0.03 * _s, Color("a56a42"))
        "cheese":
            _fill(PackedVector2Array([_p(0.04, 0.30), _p(0.96, 0.30), _p(0.96, 0.52), _p(0.64, 0.52), _p(0.40, 0.84), _p(0.30, 0.52), _p(0.04, 0.52)]), Color("f6c945"))
        "lettuce":
            var pts := PackedVector2Array()
            for i in range(0, 17):
                var x := 0.04 + 0.92 * float(i) / 16.0
                pts.append(_p(x, 0.34 + 0.07 * sin(x * 26.0)))
            for i in range(16, -1, -1):
                var x2 := 0.04 + 0.92 * float(i) / 16.0
                pts.append(_p(x2, 0.66 + 0.07 * sin(x2 * 26.0 + 1.5)))
            _fill(pts, Color("7bc67b"))
        "tomato":
            _slab(_r(0.06, 0.34, 0.88, 0.32), Color("d9472f"), 14)
            draw_circle(_p(0.30, 0.50), 0.045 * _s, Color("f6b3a4"))
            draw_circle(_p(0.50, 0.50), 0.045 * _s, Color("f6b3a4"))
            draw_circle(_p(0.70, 0.50), 0.045 * _s, Color("f6b3a4"))
        "bread":
            _slab(_r(0.10, 0.20, 0.80, 0.60), Color("f3dfa8"), 8)
            _slab(_r(0.22, 0.32, 0.56, 0.36), Color("fff3cf"), 5)
        "egg":
            _fill(_ellipse(0.5, 0.52, 0.47, 0.38), Color.WHITE)
            draw_circle(_p(0.5, 0.52), 0.16 * _s, Color("ffc928"))
        "sausage":
            _slab(_r(0.03, 0.30, 0.94, 0.40), Color("c4573f"), 20)
            draw_line(_p(0.16, 0.42), _p(0.80, 0.42), Color("e98d77"), 0.05 * _s, true)
        "sauce":
            var zig := PackedVector2Array()
            for i in range(7):
                zig.append(_p(0.08 + 0.84 * float(i) / 6.0, 0.30 if i % 2 == 0 else 0.70))
            draw_polyline(zig, Color("d9372b"), 0.14 * _s, true)
        "pancake":
            _slab(_r(0.05, 0.32, 0.90, 0.38), Color("e2a25a"), 18)
            draw_line(_p(0.20, 0.42), _p(0.78, 0.42), Color("f1c488"), 0.05 * _s, true)
        "butter":
            _slab(_r(0.18, 0.26, 0.64, 0.46), Color("f8e08e"), 6)
        "syrup":
            _fill(_ellipse(0.5, 0.40, 0.46, 0.24), Color("8a4a1c"))
            draw_circle(_p(0.28, 0.66), 0.09 * _s, Color("8a4a1c"))
            draw_circle(_p(0.58, 0.74), 0.10 * _s, Color("8a4a1c"))
        "dough":
            _fill(_ellipse(0.5, 0.52, 0.47, 0.34), Color("f1dcb0"))
        "pepperoni":
            _fill(_ellipse(0.5, 0.5, 0.36, 0.36), Color("c0392b"))
            draw_circle(_p(0.40, 0.40), 0.045 * _s, Color("8e2a20"))
            draw_circle(_p(0.62, 0.50), 0.045 * _s, Color("8e2a20"))
            draw_circle(_p(0.44, 0.64), 0.045 * _s, Color("8e2a20"))
        _:
            _fill(_ellipse(0.5, 0.5, 0.35, 0.35), Color("d9c7a3"))
