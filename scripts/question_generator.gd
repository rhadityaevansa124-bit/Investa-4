extends RefCounted
## Pembuat soal (logika murni, tanpa UI -> mudah diuji).
##
## make(shift, levels, owned_recipes, vip) -> Dictionary dengan kunci:
##   text, mode, plates, target, kind, shelf, work, solution, topic  (+ sequence, bonus untuk resep)
## mode: total (satu nampan, jumlah total) | groups (n piring, isi sama) | share (bagi rata ke n piring)
##       fraction (potongan kue)            | recipe (rakit bahan berurutan, ditumpuk)
## levels: topik -> 0..2 (lihat GameState.level_for). Makin tinggi, angkanya makin besar / soalnya makin beragam.

const ShopData := preload("res://scripts/shop_data.gd")

const FOODS := ["fish", "macaron", "cupcake"]
const FOOD_NAME := {"fish": "biskuit ikan", "macaron": "macaron", "cupcake": "cupcake"}

# batas jumlah per tingkat (nampan "total" muat 24 bahan)
const ADD_MAX := [10, 20, 24]


static func make(shift: String, levels: Dictionary, owned_recipes: Array, vip: bool = false) -> Dictionary:
    if not owned_recipes.is_empty():
        var chance := 0.85 if vip else 0.5
        if randf() < chance:
            return make_recipe(shift, str(owned_recipes.pick_random()), int(levels.get("resep", 0)))
    match shift:
        "siang":
            return _siang(int(levels.get("kali", 0)))
        "sore":
            return _sore(int(levels.get("bagi", 0)), int(levels.get("pecahan", 0)))
    return _pagi(int(levels.get("tambah", 0)), int(levels.get("kurang", 0)))


static func _food() -> Array:
    var f: String = FOODS.pick_random()
    return [f, FOOD_NAME[f]]


static func _all_foods() -> Array:
    return FOODS.duplicate()


# ------------------------------------------------------------------ Pagi: tambah / kurang

static func _pagi(lv_add: int, lv_sub: int) -> Dictionary:
    var fd := _food()
    var food: String = fd[0]
    var fname: String = fd[1]
    var roll := randf()
    if roll < 0.35:
        return _add(food, fname, ADD_MAX[clampi(lv_add, 0, 2)])
    if roll < 0.7 or maxi(lv_add, lv_sub) < 1:
        return _sub(food, fname, ADD_MAX[clampi(lv_sub, 0, 2)])
    # dua langkah: tambah lalu kurang (mulai tingkat 1)
    var mx: int = ADD_MAX[clampi(maxi(lv_add, lv_sub), 0, 2)]
    var total := randi_range(4, mx)
    var a := randi_range(1, total - 1)
    var b := total - a
    var c := randi_range(1, total - 1)
    return {
        "text": "Aku pesan %d %s, ditambah %d lagi, tapi %d dimakan duluan. Sajikan sisanya!" % [a, fname, b, c],
        "mode": "total", "plates": 1, "target": total - c, "kind": food,
        "shelf": _all_foods(), "work": total - c, "topic": "tambah",
        "solution": "%d + %d - %d = %d" % [a, b, c, total - c],
    }


static func _add(food: String, fname: String, mx: int) -> Dictionary:
    var a := randi_range(1, mx - 1)
    var b := randi_range(1, mx - a)
    return {
        "text": "Aku pesan %d %s, lalu tambah %d lagi. Sajikan semuanya di piring!" % [a, fname, b],
        "mode": "total", "plates": 1, "target": a + b, "kind": food,
        "shelf": _all_foods(), "work": a + b, "topic": "tambah",
        "solution": "%d + %d = %d" % [a, b, a + b],
    }


static func _sub(food: String, fname: String, mx: int) -> Dictionary:
    var x := randi_range(2, mx)
    var y := randi_range(1, x - 1)
    return {
        "text": "Ada %d %s, %d sudah dimakan. Sajikan sisanya di piring!" % [x, fname, y],
        "mode": "total", "plates": 1, "target": x - y, "kind": food,
        "shelf": _all_foods(), "work": x - y, "topic": "kurang",
        "solution": "%d - %d = %d" % [x, y, x - y],
    }


# ------------------------------------------------------------------ Siang: perkalian

