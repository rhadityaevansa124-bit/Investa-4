extends Node
## Tes otomatis. Jalankan:  godot --headless --path . res://tests/test_all.tscn
## Keluar dengan kode 0 bila semua lulus.

const QG := preload("res://scripts/question_generator.gd")
const SD := preload("res://scripts/shop_data.gd")
const LayerIcon := preload("res://scripts/layer_icon.gd")

var fails := 0
var GS


func check(cond: bool, msg: String) -> void:
    if cond:
        print("  ok   ", msg)
    else:
        fails += 1
        print("  FAIL ", msg)


func _ready() -> void:
    await get_tree().process_frame
    GS = get_node("/root/GameState")
    _test_data()
    _test_generator()
    _test_state()
    await _test_game()
    await _test_screens()
    print("\nHASIL: ", "SEMUA LULUS" if fails == 0 else "%d GAGAL" % fails)
    GS.reset_progress()
    get_tree().quit(fails)


# ------------------------------------------------------------------ data resep
func _test_data() -> void:
    print("== Data resep & dekorasi ==")
    for id in SD.RECIPES.keys():
        var rec: Dictionary = SD.RECIPES[id]
        check(SD.max_items(id) <= 10, "%s: maks %d bahan (<= 10 muat di nampan)" % [id, SD.max_items(id)])
        var ok := true
        for st in rec["steps"]:
            if not SD.is_ingredient(st[0]) or LayerIcon.layer_height(st[0]) <= 0.0:
                ok = false
        check(ok, "%s: semua bahan dikenal & punya gambar lapisan" % id)
        check(SD.unique_ingredients(id).size() <= 5, "%s: <= 5 bahan unik (muat di rak)" % id)
    check(SD.RECIPE_ORDER.size() == SD.RECIPES.size(), "urutan toko mencakup semua resep")


# ------------------------------------------------------------------ generator soal
func _test_generator() -> void:
    print("== Generator soal (invarian, ribuan sampel) ==")
    var bad := 0
    var seen_modes := {}
    var seen_topics := {}
    for shift in ["pagi", "siang", "sore"]:
        for lv in [0, 1, 2]:
            var levels := {}
            for t in GS.TOPIC_NAME.keys():
                levels[t] = lv
            for i in range(400):
                var q: Dictionary = QG.make(shift, levels, [], false)
                seen_modes[q["mode"]] = true
                seen_topics[q["topic"]] = true
                var tgt: int = q["target"]
                var n: int = q["plates"]
                if tgt < 1 or n < 1 or n > 6: bad += 1
                if q["mode"] == "total" and tgt > 24: bad += 1
                if q["mode"] in ["groups", "share"]:
                    if tgt > 8 or int(q["work"]) != n * tgt: bad += 1
                if q["mode"] == "fraction" and tgt >= int(str(q["kind"]).substr(5)): bad += 1
                if q["mode"] != "fraction" and not (q["shelf"] as Array).has(q["kind"]): bad += 1
                if not GS.TOPIC_NAME.has(q["topic"]): bad += 1
                if str(q["text"]).is_empty() or str(q["solution"]).is_empty(): bad += 1
    check(bad == 0, "semua soal valid: target>0, piring<=6, isi piring<=8, total<=24 (%d pelanggaran)" % bad)
    check(seen_modes.has("groups") and seen_modes.has("share") and seen_modes.has("fraction") and seen_modes.has("total"), "semua mode soal muncul")
    for t in ["tambah", "kurang", "kali", "bagi", "pecahan"]:
        check(seen_topics.has(t), "topik muncul: " + t)

    # pengurangan/penjumlahan: hasil di solution benar secara matematika
    var arith_bad := 0
    for i in range(500):
        var q2: Dictionary = QG.make("pagi", {"tambah": 2, "kurang": 2}, [], false)
        var parts := str(q2["solution"]).replace(" ", "").split("=")
        var rhs := int(parts[1])
        var expr := parts[0]
        var val := 0
        var sign := 1
        var num := ""
        for ch in expr + "+":
            if ch == "+" or ch == "-":
                val += sign * int(num)
                num = ""
                sign = 1 if ch == "+" else -1
            else:
                num += ch
        if val != rhs or rhs != int(q2["target"]): arith_bad += 1
    check(arith_bad == 0, "kunci jawaban pagi = target (%d salah)" % arith_bad)

    # resep: semua level & shift
    var rbad := 0
    for id in SD.RECIPES.keys():
        for lv in [0, 1, 2]:
            for i in range(80):
                var rq: Dictionary = QG.make_recipe("sore", id, lv)
                var seq: Array = rq["sequence"]
                if seq.size() > 10 or seq.size() != int(rq["target"]): rbad += 1
                for k in seq:
                    if not (rq["shelf"] as Array).has(k): rbad += 1
                if (rq["shelf"] as Array).size() > 6: rbad += 1
    check(rbad == 0, "resep: urutan <= 10, semua bahan ada di rak (%d pelanggaran)" % rbad)
    var rec_share := 0
    for i in range(400):
        if QG.make("pagi", {}, ["burger"], false)["mode"] == "recipe": rec_share += 1
    check(rec_share > 140 and rec_share < 260, "punya resep -> ~50%% pesanan resep (%d/400)" % rec_share)
    var vip_share := 0
    for i in range(400):
        if QG.make("pagi", {}, ["burger"], true)["mode"] == "recipe": vip_share += 1
    check(vip_share > 310, "VIP lebih sering memesan resep (%d/400)" % vip_share)


