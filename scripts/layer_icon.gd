extends Control
## Lapisan bahan TAMPAK SAMPING untuk tumpukan perakitan (burger simulator).
## Tiap bahan punya tinggi & lebar sendiri; ditumpuk berurutan dari bawah ke atas.

const OUTLINE := Color("6b4226")
const SCALE := 1.3

## tinggi dasar lapisan (px, sebelum SCALE)
const HEIGHTS := {
    "bun_bottom": 16, "bun_top": 24, "patty": 14, "cheese": 12, "lettuce": 12,
    "tomato": 10, "bread": 13, "egg": 12, "sausage": 16, "sauce": 9,
    "pancake": 14, "butter": 12, "syrup": 12, "dough": 11, "pepperoni": 9,
}
const WIDTHS := {"butter": 64, "sausage": 140, "sauce": 130, "bun_top": 144, "bun_bottom": 144}
const DEFAULT_W := 150.0

var kind: String = "patty"


static func layer_height(k: String) -> float:
    return float(HEIGHTS.get(k, 12)) * SCALE


static func layer_width(k: String) -> float:
    return float(WIDTHS.get(k, DEFAULT_W))


## Tinggi total tumpukan (dengan tumpang-tindih antar lapisan).
static func stack_height(kinds: Array) -> float:
    var h := 0.0
    for k in kinds:
        h += layer_height(str(k)) * 0.78
    return h + 6.0


func _init(k: String = "patty") -> void:
    kind = k
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    size = Vector2(layer_width(k), layer_height(k))
    custom_minimum_size = size


func _slab(r: Rect2, col: Color, radius: int = 6) -> void:
    var sb := StyleBoxFlat.new()
    sb.bg_color = col
    sb.border_color = OUTLINE
    sb.set_border_width_all(2)
    sb.set_corner_radius_all(radius)
    draw_style_box(sb, r)


func _poly(pts: PackedVector2Array, col: Color) -> void:
    draw_colored_polygon(pts, col)
    var closed := pts.duplicate()
    closed.append(pts[0])
    draw_polyline(closed, OUTLINE, 2.0, true)


func _draw() -> void:
    var w := size.x
    var h := size.y
    match kind:
        "bun_bottom":
            _slab(Rect2(0, 0, w, h), Color("e0a14a"), 8)
        "bun_top":
            var dome := PackedVector2Array()
            for i in range(25):
                var a := PI + PI * float(i) / 24.0
                dome.append(Vector2(w / 2.0 + cos(a) * (w / 2.0 - 1.0), h - 1.0 + sin(a) * (h - 2.0)))
            _poly(dome, Color("e8a94f"))
            for fx in [0.28, 0.42, 0.58, 0.72]:
                draw_circle(Vector2(w * fx, h * (0.42 if fx in [0.42, 0.58] else 0.6)), 2.4, Color("fff1c9"))
        "patty":
            _slab(Rect2(0, 0, w, h), Color("7a4a2b"), 7)
            draw_line(Vector2(10, h * 0.35), Vector2(w - 10, h * 0.35), Color("9a6238"), 2.0)
        "cheese":
            var sh := h * 0.55
            var pts := PackedVector2Array([
                Vector2(2, 1), Vector2(w - 2, 1), Vector2(w - 2, sh), Vector2(w * 0.78, sh),
                Vector2(w * 0.70, h - 1), Vector2(w * 0.62, sh), Vector2(w * 0.30, sh),
                Vector2(w * 0.22, h * 0.9), Vector2(w * 0.14, sh), Vector2(2, sh)])
            _poly(pts, Color("f6c945"))
        "lettuce":
            var pts := PackedVector2Array()
            for i in range(0, 31):
                var x := 2.0 + (w - 4.0) * float(i) / 30.0
                pts.append(Vector2(x, h * 0.35 + sin(x * 0.45) * h * 0.18))
            for i in range(30, -1, -1):
                var x2 := 2.0 + (w - 4.0) * float(i) / 30.0
                pts.append(Vector2(x2, h * 0.70 + sin(x2 * 0.45 + 1.6) * h * 0.2))
            _poly(pts, Color("7bc67b"))
        "tomato":
            _slab(Rect2(4, 0, w - 8, h), Color("d9472f"), 5)
            for fx in [0.25, 0.5, 0.75]:
                draw_circle(Vector2(w * fx, h * 0.5), 2.2, Color("f6b3a4"))
        "bread":
            _slab(Rect2(0, 0, w, h), Color("f3dfa8"), 5)
            draw_line(Vector2(8, h * 0.5), Vector2(w - 8, h * 0.5), Color("fff3cf"), 2.0)
        "egg":
            _slab(Rect2(0, h * 0.30, w, h * 0.70), Color.WHITE, 6)
            var yolk := PackedVector2Array()
            for i in range(17):
                var a := PI + PI * float(i) / 16.0
                yolk.append(Vector2(w / 2.0 + cos(a) * w * 0.17, h * 0.45 + sin(a) * h * 0.45))
            draw_colored_polygon(yolk, Color("ffc928"))
        "sausage":
            _slab(Rect2(0, 0, w, h), Color("c4573f"), int(h / 2.0))
            draw_line(Vector2(14, h * 0.32), Vector2(w - 14, h * 0.32), Color("e98d77"), 2.5)
        "sauce":
            var zig := PackedVector2Array()
            for i in range(14):
                zig.append(Vector2(6.0 + (w - 12.0) * float(i) / 13.0, h * 0.25 if i % 2 == 0 else h * 0.75))
            draw_polyline(zig, Color("d9372b"), 4.0, true)
        "pancake":
            _slab(Rect2(0, 0, w, h), Color("e2a25a"), 9)
            draw_line(Vector2(14, h * 0.3), Vector2(w - 14, h * 0.3), Color("f1c488"), 2.5)
        "butter":
            _slab(Rect2(0, 0, w, h), Color("f8e08e"), 3)
        "syrup":
            var sy := Rect2(0, 0, w, h * 0.55)
            _slab(sy, Color("8a4a1c"), 5)
            for fx in [0.2, 0.5, 0.8]:
                draw_circle(Vector2(w * fx, h * 0.55), h * 0.28, Color("8a4a1c"))
        "dough":
            _slab(Rect2(0, 0, w, h), Color("f1dcb0"), 5)
        "pepperoni":
            _slab(Rect2(w * 0.06, 0, w * 0.88, h), Color("c0392b"), int(h / 2.0))
            for fx in [0.22, 0.4, 0.58, 0.76]:
                draw_circle(Vector2(w * fx, h * 0.5), 1.8, Color("8e2a20"))
        _:
            _slab(Rect2(0, 0, w, h), Color("d9c7a3"), 5)
