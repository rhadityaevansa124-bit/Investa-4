extends Control
## Layar ending SEMENTARA: tampil setelah Shift Sore di lokasi terakhir selesai dengan lulus.
##
## Urutan: latar zoom masuk -> huruf T-A-M-A-T jatuh satu per satu (pop + bunyi + percikan)
## -> kilatan + ledakan konfeti -> kilau menyapu huruf -> angka Koin/Reputasi/Lokasi muncul
## berurutan. Setelahnya: huruf bergelombang, kucing melompat, tombol bernapas, latar
## bergeser halus mengikuti kursor (parallax). Seluruh latar adalah satu gambar
## (ending_art.png) yang dianimasikan lewat shader; huruf judul adalah sprite terpisah.

const UI := preload("res://scripts/ui_style.gd")
const ART_PATH := "res://assets/ui/ending/ending_art.png"
const SHADER_PATH := "res://assets/ui/ending/ending_anim.gdshader"
const SHINE_PATH := "res://assets/ui/ending/title_shine.gdshader"
const SCREEN := Vector2(1280, 696)
const NUM_COLOR := Color("5b3a1e")
const ART_ZOOM := 1.03            # sedikit diperbesar supaya parallax tidak membuka tepi
const PARALLAX := 9.0             # px geser maksimum

# Koordinat dalam piksel gambar asli (1672 x 941)
const BTN_AGAIN := Rect2(445, 580, 375, 102)
const BTN_MENU := Rect2(848, 580, 382, 102)
const STAT_COINS := Vector2(579, 488)
const STAT_REP := Vector2(878, 488)
const STAT_LOC := Vector2(1172, 488)
const SPARKLES := [
	Vector2(485, 70), Vector2(1195, 75), Vector2(300, 330), Vector2(1395, 350), Vector2(840, 58),
]

# Judul TAMAT: tiap huruf = Rect2(x, y, lebar, tinggi) pada aset asli title (2172 x 724)
const TITLE_ORIGIN := Vector2(2, 121)
const TITLE_SIZE := Vector2(2168, 495)
const TITLE_WIDTH := 340.0        # lebar judul dalam piksel gambar latar
const TITLE_CENTER := Vector2(840, 141)   # di tengah kotak judul pada gambar
const LETTERS := [
	Rect2(0, 119, 442, 499), Rect2(392, 120, 458, 483), Rect2(846, 119, 487, 482),
	Rect2(1329, 119, 458, 483), Rect2(1739, 120, 433, 497),
]
# Area kotak judul pada gambar (piksel gambar asli). Semua animasi judul dipotong (clip)
# di area ini sehingga huruf/cahaya tidak pernah terlihat keluar dari kotak.
const TITLE_BOX := Rect2(520, 90, 640, 104)
const LETTER_GAP := 0.24          # detik antar huruf
const LETTER_START := 0.7

var _alive := true
var _art: TextureRect
var _scale := 1.0
var _mat: ShaderMaterial
var _letters: Array[TextureRect] = []
var _letter_base: Array[Vector2] = []
var _glow: TextureRect
var _title_clip: Control
var _wave := false
var _wave_t := 0.0
var _parallax_on := false
var _art_base := Vector2.ZERO
var _confetti_on := false
var _stat_labels: Array[Label] = []