# ------------------------------------------------------------------ GameState
func _test_state() -> void:
    print("== GameState: toko, rating, kunci shift, kesulitan adaptif, simpan ==")
    GS.reset_progress()
    check(GS.coins == 250 and GS.owned_recipes.is_empty() and GS.owned_decor.is_empty(), "reset: 250 koin, belum punya apa pun")
    check(GS.buy_item("recipe", "burger") == "rep", "burger butuh 3 reputasi -> ditolak")
    check(GS.coins == 250, "koin tidak berkurang saat ditolak")
    check(GS.buy_item("recipe", "sandwich") == "", "sandwich (60, tanpa syarat) bisa dibeli")
    check(GS.coins == 190, "koin 250 -> 190")
    check(GS.buy_item("recipe", "sandwich") == "owned", "tidak bisa beli dua kali")
    check(GS.buy_item("decor", "bantal") == "", "bantal (80) dibeli")
    check(GS.buy_item("decor", "lampu") == "rep", "lampu butuh reputasi 5")
    GS.stars = 5
    GS.coins = 100
    check(GS.buy_item("decor", "lampu") == "coins", "reputasi cukup tapi koin kurang -> 'coins'")
    GS.coins = 300
    check(GS.buy_item("decor", "lampu") == "" and GS.coins == 160, "lampu dibeli")
    check(is_equal_approx(GS.patience_mult(), 0.8) and GS.coin_bonus() == 3 and GS.rep_bonus() == 0, "efek dekorasi: sabar x0.8, +3 koin")
    check(GS.buy_item("recipe", "nope") == "unknown", "id tak dikenal ditolak")

    check(GS.compute_rating(5, 5, 5) == 3, "rating: 5/5 sempurna = 3")
    check(GS.compute_rating(5, 4, 5) == 3, "rating: 4/5 benar pertama (80%) = 3")
    check(GS.compute_rating(5, 3, 5) == 2, "rating: 3/5 = 2")
    check(GS.compute_rating(5, 1, 5) == 1, "rating: terlayani tapi banyak salah = 1")
    check(GS.compute_rating(0, 0, 5) == 0, "rating: tak ada yang terlayani = 0")
    check(GS.compute_rating(3, 3, 5) == 2, "rating: tidak sempat melayani semua tak bisa 3 bintang")

    GS.best_rating = {"pagi": 0, "siang": 0, "sore": 0}
    check(GS.is_unlocked("pagi") and not GS.is_unlocked("siang") and not GS.is_unlocked("sore"), "awal: hanya Pagi terbuka")
    GS.start_shift("pagi")
    GS.finish_shift(5, 2)   # 2/5 benar = 1 bintang
    check(GS.shift_rating == 1 and not GS.is_unlocked("siang"), "1 bintang belum membuka Siang")
    GS.start_shift("pagi")
    GS.finish_shift(5, 5)
    check(GS.best_rating["pagi"] == 3 and GS.is_unlocked("siang") and not GS.is_unlocked("sore"), "3 bintang membuka Siang saja")
    GS.start_shift("pagi")
    GS.finish_shift(1, 0)
    check(GS.best_rating["pagi"] == 3, "bintang terbaik tidak turun")

    GS.stats = {}
    check(GS.level_for("kali") == 0, "kesulitan awal = 0")
    for i in range(6): GS.record_result("kali", true)
    check(GS.level_for("kali") == 2, "6x benar -> level 2")
    for i in range(3): GS.record_result("kali", false)
    check(GS.level_for("kali") == 1, "mulai salah -> turun ke level 1 (%d)" % GS.level_for("kali"))
    for i in range(6): GS.record_result("kali", false)
    check(GS.level_for("kali") == 0, "banyak salah -> level 0")
    check(GS.level_for("bagi") == 0, "topik lain tidak terpengaruh")
    check((GS.stats["kali"]["recent"] as Array).size() <= GS.RECENT_MAX, "riwayat dibatasi %d" % GS.RECENT_MAX)

    GS.start_shift("siang")
    GS.record_result("bagi", false)
    GS.record_result("bagi", false)
    GS.record_result("kali", false)
    check(GS.weakest_topic_this_shift() == "bagi", "topik terlemah shift ini = bagi")

    GS.relax_mode = true
    GS.tutorial_seen = true
    GS.save_game()
    var snap_coins: int = GS.coins
    var snap_stats: Dictionary = GS.stats.duplicate(true)
    GS.coins = 0
    GS.owned_recipes = []
    GS.owned_decor = []
    GS.best_rating = {"pagi": 0, "siang": 0, "sore": 0}
    GS.stats = {}
    GS.relax_mode = false
    GS.tutorial_seen = false
    GS.load_game()
    check(GS.coins == snap_coins and GS.owned_recipes == ["sandwich"] and GS.owned_decor == ["bantal", "lampu"], "muat: koin, resep, dekorasi pulih")
    check(GS.best_rating["pagi"] == 3 and GS.stats.size() == snap_stats.size(), "muat: rating & statistik pulih")
    check(GS.relax_mode and GS.tutorial_seen, "muat: mode santai & tutorial tersimpan")
    GS.relax_mode = false
    GS.reset_progress()
    check(GS.stats.is_empty() and GS.best_rating["pagi"] == 0 and GS.owned_decor.is_empty(), "reset menghapus kemajuan")


