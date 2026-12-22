extends Node
# Autoload "Global": data yang dibawa dari satu scene ke scene lain, plus akses ke bank soal.
# Semua peran (V1: t1, t2, ih, th; V2: de, ti, fr, sm) dimainkan lewat scenes/game/quiz_level.tscn dan dibaca dari
# data/bank_soal.json. Progres, koin, dan item disimpan oleh autoload Progres.

# Membuka semua level untuk testing: ubah "unlock_all" di data/game_config.json (jangan true di build rilis).
var UNLOCK_ALL = false

const BankValidator = preload("res://global/bank_validator.gd")
const BANK_PATH = "res://data/bank_soal.json"
const GameConfig = preload("res://global/game_config.gd")

# Nilai di bawah dimuat dari data/game_config.json lewat _muat_config().
# Nilai literal di sini hanya cadangan kalau berkas konfigurasi tidak bisa dibaca.
# Aturan koin (diisi dari data/game_config.json, blok "koin"); nilai di sini hanya cadangan.
var KOIN = {"bonus_selamat_datang": 20, "lulus_pertama": 15, "bonus_tipe": {}, "bonus_percobaan_pertama": 5, "ulang_level": 2, "bonus_streak": 5, "bonus_badge": 20, "migrasi_per_level_lulus": 15}
var MIN_CORRECT = 1
var MIN_CORRECT_PERSEN = 0.0
var ENDING_LEVEL = 10
var ROLE_IDS = ["t1", "t2", "ih", "th"]               # Versi 1 (ending V1 dihitung dari sini)
var ROLE_IDS_V2 = ["de", "ti", "fr", "sm"]            # Versi 2
# Scene pilih-level tiap peran mengikuti aturan nama level_select_<id>.tscn (turunan level_select_base.tscn),
# jadi peran baru cukup menambah satu scene turunan; tidak ada daftar jalur yang perlu diubah.
const LEVEL_SELECT_SCENE = "res://scenes/menu/level_select_%s.tscn"
const ROLE_SELECT_SCENE = "res://scenes/menu/role_select.tscn"
const MAIN_MENU_SCENE = "res://scenes/menu/main_menu.tscn"
const QUIZ_SCENE = "res://scenes/game/quiz_level.tscn"
const RESULT_PASS_SCENE = "res://scenes/result/result_pass.tscn"
const RESULT_FAIL_SCENE = "res://scenes/result/result_fail.tscn"
const ENDING_SCENE = "res://scenes/result/ending.tscn"
const BADGE_DIRAIH_SCENE = "res://scenes/result/badge_diraih.tscn"
const STREAK_DIRAIH_SCENE = "res://scenes/result/streak_diraih.tscn"
const Badge = preload("res://global/badge.gd")

var current_role = ""
var last_streak_baru = false    # true: streak bertambah karena level terakhir (ditampilkan streak_diraih.tscn)
var last_badge_baru = []        # badge yang baru terbuka karena level terakhir (ditampilkan badge_diraih.tscn)
var current_role_level = 1
var skip_briefing = false      # true: langsung ke soal (dipakai tombol "Coba lagi")
var _bank: Variant = null

# hasil level yang barusan dimainkan (dibaca oleh scene hasil)
var last_correct = 0
var last_total = 0
var last_min = 0
var last_koin = 0              # koin yang didapat dari level terakhir (0 kalau gagal)
var last_koin_rincian = []     # [{kunci, koin}] asal koin, dibaca layar hasil
var last_outro = ""
var last_level_baru = false    # Level 2 baru saja terbuka
var last_ending_baru = false   # kotak ke-ENDING_LEVEL baru saja lulus, ending belum dilihat
var last_review = []           # per soal: {benar, judul, pertanyaan, penjelasan, tipe}


# ---------------------------------------------------------------- config

func _muat_config() -> void:
	var cfg = GameConfig.data()
	if cfg.is_empty():
		return  # gagal baca; pakai nilai cadangan yang sudah ada di var di atas
	var koin_cfg = cfg.get("koin", {})
	if koin_cfg is Dictionary:
		for k in koin_cfg:
			KOIN[k] = koin_cfg[k]
	MIN_CORRECT = cfg.get("min_correct", MIN_CORRECT)
	MIN_CORRECT_PERSEN = float(cfg.get("min_correct_persen", MIN_CORRECT_PERSEN))
	ENDING_LEVEL = int(cfg.get("ending_level", ENDING_LEVEL))
	UNLOCK_ALL = cfg.get("unlock_all", UNLOCK_ALL)
	ROLE_IDS = cfg.get("role_ids", ROLE_IDS)
	ROLE_IDS_V2 = cfg.get("role_ids_v2", ROLE_IDS_V2)


