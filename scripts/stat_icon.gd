extends Control
## Ikon kecil yang digambar lewat kode. kind: coin, star, paw, speaker, screen, heart,
## person, pause, check, refresh, warn, sparkle, house, forward, menu, info, star_off. Properti color dipakai ikon satu warna (paw, person, pause, check, refresh).
## Digambar di kotak 30x30 lalu diskalakan mengikuti ukuran kontrol.

var kind: String = "coin":
    set(v):
        kind = v
        queue_redraw()

const BROWN := Color("6b4226")

var color: Color = BROWN:
    set(v):
        color = v
        queue_redraw()


func _init() -> void:
    custom_minimum_size = Vector2(30, 30)
    size_flags_vertical = Control.SIZE_SHRINK_CENTER
    size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
    var k := minf(size.x, size.y) / 30.0
    draw_set_transform(size / 2.0 - Vector2(15, 15) * k, 0.0, Vector2(k, k))
    match kind:
        "coin":
            var c := Vector2(15, 15)
            draw_circle(c, 14.0, BROWN)
            draw_circle(c, 11.5, Color("ffc933"))
            draw_arc(c, 7.0, 0.0, TAU, 24, Color("e29a12"), 2.0)
        "star":
            var c2 := Vector2(15, 15)
            var pts := PackedVector2Array()
            for i in range(10):
                var r := 14.0 if i % 2 == 0 else 6.0
                var a := -PI / 2.0 + i * PI / 5.0
                pts.append(c2 + Vector2(cos(a), sin(a)) * r)
            draw_colored_polygon(pts, Color("ffcf3d"))
            pts.append(pts[0])
            draw_polyline(pts, BROWN, 2.0)
        "paw":
            draw_circle(Vector2(15, 19), 7.0, color)
            draw_circle(Vector2(6.5, 12), 3.4, color)
            draw_circle(Vector2(11.5, 7), 3.6, color)
            draw_circle(Vector2(18.5, 7), 3.6, color)
            draw_circle(Vector2(23.5, 12), 3.4, color)
        "speaker":
            draw_colored_polygon(PackedVector2Array([
                Vector2(3, 11), Vector2(9, 11), Vector2(16, 5),
                Vector2(16, 25), Vector2(9, 19), Vector2(3, 19)]), BROWN)
            draw_arc(Vector2(16, 15), 6.0, -0.9, 0.9, 12, BROWN, 2.5)
            draw_arc(Vector2(16, 15), 10.0, -0.9, 0.9, 12, BROWN, 2.5)
        "screen":
            draw_rect(Rect2(3, 5, 24, 16), BROWN, false, 3.0)
            draw_line(Vector2(15, 21), Vector2(15, 26), BROWN, 3.0)
            draw_line(Vector2(9, 26), Vector2(21, 26), BROWN, 3.0)
        "heart":
            var pink := Color("f26b83")
            draw_circle(Vector2(10, 11), 6.5, pink)
            draw_circle(Vector2(20, 11), 6.5, pink)
            draw_colored_polygon(PackedVector2Array([
                Vector2(4, 14), Vector2(26, 14), Vector2(15, 26)]), pink)
        "person":
            draw_circle(Vector2(15, 9.5), 6.2, color)
            var body := PackedVector2Array()
            for i in range(17):
                var a := PI + PI * float(i) / 16.0
                body.append(Vector2(15.0 + cos(a) * 11.5, 27.0 + sin(a) * 11.0))
            draw_colored_polygon(body, color)
        "pause":
            draw_rect(Rect2(7, 6, 6, 18), color)
            draw_rect(Rect2(17, 6, 6, 18), color)
        "check":
            var pts3 := PackedVector2Array([Vector2(5, 16), Vector2(12, 23), Vector2(25, 7)])
            draw_polyline(pts3, Color(0.22, 0.45, 0.14), 8.0)
            draw_polyline(pts3, color, 5.0)
        "refresh":
            var rc := Vector2(15, 15)
            draw_arc(rc, 9.0, -2.6, 0.9, 20, Color(0.76, 0.33, 0.45), 6.0)
            draw_arc(rc, 9.0, 0.5, 4.0, 20, Color(0.76, 0.33, 0.45), 6.0)
            draw_arc(rc, 9.0, -2.6, 0.9, 20, color, 3.5)
            draw_arc(rc, 9.0, 0.5, 4.0, 20, color, 3.5)
            draw_colored_polygon(PackedVector2Array([Vector2(21, 2), Vector2(27, 11), Vector2(17, 11)]), color)
            draw_colored_polygon(PackedVector2Array([Vector2(9, 28), Vector2(3, 19), Vector2(13, 19)]), color)
        "warn":
            draw_circle(Vector2(15, 15), 14.0, BROWN)
            draw_circle(Vector2(15, 15), 11.5, Color("fff4df"))
            draw_rect(Rect2(13.3, 7.0, 3.4, 10.0), BROWN)
            draw_circle(Vector2(15, 21.5), 2.1, BROWN)
        "sparkle":
            var sp := PackedVector2Array()
            for i in range(8):
                var rr := 14.0 if i % 2 == 0 else 3.6
                var aa := -PI / 2.0 + float(i) * PI / 4.0
                sp.append(Vector2(15, 15) + Vector2(cos(aa), sin(aa)) * rr)
            draw_colored_polygon(sp, Color("ffd84a"))
            sp.append(sp[0])
            draw_polyline(sp, Color("f2b01e"), 1.5)
        "star_off":
            var c3 := Vector2(15, 15)
            var pts4 := PackedVector2Array()
            for i in range(10):
                var r4 := 14.0 if i % 2 == 0 else 6.2
                var a4 := -PI / 2.0 + i * PI / 5.0
                pts4.append(c3 + Vector2(cos(a4), sin(a4)) * r4)
            draw_colored_polygon(pts4, Color("cfcac2"))
            pts4.append(pts4[0])
            draw_polyline(pts4, Color("8f7d6c"), 2.4, true)
        "house":
            var ol := Color("7a4a22")
            draw_rect(Rect2(5, 14, 20, 14), ol)
            draw_rect(Rect2(7, 15, 16, 11.5), color)
            var roof := PackedVector2Array([Vector2(0.5, 16.5), Vector2(15, 2.5), Vector2(29.5, 16.5)])
            draw_colored_polygon(roof, ol)
            draw_colored_polygon(PackedVector2Array([Vector2(4.2, 15), Vector2(15, 5.2), Vector2(25.8, 15)]), color)
            draw_rect(Rect2(12, 18, 6, 9), ol)
        "forward":
            var ol2 := Color("7a4a22")
            for ox in [0.0, 12.0]:
                var tri := PackedVector2Array([Vector2(2 + ox, 4), Vector2(16 + ox, 15), Vector2(2 + ox, 26)])
                draw_colored_polygon(tri, ol2)
                draw_colored_polygon(PackedVector2Array([Vector2(4.6 + ox, 8.4), Vector2(12.6 + ox, 15), Vector2(4.6 + ox, 21.6)]), color)
        "menu":
            var ol3 := Color("7a4a22")
            for yy in [5.0, 12.0, 19.0]:
                draw_rect(Rect2(2.5, yy - 1.5, 25, 8), ol3)
                draw_rect(Rect2(4, yy, 22, 5), color)
        "info":
            draw_circle(Vector2(15, 15), 14.0, Color("a35f2b"))
            draw_arc(Vector2(15, 15), 11.5, 0.0, TAU, 28, Color("f5d9b5"), 1.6, true)
            draw_rect(Rect2(13.3, 7.0, 3.4, 10.0), Color.WHITE)
            draw_circle(Vector2(15, 21.5), 2.1, Color.WHITE)