# ------------------------------------------------------------------ game scene
func _fresh_game() -> Node:
    GS.tutorial_seen = true
    GS.relax_mode = false
    GS.start_shift("pagi")
    var g = load("res://scenes/game.tscn").instantiate()
    add_child(g)
    g.leaving = true     # hentikan alur otomatis; kita jalankan manual
    await get_tree().process_frame
    return g


func _setup(g, q: Dictionary) -> void:
    g.q = q
    g.mistakes = 0
    g.patience = 100.0
    g.is_vip = false
    g.locked = false
    g._build_plates()
    g._fill_shelf(q["shelf"])


func _fill(g, kinds: Array, plate: int = 0) -> void:
    for k in kinds:
        g._add_item(plate, k, 0)


func _test_game() -> void:
    print("== Game: tumpukan resep, petunjuk, skor ==")
    GS.reset_progress()
    var g = await _fresh_game()
    var rq: Dictionary = QG.make_recipe("sore", "burger", 1)
    _setup(g, rq)
    var seq: Array = rq["sequence"]
    _fill(g, seq)
    var root: Control = g.plates[0]["root"]
    check(root.get_child_count() == seq.size(), "tumpukan: %d lapisan tergambar" % seq.size())
    var ys: Array = []
    var all_layers := true
    for c in root.get_children():
        ys.append(c.position.y)
        if not (c is LayerIcon): all_layers = false
    var rising := true
    for i in range(1, ys.size()):
        if ys[i] >= ys[i - 1]: rising = false
    check(all_layers and rising, "lapisan naik ke atas (y makin kecil) & bertipe LayerIcon")
    var top_y: float = ys[ys.size() - 1]
    check(top_y > -150.0, "tumpukan tertinggi tidak keluar layar (y=%.0f)" % top_y)
    check(g._check_plates() == "", "urutan benar diterima")

    # semua resep, semua jumlah maks muat
    for id in SD.RECIPES.keys():
        var mx := {"mode": "recipe", "plates": 1, "target": 0, "kind": "", "shelf": SD.unique_ingredients(id), "work": 1, "topic": "resep", "sequence": []}
        var s2: Array = []
        for st in SD.RECIPES[id]["steps"]:
            for n in range(int(st[2])): s2.append(st[0])
        mx["sequence"] = s2
        mx["target"] = s2.size()
        _setup(g, mx)
        _fill(g, s2)
        check((g.plates[0]["items"] as Array).size() == s2.size(), "%s: versi terbesar (%d bahan) muat di nampan" % [id, s2.size()])
        var tallest: float = LayerIcon.stack_height(s2)
        check(tallest < 150.0, "%s: tinggi tumpukan %.0fpx wajar" % [id, tallest])

    # petunjuk salah: pertama arah, kedua selisih persis
    var tq := {"text": "x", "mode": "total", "plates": 1, "target": 7, "kind": "fish", "shelf": ["fish"], "work": 7, "topic": "tambah", "solution": "x"}
    _setup(g, tq)
    _fill(g, ["fish", "fish", "fish"])
    g.mistakes = 1
    var h1: String = g._count_hint()
    g.mistakes = 2
    var h2: String = g._count_hint()
    check(h1.find("kurang") >= 0 and h1.find("4") < 0, "salah ke-1: hanya arah ('%s')" % h1)
    check(h2.find("4") >= 0, "salah ke-2: selisih persis ('%s')" % h2)
    _fill(g, ["fish", "fish", "fish", "fish", "fish"])
    g.mistakes = 2
    check(g._count_hint().find("Kelebihan 1") >= 0, "kelebihan dideteksi: " + g._count_hint())

    var gq := {"text": "x", "mode": "groups", "plates": 3, "target": 4, "kind": "fish", "shelf": ["fish"], "work": 12, "topic": "kali", "solution": "x"}
    _setup(g, gq)
    _fill(g, ["fish", "fish", "fish", "fish"], 0)
    _fill(g, ["fish", "fish"], 1)
    _fill(g, ["fish", "fish", "fish", "fish"], 2)
    g.mistakes = 2
    check(g._count_hint().find("Piring ke-2 isinya 2, harusnya 4") >= 0, "petunjuk piring spesifik: " + g._count_hint())
    var sq := {"text": "x", "mode": "share", "plates": 3, "target": 4, "kind": "fish", "shelf": ["fish"], "work": 12, "topic": "bagi", "solution": "x"}
    _setup(g, sq)
    _fill(g, ["fish", "fish", "fish", "fish"], 0)
    _fill(g, ["fish", "fish"], 1)
    g.mistakes = 1
    check(g._count_hint().find("rata") >= 0, "petunjuk bagi rata: " + g._count_hint())

    # urutan resep salah
    _setup(g, rq)
    var wrong := seq.duplicate()
    var t = wrong[0]
    wrong[0] = wrong[wrong.size() - 1]
    wrong[wrong.size() - 1] = t
    _fill(g, wrong)
    check(g._check_plates() == "order" and g._recipe_hint().find("ke-1") >= 0, "urutan tertukar: " + g._recipe_hint())

    print("== Game: koin, kombo, VIP, santai ==")
    GS.reset_progress()
    GS.start_shift("pagi")
    var burger := QG.make_recipe("pagi", "burger", 0)
    # 1) benar di percobaan pertama
    _setup(g, burger)
    _fill(g, burger["sequence"])
    g.combo = 0
    var c0: int = GS.coins
    g._on_serve()
    var exp1 := maxi(5, 10 + int(100.0 / 10.0)) + 14
    check(GS.coins - c0 == exp1 and g.combo == 1 and g.perfect == 1, "percobaan pertama: +%d koin (dapat %d), kombo 1" % [exp1, GS.coins - c0])
    check(GS.stats["resep"]["ok"] == 1, "statistik: resep benar tercatat")
    # 2) kombo kedua
    _setup(g, burger)
    _fill(g, burger["sequence"])
    c0 = GS.coins
    g._on_serve()
    check(GS.coins - c0 == exp1 + 2 and g.combo == 2, "kombo 2: bonus +2 (dapat %d)" % (GS.coins - c0))
    # 3) salah dulu lalu benar
    _setup(g, burger)
    _fill(g, ["patty"])
    g._on_serve()
    check(g.mistakes == 1 and g.combo == 0 and g.patience < 100.0, "salah: kombo putus, kesabaran turun")
    g.locked = false
    g._build_plates()
    _fill(g, burger["sequence"])
    var pat: float = g.patience
    c0 = GS.coins
    var perfect_before: int = g.perfect
    g._on_serve()
    var exp3: int = maxi(5, 10 + int(pat / 10.0) - 3) + 14
    check(GS.coins - c0 == exp3 and g.perfect == perfect_before, "benar setelah salah: potongan koin, bukan 'perfect' (dapat %d, harap %d)" % [GS.coins - c0, exp3])
    check(GS.stats["resep"]["bad"] == 1, "statistik: resep salah tercatat")
    # 4) VIP x2
    _setup(g, burger)
    _fill(g, burger["sequence"])
    g.combo = 0
    g.is_vip = true
    c0 = GS.coins
    g._on_serve()
    check(GS.coins - c0 == exp1 * 2, "VIP: koin 2x (dapat %d)" % (GS.coins - c0))
    # 5) mode santai
    GS.relax_mode = true
    _setup(g, burger)
    _fill(g, burger["sequence"])
    g.combo = 0
    c0 = GS.coins
    g._on_serve()
    check(GS.coins - c0 == int(round(exp1 * 0.7)), "santai: koin x0.7 (dapat %d)" % (GS.coins - c0))
    GS.relax_mode = false
    # 6) dekorasi
    GS.owned_decor = ["lampu", "tanaman"]
    _setup(g, burger)
    _fill(g, burger["sequence"])
    g.combo = 0
    c0 = GS.coins
    var st0: int = GS.stars
    g._on_serve()
    check(GS.coins - c0 == exp1 + 3 and GS.stars - st0 == 2, "dekorasi: +3 koin, +2 reputasi (dapat %d koin, %d rep)" % [GS.coins - c0, GS.stars - st0])
    GS.owned_decor = []
    g.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ semua layar
