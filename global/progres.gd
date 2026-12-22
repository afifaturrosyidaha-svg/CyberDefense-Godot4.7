extends Node
# Autoload "Progres": simpan dan muat progres ke user://progres.json (GDD §7).
# - Berkas tidak ada: dibuat baru, bukan error.
# - Berkas rusak: diganti nama jadi progres.bak.json, mulai dari awal, pesan progres.rusak.
# - Skema lebih baru dari yang dikenal: berkas tidak ditimpa, pesan progres.lebih_baru.
# - Penulisan aman: tulis ke progres.tmp dan periksa isinya, pindahkan berkas lama ke progres.old.json, ganti nama
#   progres.tmp jadi progres.json, baru hapus progres.old.json. Kalau game mati di tengah jalan, muat() memulihkan
#   dari progres.old.json atau progres.tmp, jadi berkas progres tidak pernah hilang.

const LevelPeta = preload("res://scenes/menu/level_peta_data.gd")
const PATH = "user://progres.json"
const TMP = "user://progres.tmp"
const OLD = "user://progres.old.json"    # salinan sementara berkas lama selama penggantian
const BAK = "user://progres.bak.json"
const SCHEMA_VERSION = 1

# Berubah saat jumlah koin bertambah atau berkurang (header memakainya untuk memperbarui chip koin).
signal koin_berubah

const TeksUI = preload("res://global/teks_ui.gd")
# Teks pesan ada di data/teks_ui.json (grup "progres"); yang di bawah hanya cadangan kalau berkas itu tidak terbaca.
const PESAN_RUSAK_CADANGAN = "Berkas progres tidak bisa dibaca; permainan dimulai dari awal."
const PESAN_LEBIH_BARU_CADANGAN = "Progres berasal dari versi game yang lebih baru. Perbarui game."

var data = {}
# Pesan yang perlu ditampilkan ke pemain (menu utama membacanya, lalu mengosongkannya).
var pesan = ""
# true kalau berkas berasal dari skema lebih baru: game tetap jalan, tetapi tidak menyimpan.
var terkunci = false


func _ready():
	muat()


func _data_baru():
	return {
		"schema_version": SCHEMA_VERSION,
		"koin": _koin_awal(),
		"item": {"dimiliki": [], "dipakai": {}},    # dimiliki: id item yang sudah dibeli; dipakai: slot -> id item
		"level": {},
		"ending": {"v1_dilihat": false, "v2_dilihat": false},
		"badge": {},    # id badge -> tanggal diraih (YYYY-MM-DD)
		"streak": {"hari": 0, "hari_terbaik": 0, "hari_terakhir": 0, "riwayat": {}},
		"pengaturan": {"volume_musik": 0.8, "volume_sfx": 1.0, "tema": "gelap", "avatar": "bawaan"},
	}


# ---------------------------------------------------------------- muat

func muat():
	data = _data_baru()
	terkunci = false
	_pulihkan_jika_perlu()
	if not FileAccess.file_exists(PATH):
		return
	var f = FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_tandai_rusak()
		return
	var teks = f.get_as_text()
	f.close()
	var p = JSON.parse_string(teks)
	if not (p is Dictionary) or not p.has("schema_version"):
		_tandai_rusak()
		return
	if typeof(p["schema_version"]) != TYPE_FLOAT and typeof(p["schema_version"]) != TYPE_INT:
		_tandai_rusak()
		return
	if int(p["schema_version"]) > SCHEMA_VERSION:
		terkunci = true
		pesan = TeksUI.data().get("progres", {}).get("lebih_baru", PESAN_LEBIH_BARU_CADANGAN)
		return
	if not _bentuk_valid(p):
		_tandai_rusak()
		return
	_salin_valid(p)