func _ready() -> void:
    var tex: Texture2D = load(ART_PATH)
    var img := tex.get_size()
    _scale = maxf(SCREEN.x / img.x, SCREEN.y / img.y)   # penuhi layar (cover), tengah
    var art_size := img * _scale

    var base := ColorRect.new()
    base.color = Color("2a1a10")
    add_child(base)
    base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    _art = TextureRect.new()
    _art.texture = tex
    _art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _art.stretch_mode = TextureRect.STRETCH_SCALE
    _art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    _art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _art.size = art_size
    _art_base = (SCREEN - art_size) * 0.5
    _art.position = _art_base
    _art.pivot_offset = art_size * 0.5
    _mat = ShaderMaterial.new()
    _mat.shader = load(SHADER_PATH)
    _mat.set_shader_parameter("img_size", img)
    _mat.set_shader_parameter("hover_a", 0.0)
    _mat.set_shader_parameter("hover_b", 0.0)
    _mat.set_shader_parameter("cat_boost", 1.0)
    _art.material = _mat
    add_child(_art)

    _build_title()
    var coins_lbl := _stat_label(STAT_COINS)
    var rep_lbl := _stat_label(STAT_REP)
    var loc_lbl := _stat_label(STAT_LOC)
    var loc_total := GameState.LOCATIONS.size()
    loc_lbl.text = "%d / %d" % [loc_total, loc_total]
    _stat_labels = [coins_lbl, rep_lbl, loc_lbl]
    for l in _stat_labels:
        l.modulate.a = 0.0

    _add_hotspot(BTN_AGAIN, "hover_a", _on_again)
    _add_hotspot(BTN_MENU, "hover_b", _on_menu)
    _build_sparkles()

    # 1) Latar zoom-in + fade
    _art.modulate.a = 0.0
    _art.scale = Vector2.ONE * 1.12
    var t := create_tween().set_parallel(true)
    t.tween_property(_art, "modulate:a", 1.0, 0.5)
    t.tween_property(_art, "scale", Vector2.ONE * ART_ZOOM, 1.2).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)

    # 2) Huruf muncul satu per satu
    await get_tree().create_timer(LETTER_START).timeout
    for i in range(_letters.size()):
        if not _alive:
            return
        _drop_letter(i)
        if i == _letters.size() - 1:
            _play_fanfare()   # pickup terompet ikut huruf terakhir, dentuman akord pas di klimaks
        await get_tree().create_timer(LETTER_GAP).timeout
    await get_tree().create_timer(0.35).timeout
    if not _alive:
        return

    # 3) Klimaks: kilatan + ledakan konfeti + kilau + meong
    _wave = true
    _flash()
    _confetti_burst(_p(TITLE_CENTER), 46)
    _shine_loop()
    Audio.meow("happy")
    _glow_pulse()
    _confetti_on = true
    _build_confetti()

    # 4) Angka muncul berurutan
    await get_tree().create_timer(0.45).timeout
    if not _alive:
        return
    Audio.sfx("coins", 0.0, -6.0)
    _reveal_stat(coins_lbl, GameState.coins, 0.0)
    _reveal_stat(rep_lbl, GameState.stars, 0.18)
    _reveal_stat(loc_lbl, -1, 0.36)
    await get_tree().create_timer(0.3).timeout
    _parallax_on = true   # setelah getaran selesai agar tidak bentrok


func _exit_tree() -> void:
    _alive = false   # volume musik dipulihkan otomatis oleh Audio saat scene berikutnya masuk


## Fanfare meriah (terompet, lonceng, marimba, tepuk tangan). Musik latar diredam sebentar
## agar fanfare jelas terdengar, lalu dikembalikan.
func _play_fanfare() -> void:
    Audio.sfx("fanfare", 0.0, -4.0)
    Audio.set_music_db(Audio.MUSIC_DB_MENU - 9.0, 0.25)
    await get_tree().create_timer(4.0).timeout
    if _alive:
        Audio.set_music_db(Audio.MUSIC_DB_MENU, 1.2)


func _process(delta: float) -> void:
    if _wave:
        _wave_t += delta
        for i in range(_letters.size()):
            var l := _letters[i]
            var ph := _wave_t * 3.2 - float(i) * 0.75
            l.position.y = _letter_base[i].y - sin(ph) * 3.5 * _scale
            l.rotation = sin(ph + 0.6) * 0.025
    if _parallax_on:
        var m := get_viewport().get_mouse_position()
        var off := (SCREEN * 0.5 - m) / (SCREEN * 0.5)
        off = off.clamp(Vector2(-1, -1), Vector2(1, 1)) * PARALLAX
        _art.position = _art.position.lerp(_art_base + off, clampf(delta * 5.0, 0.0, 1.0))


## Posisi/ukuran dari koordinat gambar ke koordinat lokal _art.
func _p(v: Vector2) -> Vector2:
    return v * _scale