func _test_screens() -> void:
    print("== Layar: dibuat tanpa error ==")
    GS.reset_progress()
    GS.coins = 500
    GS.stars = 30
    for path in ["res://scenes/main_menu.tscn", "res://scenes/shift_select.tscn", "res://scenes/shop.tscn"]:
        var n = load(path).instantiate()
        add_child(n)
        await get_tree().create_timer(0.5).timeout
        check(is_instance_valid(n), path.get_file() + " termuat")
        if path.ends_with("shop.tscn"):
            check(n.list_col.get_child_count() == 5, "toko tab resep: 5 kartu")
            n._set_tab("decor")
            await get_tree().process_frame
            check(n.list_col.get_child_count() == 3, "toko tab dekorasi: 3 kartu")
            n._on_buy("decor", "bantal")
            n._set_tab("recipe")
            n._on_buy("recipe", "pizza")
            await get_tree().process_frame
            check(GS.has_decor("bantal") and GS.has_recipe("pizza") and GS.coins == 500 - 80 - 320, "beli lewat UI toko: koin %d" % GS.coins)
        if path.ends_with("shift_select.tscn"):
            var locked_n := 0
            for c in n._cards:
                if c.locked: locked_n += 1
            check(locked_n == 2, "shift_select: 2 kartu terkunci (Siang, Sore)")
            n._toggle_location_menu()
            var rows: Array = n._menu.find_child("List", true, false).get_children()
            var open_rows := rows.filter(func(r): return not r.disabled).size()
            check(rows.size() == 4 and open_rows == 1, "daftar lokasi: 4 baris, hanya Kafe Kota terbuka")
            n._toggle_location_menu()
            check(n._menu == null, "daftar lokasi bisa ditutup")
        n.queue_free()
    for sh in ["pagi", "siang", "sore"]:
        GS.start_shift(sh)
        GS.shift_target = 5
        GS.add_reward(40, 3)
        GS.record_result("kali", false)
        GS.finish_shift(4, 2)
        var s = load("res://scenes/summary.tscn").instantiate()
        add_child(s)
        await get_tree().create_timer(0.4).timeout
        check(is_instance_valid(s), "summary %s termuat" % sh)
        s.queue_free()
    GS.tutorial_seen = false
    GS.start_shift("pagi")
    var g = load("res://scenes/game.tscn").instantiate()
    add_child(g)
    await get_tree().create_timer(0.8).timeout
    check(is_instance_valid(g), "tutorial muncul di game pertama kali tanpa error")
    g.leaving = true
    g.queue_free()
    GS.tutorial_seen = true