# Kalau progres.json tidak ada tetapi sisa penulisan yang terputus ada, pulihkan dari situ:
# progres.tmp = berkas baru yang sudah selesai ditulis, progres.old.json = berkas lama yang sempat dipindahkan.
# progres.tmp didahulukan karena lebih baru, tetapi hanya dipakai kalau isinya JSON yang valid (bisa saja terputus
# saat ditulis); kalau tidak, dipakai progres.old.json.
func _pulihkan_jika_perlu():
	if FileAccess.file_exists(PATH):
		return
	for kandidat in [TMP, OLD]:
		if not FileAccess.file_exists(kandidat):
			continue
		if not _json_valid(kandidat):
			continue
		var err = DirAccess.rename_absolute(ProjectSettings.globalize_path(kandidat), ProjectSettings.globalize_path(PATH))
		if err == OK:
			push_warning("Progres dipulihkan dari %s." % kandidat)
			return
		push_warning("Gagal memulihkan progres dari %s (kode %d)." % [kandidat, err])


func _json_valid(jalur: String) -> bool:
	var f = FileAccess.open(jalur, FileAccess.READ)
	if f == null:
		return false
	var p = JSON.parse_string(f.get_as_text())
	f.close()
	return p is Dictionary and p.has("schema_version")


# Pemeriksaan bentuk: level harus Dictionary berisi Dictionary, dan seterusnya.
func _bentuk_valid(p):
	if not (p.get("level", {}) is Dictionary):
		return false
	for id in p.get("level", {}):
		if not (p["level"][id] is Dictionary):
			return false
	if not (p.get("ending", {}) is Dictionary):
		return false
	if not (p.get("pengaturan", {}) is Dictionary):
		return false
	if not (p.get("badge", {}) is Dictionary):
		return false
	if not (p.get("streak", {}) is Dictionary):
		return false
	if p.has("item") and not (p["item"] is Dictionary):
		return false
	return true


func _salin_valid(p):
	for id in p.get("level", {}):
		var e = p["level"][id]
		data["level"][str(id)] = {
			"lulus": bool(e.get("lulus", false)),
			"skor_terbaik": int(e.get("skor_terbaik", 0)),
			"percobaan": int(e.get("percobaan", 0)),
			"terakhir": str(e.get("terakhir", "")),
		}
	# Koin: save lama (belum punya koin) dimigrasi: bonus selamat datang + koin untuk tiap level yang sudah lulus.
	if p.has("koin") and (typeof(p["koin"]) == TYPE_FLOAT or typeof(p["koin"]) == TYPE_INT):
		data["koin"] = maxi(int(p["koin"]), 0)
	else:
		var jumlah_lulus = 0
		for id in data["level"]:
			if bool(data["level"][id]["lulus"]):
				jumlah_lulus += 1
		data["koin"] = _koin_awal() + jumlah_lulus * int(_koin_cfg().get("migrasi_per_level_lulus", 0))
	# Item Toko: save lama (belum punya item) mulai tanpa item. Item dipakai hanya sah kalau item itu dimiliki.
	var it = p.get("item", {})
	if it is Dictionary:
		var dm = it.get("dimiliki", [])
		if dm is Array:
			for id in dm:
				var sid = str(id)
				if sid != "" and not data["item"]["dimiliki"].has(sid):
					data["item"]["dimiliki"].append(sid)
		var dp = it.get("dipakai", {})
		if dp is Dictionary:
			for slot in dp:
				if data["item"]["dimiliki"].has(str(dp[slot])):
					data["item"]["dipakai"][str(slot)] = str(dp[slot])
	var en = p.get("ending", {})
	data["ending"]["v1_dilihat"] = bool(en.get("v1_dilihat", false))
	data["ending"]["v2_dilihat"] = bool(en.get("v2_dilihat", false))
	var bd = p.get("badge", {})
	for id in bd:
		data["badge"][str(id)] = str(bd[id])
	var st = p.get("streak", {})
	for k in ["hari", "hari_terbaik", "hari_terakhir"]:
		data["streak"][k] = maxi(int(st.get(k, 0)), 0)
	var rw = st.get("riwayat", {})
	if rw is Dictionary:
		for k in rw:
			data["streak"]["riwayat"][str(int(k))] = maxi(int(rw[k]), 0)
	var pg = p.get("pengaturan", {})
	data["pengaturan"]["volume_musik"] = clampf(float(pg.get("volume_musik", 0.8)), 0.0, 1.0)
	data["pengaturan"]["volume_sfx"] = clampf(float(pg.get("volume_sfx", 1.0)), 0.0, 1.0)
	var tm = str(pg.get("tema", "gelap"))
	data["pengaturan"]["tema"] = tm if TEMA_VALID.has(tm) else "gelap"
	data["pengaturan"]["avatar"] = str(pg.get("avatar", "bawaan"))