# ---------------------------------------------------------------- Judul TAMAT
func _build_title() -> void:
    _title_clip = Control.new()
    _title_clip.clip_contents = true
    _title_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _title_clip.position = _p(TITLE_BOX.position)
    _title_clip.size = _p(TITLE_BOX.size)
    _art.add_child(_title_clip)

    # cahaya lembut di belakang judul
    var grad := Gradient.new()
    grad.colors = PackedColorArray([Color(1.0, 0.86, 0.45, 0.75), Color(1.0, 0.7, 0.25, 0.0)])
    var gt := GradientTexture2D.new()
    gt.gradient = grad
    gt.fill = GradientTexture2D.FILL_RADIAL
    gt.fill_from = Vector2(0.5, 0.5)
    gt.fill_to = Vector2(1.0, 0.5)
    gt.width = 256
    gt.height = 256
    _glow = TextureRect.new()
    _glow.texture = gt
    _glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _glow.stretch_mode = TextureRect.STRETCH_SCALE
    _glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var gs := _p(Vector2(TITLE_WIDTH * 1.25, TITLE_WIDTH * 0.5))
    _glow.size = gs
    _glow.position = _p(TITLE_CENTER) - gs * 0.5 - _title_clip.position
    _glow.pivot_offset = gs * 0.5
    var add_mat := CanvasItemMaterial.new()
    add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    _glow.material = add_mat
    _glow.modulate.a = 0.0
    _title_clip.add_child(_glow)

    var k := TITLE_WIDTH / TITLE_SIZE.x
    var top_left := TITLE_CENTER - TITLE_SIZE * k * 0.5
    var shine: Shader = load(SHINE_PATH)
    for i in range(LETTERS.size()):
        var r: Rect2 = LETTERS[i]
        var rect := TextureRect.new()
        rect.texture = load("res://assets/ui/ending/title_%d.png" % (i + 1))
        rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        rect.stretch_mode = TextureRect.STRETCH_SCALE
        rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
        rect.size = _p(r.size * k)
        rect.position = _p(top_left + (r.position - TITLE_ORIGIN) * k) - _title_clip.position
        rect.pivot_offset = rect.size * 0.5
        var sm := ShaderMaterial.new()
        sm.shader = shine
        sm.set_shader_parameter("sweep", -0.5)
        rect.material = sm
        rect.modulate.a = 0.0
        rect.scale = Vector2.ZERO
        _title_clip.add_child(rect)
        _letters.append(rect)
        _letter_base.append(rect.position)