static func _siang(lv: int) -> Dictionary:
    var fd := _food()
    var food: String = fd[0]
    var fname: String = fd[1]
    lv = clampi(lv, 0, 2)
    if lv >= 1 and randf() < 0.35:
        var n := randi_range(2, 8) if lv == 1 else randi_range(4, 12)
        return {
            "text": "Aku mau dua kali lipat dari %d %s. Sajikan semuanya di satu nampan!" % [n, fname],
            "mode": "total", "plates": 1, "target": 2 * n, "kind": food,
            "shelf": _all_foods(), "work": 2 * n, "topic": "kali",
            "solution": "2 x %d = %d" % [n, 2 * n],
        }
    var p: int
    var k: int
    match lv:
        0:
            p = randi_range(2, 3)
            k = randi_range(2, 3)
        1:
            p = randi_range(2, 5)
            k = randi_range(2, 5)
        _:
            p = randi_range(3, 5)
            k = randi_range(4, 7)
    return {
        "text": "Aku mau %d piring, tiap piring isi %d %s. Sajikan ya!" % [p, k, fname],
        "mode": "groups", "plates": p, "target": k, "kind": food,
        "shelf": _all_foods(), "work": p * k, "topic": "kali",
        "solution": "%d x %d = %d" % [p, k, p * k],
    }


# ------------------------------------------------------------------ Sore: pembagian & pecahan

static func _sore(lv_div: int, lv_frac: int) -> Dictionary:
    var fd := _food()
    var food: String = fd[0]
    var fname: String = fd[1]
    lv_div = clampi(lv_div, 0, 2)
    lv_frac = clampi(lv_frac, 0, 2)
    var roll := randf()
    if roll < 0.4:
        var c: int
        var e: int
        match lv_div:
            0:
                c = randi_range(2, 3)
                e = randi_range(2, 4)
            1:
                c = randi_range(2, 5)
                e = randi_range(2, 5)
            _:
                c = randi_range(3, 6)
                e = randi_range(3, 7)
        return {
            "text": "Ada %d %s. Bagi rata untuk %d kucing, satu piring tiap kucing. Sajikan ya!" % [c * e, fname, c],
            "mode": "share", "plates": c, "target": e, "kind": food,
            "shelf": _all_foods(), "work": c * e, "topic": "bagi",
            "solution": "%d : %d = %d" % [c * e, c, e],
        }
    if roll < 0.75 or lv_frac < 1:
        var opts: Array = [[2, 1], [4, 1], [3, 1]]
        if lv_frac >= 1:
            opts.append_array([[4, 3], [3, 2]])
        var o: Array = opts.pick_random()
        var d: int = o[0]
        var num: int = o[1]
        return {
            "text": "Satu kue dipotong jadi %d bagian sama besar. Aku mau %d/%d kue. Sajikan potongannya!" % [d, num, d],
            "mode": "fraction", "plates": 1, "target": num, "kind": "slice%d" % d,
            "shelf": ["slice2", "slice3", "slice4"], "work": num, "topic": "pecahan",
            "solution": "%d potong dari %d = %d/%d kue" % [num, d, num, d],
        }
    # setengah dari sejumlah bahan (mulai tingkat 1)
    var n: int = [4, 6, 8, 10, 12].pick_random() if lv_frac == 1 else (randi_range(5, 12) * 2)
    return {
        "text": "Ada %d %s. Aku mau setengahnya saja. Sajikan di nampan!" % [n, fname],
        "mode": "total", "plates": 1, "target": floori(n / 2.0), "kind": food,
        "shelf": _all_foods(), "work": floori(n / 2.0), "topic": "pecahan",
        "solution": "1/2 dari %d = %d" % [n, floori(n / 2.0)],
    }


# ------------------------------------------------------------------ Resep (dirakit berurutan)

static func make_recipe(shift: String, recipe_id: String, lv: int = 0) -> Dictionary:
    var rec: Dictionary = ShopData.RECIPES[recipe_id]
    var seq: Array = []
    var parts: Array = []
    var calc: Array = []
    for st in rec["steps"]:
        var kind: String = st[0]
        var lo: int = st[1]
        var hi: int = st[2]
        if lv < 1:
            hi = mini(hi, lo + 1)
        var n := randi_range(lo, hi)
        for i in range(n):
            seq.append(kind)
        parts.append("%d %s" % [n, ShopData.ingredient_label(kind)])
        calc.append(str(n))
    var shelf: Array = ShopData.unique_ingredients(recipe_id)
    if shelf.size() <= 4:
        var decoys: Array = []
        for k in ShopData.INGREDIENTS.keys():
            if not shelf.has(k):
                decoys.append(k)
        shelf.append(decoys.pick_random())
    shelf.shuffle()
    return {
        "text": "Aku mau %s! Resep: %s. Susun berurutan ya!" % [rec["name"], " > ".join(parts)],
        "mode": "recipe", "plates": 1, "target": seq.size(), "kind": "",
        "shelf": shelf, "work": int(float(seq.size()) * 1.6), "topic": "resep",
        "sequence": seq, "bonus": int(rec["bonus"]),
        "solution": "%s = %d bahan" % [" + ".join(calc), seq.size()],
        "recipe_id": recipe_id,
    }