# Scene pilih-level satu peran; kalau scene-nya tidak ada, kembali ke Pilih Peran.
func scene_pilih_level(role_id) -> String:
	var path = LEVEL_SELECT_SCENE % str(role_id)
	return path if ResourceLoader.exists(path) else ROLE_SELECT_SCENE


# ---------------------------------------------------------------- bank soal

func _muat_bank() -> bool:
	if _bank != null:
		return true
	var f = FileAccess.open(BANK_PATH, FileAccess.READ)
	if f == null:
		push_error("Berkas soal tidak ditemukan: " + BANK_PATH)
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary) or not parsed.has("peran"):
		push_error("Isi bank_soal.json tidak bisa dibaca")
		return false
	_bank = parsed
	return true


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS   # supaya F11 tetap bekerja saat Glosarium menjeda permainan
	_muat_config()
	if OS.is_debug_build() and _muat_bank():
		var hasil = BankValidator.validasi(_bank)
		for w in hasil["peringatan"]:
			push_warning("[bank_soal] " + w)
		if hasil["error"].size() > 0:
			for e in hasil["error"]:
				push_error("[bank_soal] " + e)
			print("bank_soal.json TIDAK VALID, game dihentikan:")
			for e in hasil["error"]:
				print(" - " + e)
			get_tree().quit(1)


# F11: bergantian antara layar penuh dan jendela (ukuran jendela: window_*_override di Project Settings).
func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		get_viewport().set_input_as_handled()
		var w = get_window()
		if w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
			w.mode = Window.MODE_WINDOWED
		else:
			w.mode = Window.MODE_FULLSCREEN


# Data satu peran dari bank soal (null kalau berkas rusak atau peran tidak ada).
func get_role(role_id) -> Variant:
	if not _muat_bank():
		return null
	for r in _bank["peran"]:
		if r["id"] == role_id:
			return r
	return null


func get_role_level(role_id, number) -> Variant:
	var r: Variant = get_role(role_id)
	if r == null:
		return null
	for l in r["level"]:
		if int(l["no"]) == number:
			return l
	return null


# Satu istilah glosarium berdasarkan id (null kalau tidak ada).
func get_istilah(id) -> Variant:
	if not _muat_bank():
		return null
	for t in _bank.get("istilah", []):
		if t["id"] == id:
			return t
	return null


func get_all_istilah():
	if not _muat_bank():
		return []
	return _bank.get("istilah", [])


# ---------------------------------------------------------------- progres level

# true kalau level punya soal dan bisa dimainkan (level tanpa soal tampil terkunci)
func level_siap(role_id, number) -> bool:
	var l: Variant = get_role_level(role_id, number)
	return l != null and l.get("soal", []).size() > 0


func role_unlocked(role_id, number):
	if UNLOCK_ALL or number == 1:
		return true
	return Progres.lulus(Progres.level_id(role_id, number - 1))


func role_passed(role_id, number):
	return Progres.lulus(Progres.level_id(role_id, number))


func role_best(role_id, number):
	return Progres.skor_terbaik(Progres.level_id(role_id, number))


# Versi ending sebuah peran: 1 untuk peran Versi 1, 2 untuk peran Versi 2, 0 kalau peran tidak dikenal.
func ending_versi(role_id) -> int:
	if ROLE_IDS.has(role_id):
		return 1
	if ROLE_IDS_V2.has(role_id):
		return 2
	return 0


# Ending muncul saat kotak level ke-ENDING_LEVEL (default 10) di salah satu peran lulus.
# Peran Versi 1 membuka ending Versi 1, peran Versi 2 membuka ending Versi 2; tiap ending hanya muncul sekali.
func ending_tercapai(role_id, number) -> bool:
	return number == ENDING_LEVEL and ending_versi(role_id) > 0


func go_to_role_level(role_id, number, langsung = false):
	current_role = role_id
	current_role_level = number
	skip_briefing = langsung
	get_tree().change_scene_to_file(QUIZ_SCENE)


# Jumlah benar minimal agar lulus untuk level dengan `total` soal.
# Kalau min_correct_persen diisi, syaratnya mengikuti persentase (level 1 soal tetap 1, level 10 soal jadi 7);
# kalau tidak, dipakai angka tetap min_correct.
func min_correct_untuk(total):
	if MIN_CORRECT_PERSEN <= 0.0:
		return MIN_CORRECT
	return clampi(ceili(total * MIN_CORRECT_PERSEN), 1, maxi(total, 1))