func _drop_letter(i: int) -> void:
    var l := _letters[i]
    var base := _letter_base[i]
    var dir := -1.0 if i % 2 == 0 else 1.0
    # muncul dari titik sedikit di bawah posisi akhir, membesar dengan efek "pop" (di dalam kotak)
    l.position = base + Vector2(0.0, _p(Vector2(0, 26)).y)
    l.rotation = 0.45 * dir
    l.scale = Vector2.ONE * 0.2
    l.modulate.a = 0.0
    var t := create_tween().set_parallel(true)
    t.tween_property(l, "modulate:a", 1.0, 0.12)
    t.tween_property(l, "position", base, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(l, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(l, "rotation", 0.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    # bunyi + percikan saat huruf "klik" ke tempatnya, lalu gepeng sesaat
    get_tree().create_timer(0.22).timeout.connect(_on_letter_land.bind(i))
    get_tree().create_timer(0.45).timeout.connect(_squash.bind(l))
    if i == 0:
        create_tween().tween_property(_glow, "modulate:a", 0.35, 0.6)


func _on_letter_land(i: int) -> void:
    if not _alive:
        return
    Audio.sfx("click", 0.12, -2.0)
    _burst(_letter_base[i] + _letters[i].size * Vector2(0.5, 0.5), 6, 22.0, _title_clip)


func _squash(l: TextureRect) -> void:
    if not _alive:
        return
    var t := create_tween()
    t.tween_property(l, "scale", Vector2(1.06, 0.94), 0.07)
    t.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _glow_pulse() -> void:
    var t := create_tween().set_loops()
    t.tween_property(_glow, "modulate:a", 0.2, 1.2).set_trans(Tween.TRANS_SINE)
    t.tween_property(_glow, "modulate:a", 0.4, 1.2).set_trans(Tween.TRANS_SINE)


func _shine_loop() -> void:
    while _alive:
        for i in range(_letters.size()):
            var m := _letters[i].material as ShaderMaterial
            m.set_shader_parameter("sweep", -0.3)
            var tw := create_tween()
            tw.tween_interval(0.1 * float(i))
            tw.tween_method(func(v: float): m.set_shader_parameter("sweep", v), -0.3, 1.5, 0.6)
        await get_tree().create_timer(3.6).timeout


func _flash() -> void:
    var f := ColorRect.new()
    f.color = Color(1, 1, 0.9, 0.38)
    f.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(f)
    f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var tw := create_tween()
    tw.tween_property(f, "color:a", 0.0, 0.5)
    tw.tween_callback(f.queue_free)
    # getar singkat
    var shake := create_tween()
    for n in range(5):
        shake.tween_property(_art, "position", _art.position + Vector2(randf_range(-5, 5), randf_range(-4, 4)), 0.03)
    shake.tween_property(_art, "position", _art_base, 0.06)


# ------------------------------------------------------------------ Angka
func _stat_label(center_img: Vector2) -> Label:
    var l := UI.fancy_label("0", 40, NUM_COLOR)
    l.size = _p(Vector2(190, 80))
    l.position = _p(center_img) - l.size * 0.5
    l.pivot_offset = l.size * 0.5
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _art.add_child(l)
    return l


func _reveal_stat(l: Label, value: int, delay: float) -> void:
    l.scale = Vector2.ONE * 0.5
    var pop := create_tween().set_parallel(true)
    pop.tween_property(l, "modulate:a", 1.0, 0.2).set_delay(delay)
    pop.tween_property(l, "scale", Vector2.ONE, 0.45).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    if value < 0:
        return   # teks tetap (mis. "4 / 4")
    if value >= 100000:
        l.add_theme_font_size_override("font_size", 30)
    var tw := create_tween()
    tw.tween_interval(delay)
    tw.tween_method(func(v: float): l.text = str(int(round(v))), 0.0, float(value), 1.2) \
        .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tw.tween_callback(func(): l.text = str(value))


# ------------------------------------------------------------------ Tombol
func _add_hotspot(rect_img: Rect2, param: String, action: Callable) -> void:
    var b := Button.new()
    var empty := StyleBoxEmpty.new()
    for st in ["normal", "hover", "pressed", "focus", "disabled"]:
        b.add_theme_stylebox_override(st, empty)
    b.focus_mode = Control.FOCUS_NONE
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.position = _p(rect_img.position)
    b.size = _p(rect_img.size)
    b.mouse_entered.connect(func(): _tween_hover(param, 1.0))
    b.mouse_exited.connect(func(): _tween_hover(param, 0.0))
    b.pressed.connect(action)
    _art.add_child(b)


func _tween_hover(param: String, to: float) -> void:
    var from: float = _mat.get_shader_parameter(param)
    var tw := create_tween()
    tw.tween_method(func(v: float): _mat.set_shader_parameter(param, v), from, to, 0.15)


# ------------------------------------------------------ Efek: kilau & konfeti
func _star_polygon() -> PackedVector2Array:
    return PackedVector2Array([
        Vector2(0, -1), Vector2(0.28, -0.28), Vector2(1, 0), Vector2(0.28, 0.28),
        Vector2(0, 1), Vector2(-0.28, 0.28), Vector2(-1, 0), Vector2(-0.28, -0.28)])


## Kilau bintang 4 sudut yang berkedip.
func _build_sparkles() -> void:
    for i in range(SPARKLES.size()):
        var star := Polygon2D.new()
        star.polygon = _star_polygon()
        star.color = Color("fff6c8")
        star.position = _p(SPARKLES[i])
        var sz := 14.0 + float(i % 3) * 6.0
        star.scale = Vector2.ZERO
        _art.add_child(star)
        var tw := create_tween().set_loops()
        tw.tween_interval(2.2 + 0.35 * float(i))
        tw.tween_property(star, "scale", Vector2(sz, sz), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        tw.parallel().tween_property(star, "rotation", 0.5, 0.45)
        tw.tween_property(star, "scale", Vector2.ZERO, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        tw.tween_callback(func(): star.rotation = 0.0)
        tw.tween_interval(1.2 + 0.2 * float(i % 4))


## Percikan kecil yang menyebar dari satu titik (koordinat lokal _art).
func _burst(at: Vector2, count: int, dist: float, parent: Node = null) -> void:
    var host: Node = parent if parent != null else _art
    var colors := [Color("fff6c8"), Color("ffd60a"), Color("ff9f43"), Color("ffffff")]
    for n in range(count):
        var s := Polygon2D.new()
        s.polygon = _star_polygon()
        s.color = colors[n % colors.size()]
        s.position = at
        var sz := randf_range(4.0, 8.0)
        s.scale = Vector2(sz, sz)
        host.add_child(s)
        var ang := randf_range(0.0, TAU)
        var d := randf_range(0.5, 1.0) * dist
        var t := create_tween().set_parallel(true)
        t.tween_property(s, "position", at + Vector2(cos(ang), sin(ang)) * d, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        t.tween_property(s, "scale", Vector2.ZERO, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        t.tween_property(s, "rotation", randf_range(-3.0, 3.0), 0.55)
        t.finished.connect(s.queue_free)


## Ledakan konfeti dari satu titik, jatuh dengan gravitasi.
func _confetti_burst(at: Vector2, count: int) -> void:
    var colors := [Color("ffd60a"), Color("ff6e8c"), Color("5abeff"), Color("ff9f43"), Color("ffffff")]
    for n in range(count):
        var c := ColorRect.new()
        c.color = colors[n % colors.size()]
        c.size = Vector2(randf_range(7, 12), randf_range(11, 17))
        c.pivot_offset = c.size * 0.5
        c.mouse_filter = Control.MOUSE_FILTER_IGNORE
        c.position = at
        _art.add_child(c)
        var ang := randf_range(-PI * 0.95, -PI * 0.05)      # menyebar ke atas
        var power := randf_range(120.0, 330.0)
        var peak := at + Vector2(cos(ang), sin(ang)) * power
        var land := Vector2(peak.x + randf_range(-60, 60), at.y + 360.0 + randf_range(0, 120))
        var t := create_tween()
        t.tween_property(c, "position", peak, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        t.parallel().tween_property(c, "rotation", randf_range(-6.0, 6.0), 0.45)
        t.tween_property(c, "position", land, randf_range(1.1, 1.8)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        t.parallel().tween_property(c, "modulate:a", 0.0, 1.6).set_delay(0.6)
        t.finished.connect(c.queue_free)


## Hujan konfeti halus yang berulang.
func _build_confetti() -> void:
    var colors := [Color("ffd60a"), Color("ff6e8c"), Color("5abeff"), Color("ff9f43"), Color("ffffff")]
    for i in range(26):
        var c := ColorRect.new()
        c.color = colors[i % colors.size()]
        c.size = Vector2(randf_range(7, 12), randf_range(11, 17))
        c.pivot_offset = c.size * 0.5
        c.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(c)
        _drop(c, randf_range(0.0, 4.0))


func _drop(c: ColorRect, delay: float) -> void:
    if not _alive:
        return
    var x0 := randf_range(0.0, SCREEN.x)
    c.position = Vector2(x0, -30.0)
    c.rotation = randf_range(0.0, TAU)
    var dur := randf_range(4.0, 6.5)
    var t := create_tween().set_parallel(true)
    t.tween_property(c, "position:y", SCREEN.y + 30.0, dur).set_delay(delay)
    t.tween_property(c, "position:x", x0 + randf_range(-90.0, 90.0), dur).set_delay(delay)
    t.tween_property(c, "rotation", c.rotation + randf_range(-7.0, 7.0), dur).set_delay(delay)
    t.finished.connect(func(): _drop(c, 0.0))


# ------------------------------------------------------------------ Navigasi
func _on_again() -> void:
    # Mulai dari Kafe Kota lagi; progres, koin, dan resep tetap tersimpan.
    GameState.current_location = 0
    GameState.save_game()
    GameState.go_to("res://scenes/shift_select.tscn")


func _on_menu() -> void:
    GameState.go_to("res://scenes/main_menu.tscn")