func _tandai_rusak():
	pesan = TeksUI.data().get("progres", {}).get("rusak", PESAN_RUSAK_CADANGAN)
	data = _data_baru()
	var asal = ProjectSettings.globalize_path(PATH)
	var cadangan = ProjectSettings.globalize_path(BAK)
	if FileAccess.file_exists(BAK):
		DirAccess.remove_absolute(cadangan)
	var err = DirAccess.rename_absolute(asal, cadangan)
	if err != OK:
		push_warning("Gagal memindahkan berkas progres rusak (kode %d)." % err)


# ---------------------------------------------------------------- simpan

func simpan():
	if terkunci:
		return false
	var f = FileAccess.open(TMP, FileAccess.WRITE)
	if f == null:
		push_error("Tidak bisa menulis " + TMP)
		return false
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	# Pastikan yang tertulis benar-benar utuh sebelum berkas lama disentuh.
	if not _json_valid(TMP):
		push_error("Isi progres.tmp tidak valid; berkas progres lama dibiarkan.")
		return false
	var asal = ProjectSettings.globalize_path(PATH)
	var sementara = ProjectSettings.globalize_path(TMP)
	var lama = ProjectSettings.globalize_path(OLD)
	var ada_lama = FileAccess.file_exists(PATH)
	if ada_lama:
		if FileAccess.file_exists(OLD):
			DirAccess.remove_absolute(lama)
		var err_pindah = DirAccess.rename_absolute(asal, lama)
		if err_pindah != OK:
			push_error("Gagal memindahkan progres.json lama (kode %d)." % err_pindah)
			return false
	var err = DirAccess.rename_absolute(sementara, asal)
	if err != OK:
		push_error("Gagal mengganti nama progres.tmp (kode %d)." % err)
		if ada_lama:
			DirAccess.rename_absolute(lama, asal)    # kembalikan berkas lama
		return false
	if ada_lama:
		DirAccess.remove_absolute(lama)
	return true


# ---------------------------------------------------------------- level

static func level_id(role_id, number):
	return "%s-l%d" % [role_id, int(number)]


func lulus(id):
	return bool(data["level"].get(id, {}).get("lulus", false))


func skor_terbaik(id):
	return int(data["level"].get(id, {}).get("skor_terbaik", 0))


func percobaan(id):
	return int(data["level"].get(id, {}).get("percobaan", 0))


# Dipanggil saat layar Hasil level tampil (lulus maupun gagal).
func catat_hasil(id, berhasil, skor):
	var e = data["level"].get(id, {"lulus": false, "skor_terbaik": 0, "percobaan": 0, "terakhir": ""})
	e["percobaan"] = int(e["percobaan"]) + 1
	if berhasil:
		e["lulus"] = true
	e["skor_terbaik"] = maxi(int(e["skor_terbaik"]), maxi(skor, 0))
	e["terakhir"] = Time.get_datetime_string_from_system()
	data["level"][id] = e
	simpan()


# ---------------------------------------------------------------- koin

func _koin_cfg() -> Dictionary:
	var k = GameConfig.data().get("koin", {})
	return k if k is Dictionary else {}


