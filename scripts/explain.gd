extends RefCounted
## Isi panel "Begini Caranya!": penjelasan bergambar untuk soal yang salah/terlewat.
## Muncul saat kucing pergi karena kesabaran habis, dan sekali per pelanggan setelah 3x salah sajikan.
## make_icon: Callable(kind: String, variant: int, size: float) -> Control  (dari game.gd)

const UI := preload("res://scripts/ui_style.gd")
const ICON := 40.0


static func fill(col: VBoxContainer, q: Dictionary, make_icon: Callable, variants: Dictionary) -> void:
    col.add_theme_constant_override("separation", 10)
    var sol := UI.fancy_label(str(q.get("solution", "")), 34, UI.BROWN)
    col.add_child(sol)
    var kind: String = q.get("kind", "")
    var target: int = int(q.get("target", 0))
    var n_var: int = int(variants.get(kind, 1))
    match str(q.get("mode", "")):
        "groups":
            for p in range(int(q["plates"])):
                col.add_child(_row("Piring %d" % (p + 1), kind, target, n_var, make_icon, true))
            _caption(col, "Ada %d piring, tiap piring isi %d. Isi semua piring dengan jumlah yang sama: %d." % [int(q["plates"]), target, target])
        "share":
            for p in range(int(q["plates"])):
                col.add_child(_row("Kucing %d" % (p + 1), kind, target, n_var, make_icon, true))
            _caption(col, "Bagikan satu-satu bergiliran ke %d piring sampai %d bahan habis. Tiap piring dapat %d." % [int(q["plates"]), int(q["work"]), target])
        "fraction":
            var d := int(kind.substr(5))
            var r := HBoxContainer.new()
            r.alignment = BoxContainer.ALIGNMENT_CENTER
            r.add_theme_constant_override("separation", 8)
            for i in range(d):
                var ic: Control = make_icon.call(kind, 0, 56.0)
                if i >= target:
                    ic.modulate = Color(1, 1, 1, 0.25)   # potongan yang tidak diambil
                r.add_child(ic)
            col.add_child(r)
            _caption(col, "Satu kue dipotong jadi %d bagian sama besar. Ambil %d potong, itu artinya %d/%d kue." % [d, target, target, d])
        "recipe":
            var seq: Array = q.get("sequence", [])
            var r2 := HBoxContainer.new()
            r2.alignment = BoxContainer.ALIGNMENT_CENTER
            r2.add_theme_constant_override("separation", 6)
            for i in range(seq.size()):
                r2.add_child(_numbered(make_icon.call(str(seq[i]), 0, 48.0), i + 1))
            col.add_child(r2)
            _caption(col, "Taruh bahan sesuai urutan nomor ini: nomor 1 paling bawah, lalu terus ke atas.")
        _:
            var flow := HFlowContainer.new()
            flow.alignment = FlowContainer.ALIGNMENT_CENTER
            flow.add_theme_constant_override("h_separation", 6)
            flow.add_theme_constant_override("v_separation", 6)
            for i in range(target):
                flow.add_child(_numbered(make_icon.call(kind, i % n_var, ICON), i + 1))
            col.add_child(flow)
            _caption(col, "Hitung pelan-pelan satu per satu sampai %d, lalu sajikan %d bahan." % [target, target])


static func _row(title: String, kind: String, count: int, n_var: int, make_icon: Callable, show_total: bool) -> Control:
    var r := HBoxContainer.new()
    r.alignment = BoxContainer.ALIGNMENT_CENTER
    r.add_theme_constant_override("separation", 6)
    var l := UI.label(title, 18)
    l.custom_minimum_size = Vector2(90, 0)
    r.add_child(l)
    for i in range(count):
        r.add_child(make_icon.call(kind, i % n_var, 34.0))
    if show_total:
        r.add_child(UI.label("= %d" % count, 20))
    return r


static func _numbered(icon: Control, n: int) -> Control:
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 0)
    v.add_child(icon)
    var l := UI.label(str(n), 16)
    v.add_child(l)
    return v


static func _caption(col: VBoxContainer, text: String) -> void:
    var c := UI.label(text, 20)
    c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    c.custom_minimum_size = Vector2(560, 0)
    col.add_child(c)