# Layar setelah "Streak" pada alur lulus: badge baru kalau ada, kalau tidak layar hasil.
func scene_setelah_streak() -> String:
	return BADGE_DIRAIH_SCENE if not last_badge_baru.is_empty() else RESULT_PASS_SCENE


# Mencatat hasil level ke progres (lulus, koin, streak harian, badge) dan menyimpannya ke user://progres.json,
# TANPA pindah layar. Dipanggil quiz_level.gd begitu soal terakhir selesai dijawab, jadi hasil, koin, dan streak tetap
# tersimpan walau pemain langsung keluar (Esc atau menutup game) sebelum menekan "Lanjut". Mengembalikan true kalau lulus.
func catat_hasil_level(role_id, number, correct, total, min_correct, outro, review) -> bool:
	var id = Progres.level_id(role_id, number)
	var lulus = correct >= min_correct
	var sudah_lulus = Progres.lulus(id)
	var percobaan_sebelum = Progres.percobaan(id)
	last_correct = correct
	last_total = total
	last_min = min_correct
	last_outro = outro
	last_review = review
	last_koin = 0
	last_koin_rincian = []
	if lulus:
		last_koin_rincian = _rincian_koin(sudah_lulus, percobaan_sebelum, correct, total, review)
		for r in last_koin_rincian:
			last_koin += int(r["koin"])
		Progres.tambah_koin(last_koin, false)   # ikut tersimpan bersama hasil level di bawah
	Progres.catat_hasil(id, lulus, correct)
	last_level_baru = lulus and number == 1 and not sudah_lulus
	last_ending_baru = lulus and ending_tercapai(role_id, number) and not Progres.ending_dilihat(ending_versi(role_id))
	last_streak_baru = false
	if lulus:
		last_streak_baru = Progres.catat_hari_main()   # streak hanya bertambah untuk level yang lulus, bukan sekadar mencoba
	last_badge_baru = Badge.cek_baru() if lulus else []
	var bonus = 0
	if last_streak_baru:
		bonus += _tambah_rincian(last_koin_rincian, "bonus_streak", int(KOIN.get("bonus_streak", 0)))
	if not last_badge_baru.is_empty():
		bonus += _tambah_rincian(last_koin_rincian, "bonus_badge", int(KOIN.get("bonus_badge", 0)) * last_badge_baru.size())
	if bonus > 0:
		last_koin += bonus
		Progres.tambah_koin(bonus)
	return lulus


# Rincian koin dari satu kelulusan level: [{kunci, koin}]. Level yang sudah pernah lulus hanya memberi koin ulang kecil.
func _rincian_koin(sudah_lulus, percobaan_sebelum, correct, total, review) -> Array:
	var hasil = []
	if sudah_lulus:
		_tambah_rincian(hasil, "ulang_level", int(KOIN.get("ulang_level", 0)))
		return hasil
	_tambah_rincian(hasil, "lulus_pertama", int(KOIN.get("lulus_pertama", 0)))
	var tabel = KOIN.get("bonus_tipe", {})
	var bonus_tipe = 0
	if tabel is Dictionary:
		for r in review:
			bonus_tipe = maxi(bonus_tipe, int(tabel.get(str(r.get("tipe", "")), 0)))
	_tambah_rincian(hasil, "bonus_tipe", bonus_tipe)
	if percobaan_sebelum == 0 and correct >= total:
		_tambah_rincian(hasil, "bonus_percobaan_pertama", int(KOIN.get("bonus_percobaan_pertama", 0)))
	return hasil


# Menambah satu baris rincian kalau koinnya > 0; mengembalikan koin yang ditambahkan.
func _tambah_rincian(daftar, kunci, koin) -> int:
	if koin <= 0:
		return 0
	daftar.append({"kunci": kunci, "koin": koin})
	return koin


# Pindah ke layar setelah level selesai (hasil sudah dicatat oleh catat_hasil_level).
# Urutan layar kalau lulus: streak bertambah -> badge baru -> hasil level. Tiap layar lanjut lewat scene_setelah_streak().
func lanjut_setelah_level() -> void:
	if last_correct >= last_min:
		get_tree().change_scene_to_file(STREAK_DIRAIH_SCENE if last_streak_baru else scene_setelah_streak())
	else:
		get_tree().change_scene_to_file(RESULT_FAIL_SCENE)


# Cara lama (catat + pindah layar sekaligus); dipertahankan supaya pemanggil lain tetap jalan.
func finish_role_level(role_id, number, correct, total, min_correct, outro, review):
	catat_hasil_level(role_id, number, correct, total, min_correct, outro, review)
	lanjut_setelah_level()