func _koin_awal() -> int:
	return maxi(int(_koin_cfg().get("bonus_selamat_datang", 0)), 0)


func koin() -> int:
	return maxi(int(data.get("koin", 0)), 0)


func tambah_koin(jumlah, langsung_simpan = true) -> void:
	if int(jumlah) <= 0:
		return
	data["koin"] = koin() + int(jumlah)
	koin_berubah.emit()
	if langsung_simpan:
		simpan()


# Mengurangi koin (pembelian). Mengembalikan false kalau koin tidak cukup; koin tidak pernah di bawah 0.
func kurangi_koin(jumlah, langsung_simpan = true) -> bool:
	var j = int(jumlah)
	if j < 0 or j > koin():
		return false
	if j == 0:
		return true
	data["koin"] = koin() - j
	koin_berubah.emit()
	if langsung_simpan:
		simpan()
	return true


# ---------------------------------------------------------------- item (Toko)

func punya_item(id) -> bool:
	return data["item"]["dimiliki"].has(str(id))


func item_dimiliki() -> Array:
	return data["item"]["dimiliki"].duplicate()


# Pembelian: koin dikurangi dan item masuk koleksi dalam satu penyimpanan. false kalau sudah punya atau koin kurang.
func beli_item(id, harga) -> bool:
	if punya_item(id) or int(harga) < 0 or int(harga) > koin():
		return false
	data["koin"] = koin() - int(harga)
	data["item"]["dimiliki"].append(str(id))
	koin_berubah.emit()
	simpan()
	return true


# slot -> id item yang sedang dipakai (salinan).
func item_dipakai() -> Dictionary:
	return data["item"]["dipakai"].duplicate()


func item_dipakai_di(slot) -> String:
	return str(data["item"]["dipakai"].get(str(slot), ""))


# Memakai item yang sudah dimiliki di slotnya (menggantikan item lama di slot itu).
func pakai_item(id, slot) -> bool:
	if not punya_item(id):
		return false
	data["item"]["dipakai"][str(slot)] = str(id)
	simpan()
	return true


func lepas_slot(slot) -> void:
	data["item"]["dipakai"].erase(str(slot))
	simpan()


# ---------------------------------------------------------------- ending

# versi: 1 = ending Versi 1 (peran t1, t2, ih, th), 2 = ending Versi 2 (peran de, ti, fr, sm)
func ending_dilihat(versi = 1):
	return bool(data["ending"].get("v%d_dilihat" % int(versi), false))


func set_ending_dilihat(versi = 1):
	data["ending"]["v%d_dilihat" % int(versi)] = true
	simpan()


# ---------------------------------------------------------------- streak

const GameConfig = preload("res://global/game_config.gd")
const SIMPAN_HARI = 45    # riwayat harian lebih lama dari ini dibuang

# data["streak"]: hari = rentetan hari saat ini, hari_terbaik = rekornya, hari_terakhir = nomor hari terakhir yang
# targetnya tercapai, riwayat = {nomor hari: jumlah level yang diselesaikan hari itu}.
# Satu hari dihitung untuk streak setelah menyelesaikan "streak_target_harian" level (data/game_config.json).

func target_harian():
	return maxi(int(GameConfig.data().get("streak_target_harian", 1)), 1)


# Nomor hari (hari ke-N sejak 1 Jan 1970) menurut zona waktu perangkat.
func nomor_hari():
	var bias = int(Time.get_time_zone_from_system().get("bias", 0))
	return int(floor((Time.get_unix_time_from_system() + bias * 60.0) / 86400.0))


func level_hari(hari):
	return int(data["streak"]["riwayat"].get(str(hari), 0))


func hari_tercapai(hari):
	return level_hari(hari) >= target_harian()


# Rentetan yang sedang berjalan: masih hidup kalau terakhir tercapai hari ini atau kemarin, kalau tidak sudah putus (0).
func streak_sekarang():
	var s = data["streak"]
	return int(s["hari"]) if int(s["hari_terakhir"]) >= nomor_hari() - 1 else 0


func streak_hari_terbaik():
	return int(data["streak"].get("hari_terbaik", 0))


# Dipanggil tiap level lulus (lihat Global.finish_role_level). Target harian tercapai: main di hari berikutnya menambah
# rentetan, melewatkan satu hari mengulang dari 1.
func catat_hari_main() -> bool:
	var h = nomor_hari()
	var naik = false
	var s = data["streak"]
	var r = s["riwayat"]
	r[str(h)] = int(r.get(str(h), 0)) + 1
	for k in r.keys():
		if int(k) < h - SIMPAN_HARI:
			r.erase(k)
	if int(r[str(h)]) >= target_harian() and int(s["hari_terakhir"]) != h:
		s["hari"] = int(s["hari"]) + 1 if int(s["hari_terakhir"]) == h - 1 else 1
		s["hari_terakhir"] = h
		s["hari_terbaik"] = maxi(int(s["hari_terbaik"]), int(s["hari"]))
		naik = true
	simpan()
	return naik    # true: streak bertambah karena level ini (pertama kali target hari ini tercapai)


# ---------------------------------------------------------------- badge

# Tanggal badge diraih ("YYYY-MM-DD"), atau "" kalau belum diraih.
func badge_tanggal(id):
	return str(data["badge"].get(str(id), ""))


func set_badge_diraih(id, tanggal, langsung_simpan = true):
	data["badge"][str(id)] = str(tanggal)
	if langsung_simpan:
		simpan()


# ---------------------------------------------------------------- pengaturan

const TEMA_VALID = ["terang", "gelap"]


# Pilihan tema tampilan: "terang" atau "gelap" (bawaan gelap, sesuai tampilan asli game).
func tema():
	var t = str(data["pengaturan"].get("tema", "gelap"))
	return t if TEMA_VALID.has(t) else "gelap"


func set_tema(mode):
	if TEMA_VALID.has(str(mode)):
		data["pengaturan"]["tema"] = str(mode)
		simpan()


# Avatar Kak Haechan yang dipilih di Ruang Ganti (id dari global/avatar.gd; bawaan = Kak Haechan asli).
func avatar_id() -> String:
	return str(data["pengaturan"].get("avatar", "bawaan"))


func set_avatar(id) -> void:
	data["pengaturan"]["avatar"] = str(id)
	simpan()


func volume_musik():
	return float(data["pengaturan"].get("volume_musik", 0.8))


func volume_sfx():
	return float(data["pengaturan"].get("volume_sfx", 1.0))


# Volume musik 0.8 (bawaan) setara -10 dB; volume sfx 1.0 (bawaan) setara 0 dB.
func musik_db():
	var v = volume_musik()
	if v <= 0.001:
		return -80.0
	return -10.0 + linear_to_db(v / 0.8)


func sfx_db():
	var v = volume_sfx()
	if v <= 0.001:
		return -80.0
	return linear_to_db(v)


func set_volume(musik, sfx):
	data["pengaturan"]["volume_musik"] = clampf(musik, 0.0, 1.0)
	data["pengaturan"]["volume_sfx"] = clampf(sfx, 0.0, 1.0)
	simpan()


# ---------------------------------------------------------------- reset

# Menghapus progres (level, koin, item, ending, badge, streak). Pengaturan pemain (tema, volume) dipertahankan: tampilan dan
# suara yang sedang berjalan tetap cocok dengan datanya, dan pemain tidak perlu mengatur ulang setelah reset.
func reset():
	var pengaturan = data["pengaturan"].duplicate(true)
	for p in [PATH, TMP, OLD, LevelPeta.PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	LevelPeta.level = 1
	data = _data_baru()
	data["pengaturan"] = pengaturan
	terkunci = false
	pesan = ""
	simpan()    # tulis berkas baru supaya pengaturan tidak hilang kalau game ditutup sebelum ada yang menyimpan
