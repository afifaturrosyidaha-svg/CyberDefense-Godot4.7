extends Control
# Maskot (avatar yang sedang dipakai) berjalan di peta kantor: tombol panah atau WASD.
# Semua koordinat di bawah memakai piksel gambar peta (2576 x 1449).

const Avatar = preload("res://global/avatar.gd")
const Badge = preload("res://global/badge.gd")
const IKON_KOIN = preload("res://assets/images/icon_koin.svg")

const TeksUI = preload("res://global/teks_ui.gd")
const Kasus = preload("res://scenes/menu/kasus_data.gd")
const PanelKasus = preload("res://scenes/menu/panel_kasus.gd")

const Level = preload("res://scenes/menu/level_peta_data.gd")

const UKURAN_PETA = Vector2(2576, 1449)
# Satu bingkai di lembar sprite: gambar asli 260x232 diberi ruang transparan (16 px kiri/atas/kanan, 20 px bawah)
# supaya kaki dan sayap tidak menempel di tepi bingkai dan tidak terlihat terpotong saat diperkecil.
const BINGKAI = Vector2(292, 268)
const TITIK_KAKI = Vector2(146, 248)   # titik pijak di dalam bingkai (tengah bawah gambar asli)
const SKALA = 0.75
const KECEPATAN = 420.0
const LAMA_LANGKAH = 0.13    # detik per bingkai; satu siklus jalan = 4 bingkai
const BINGKAI_DIAM = 1       # pose berdiri

# Area lantai yang boleh diinjak (x, y, lebar, tinggi).
const LANTAI = [
	Rect2(955, 700, 685, 670),       # lobi tengah
	Rect2(800, 740, 1030, 250),      # lobi bagian lebar
	Rect2(850, 960, 880, 185),       # lobi bawah
	Rect2(965, 340, 895, 135),       # Analis Tier 1
	Rect2(1690, 320, 170, 460),      # koridor kanan
	Rect2(1590, 640, 210, 160),      # penghubung lobi - koridor
	Rect2(1800, 320, 680, 52),       # Analis Tier 2
	Rect2(720, 305, 225, 335),       # SOC Manager (kanan)
	Rect2(130, 540, 770, 60),        # SOC Manager (bawah)
	Rect2(850, 340, 160, 140),       # pintu SOC Manager
	Rect2(780, 620, 140, 200),       # lorong SOC Manager
	Rect2(225, 795, 625, 105),       # Forensik
	Rect2(590, 785, 310, 120),       # pintu Forensik
	Rect2(125, 1060, 735, 305),      # Threat Intel
	Rect2(760, 1030, 230, 120),      # pintu Threat Intel
	Rect2(860, 1180, 75, 185),       # Threat Intel (pojok)
	Rect2(1780, 540, 280, 105),      # Detection Engineer
	Rect2(1780, 595, 700, 50),       # Detection Engineer (depan meja)
	Rect2(1730, 765, 330, 130),      # Threat Hunter
	Rect2(1730, 850, 750, 45),       # Threat Hunter (depan meja)
	Rect2(1580, 1030, 360, 120),     # pintu Incident Handler
	Rect2(1665, 1050, 815, 315),     # Incident Handler
]

# Benda di dalam area lantai yang tidak bisa ditembus.
const HALANGAN = [
	Rect2(1180, 610, 215, 90),       # meja resepsionis
	Rect2(1505, 640, 120, 70),       # lemari arsip
	Rect2(965, 1080, 100, 220),      # gerbang lobi
	Rect2(1065, 1170, 85, 45),       # kaca gerbang
	Rect2(1150, 1080, 45, 220),      # gerbang lobi
	Rect2(1385, 1080, 45, 220),      # gerbang lobi
	Rect2(1430, 1170, 95, 45),       # kaca gerbang
	Rect2(1570, 1080, 45, 220),      # gerbang lobi
	Rect2(305, 1165, 80, 90),        # meja Threat Intel
	Rect2(465, 1165, 80, 90),        # meja Threat Intel
	Rect2(245, 1315, 200, 50),       # sofa
	Rect2(95, 1125, 70, 135),        # sofa
	Rect2(625, 1290, 235, 75),       # meja pantry
	Rect2(1975, 1140, 325, 150),     # meja rapat
	Rect2(1660, 1190, 55, 90),       # dispenser
]

# Aturan shift. Jeda alarm, waktu ke ruangan, dan hukuman salah/telat mengikuti level (lihat level_peta_data.gd).
# Batang Keamanan bergaya pixel: kotak berbingkai dengan segmen merah (tiap segmen = 10%).
const SEGMEN_KEAMANAN = 10
const WARNA_SEGMEN = Color("#f4515f")
const WARNA_TEPI_BATANG = Color(0.9765, 0.4510, 0.0863)

# Warna bilah atas: mengikuti tema game (panel gelap, bingkai cokelat, aksen oranye).
const WARNA_AKSEN = Color(0.9765, 0.4510, 0.0863)
const WARNA_AKSEN_TERANG = Color(0.9843, 0.5451, 0.2196)
const WARNA_BINGKAI_HUD = Color(0.4196, 0.2314, 0.1098)
const WARNA_PANEL_HUD = Color(0.094, 0.094, 0.094, 0.94)
const WARNA_UBIN = Color(0.1647, 0.1059, 0.0627)
const WARNA_UBIN_SOROT = Color(0.2275, 0.1412, 0.0706)
const WARNA_UBIN_TEKAN = Color(0.12, 0.07, 0.04)
const WARNA_SLOT = Color(0.05, 0.05, 0.05, 0.95)
const WARNA_TEPI_SLOT = Color(0.22, 0.22, 0.22)
const WARNA_KOIN = Color(1.0, 0.82, 0.25)

# Mode Latihan: lingkaran oranye di lobi tempat pemain berjalan pada langkah pertama.
const TITIK_LATIHAN = Vector2(1450, 830)

const BONUS_AMAN = 5        # Keamanan, jika benar pada percobaan pertama
const KOIN_KASUS = 15
const KOIN_SEKALI_COBA = 5
const KOIN_PER_BINTANG = 10

# "area" = bagian lantai di dalam ruangan, "ikon" = titik ikon ! di samping papan nama.
const RUANGAN = [
	{"nama": "Analis Tier 1", "area": Rect2(965, 340, 720, 135), "ikon": Vector2(1455, 105)},
	{"nama": "Analis Tier 2", "area": Rect2(1860, 320, 620, 52), "ikon": Vector2(2275, 105)},
	{"nama": "Incident Handler", "area": Rect2(1720, 1050, 760, 315), "ikon": Vector2(2320, 937)},
	{"nama": "Threat Hunter", "area": Rect2(1880, 765, 600, 130), "ikon": Vector2(2370, 680)},
	{"nama": "Detection Engineer", "area": Rect2(1880, 540, 600, 105), "ikon": Vector2(2395, 410)},
	{"nama": "Threat Intel Analyst", "area": Rect2(125, 1060, 700, 305), "ikon": Vector2(592, 937)},
	{"nama": "Forensik (DFIR)", "area": Rect2(225, 795, 420, 105), "ikon": Vector2(502, 635)},
	{"nama": "SOC Manager", "area": Rect2(130, 305, 760, 300), "ikon": Vector2(640, 106)},
]

# Urutan kolom di lembar sprite: depan, belakang, kiri, kanan.
enum Arah { BAWAH, ATAS, KIRI, KANAN }

@onready var dunia: Node2D = $Dunia
@onready var maskot: Sprite2D = $Dunia/Maskot

var posisi = Vector2(1290, 880)     # titik kaki maskot
var arah = Arah.BAWAH
var waktu = 0.0

var ruang_alarm = -1        # indeks RUANGAN yang sedang bermasalah, -1 = aman
var sisa_jeda = 0.0
var kedip = 0.0

var ikon: Panel
var info: Label
var tombol_selesai: Button
var sirene: AudioStreamPlayer

var panel_kasus: PanelKasus
var sisa_kasus = []         # kasus yang belum selesai di putaran ini
var total_kasus = 0         # jumlah kasus di level ini
var kasus_aktif = {}

var keamanan = 100
var koin_shift = 0
var sisa_sampai = 0.0
var sudah_sampai = false
var telat = false
var jumlah_salah = 0
var shift_berakhir = false
var label_level: Label
var latihan = false                 # Mode Latihan: terpandu, tanpa hukuman, tanpa koin
var teks_latihan = {}
var langkah_latihan = 0
var penanda: Panel                  # lingkaran oranye penunjuk tujuan
var panel_pemandu: PanelContainer
var label_pemandu: Label
var label_langkah_pemandu: Label
var label_keamanan: Label      # angka persen di samping batang
var batang_keamanan: Control   # batang segmen merah
var label_koin: Label

var waktu_main = 0.0        # detik, tidak bertambah saat jeda
var label_waktu: Label
var layar_pengaturan: Control    # pengaturan volume: game TETAP berjalan
var layar_pause: Control         # pause: game berhenti
var kotak_pause: Control         # panel di tengah layar pause (disembunyikan saat pengaturan dibuka dari pause)
var slider_musik: HSlider
var slider_sfx: HSlider


func _ready():
	# Skrip ini tetap menerima input saat jeda; permainannya dihentikan di _process.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var path = "res://assets/images/jalan/%s.png" % str(Avatar.dipilih()["id"])
	if not ResourceLoader.exists(path):
		path = "res://assets/images/jalan/bawaan.png"
	maskot.texture = load(path)
	maskot.region_enabled = true
	maskot.region_filter_clip_enabled = true    # jangan mencampur piksel bingkai tetangga
	maskot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR    # tanpa mipmap, supaya tepi bingkai tidak kabur
	maskot.centered = false
	maskot.scale = Vector2(SKALA, SKALA)
	resized.connect(_atur_skala)
	_atur_skala()
	_gambar_maskot(BINGKAI_DIAM)
	_buat_tampilan_alarm()
	_buat_hud()
	panel_kasus = PanelKasus.new()
	add_child(panel_kasus)
	panel_kasus.selesai.connect(_selesaikan_alarm)
	panel_kasus.salah.connect(_jawaban_salah)
	panel_kasus.ditutup.connect(func(): get_tree().paused = false)
	sisa_kasus = Kasus.untuk_level(Level.level)
	total_kasus = sisa_kasus.size()
	sisa_jeda = Level.jeda_acak(Level.level)
	if Level.latihan:
		_siapkan_latihan()


func _buat_tampilan_alarm():
	sirene = AudioStreamPlayer.new()
	sirene.stream = load("res://assets/audio/sfx_alarm.wav")
	sirene.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sirene)
	# Diulang terus selama alarm masih menyala.
	sirene.finished.connect(_bunyikan_sirene)

	var gaya = StyleBoxFlat.new()
	gaya.bg_color = Color(0.86, 0.08, 0.08)
	gaya.border_color = Color.WHITE
	gaya.set_border_width_all(6)
	gaya.set_corner_radius_all(45)
	ikon = Panel.new()
	ikon.size = Vector2(90, 90)
	ikon.pivot_offset = ikon.size / 2.0
	ikon.add_theme_stylebox_override("panel", gaya)
	var seru = Label.new()
	seru.text = "!"
	seru.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seru.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seru.add_theme_font_size_override("font_size", 60)
	seru.add_theme_color_override("font_color", Color.WHITE)
	ikon.add_child(seru)
	seru.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ikon.visible = false
	dunia.add_child(ikon)

	info = Label.new()
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 26)
	info.add_theme_color_override("font_color", Color.WHITE)
	# Pita gelap di belakang tulisan supaya terbaca di atas peta, baik di tema gelap maupun terang.
	var pita = _gaya(WARNA_PANEL_HUD, WARNA_AKSEN, 2, 12)
	pita.content_margin_left = 22
	pita.content_margin_right = 22
	pita.content_margin_top = 4
	pita.content_margin_bottom = 4
	info.add_theme_stylebox_override("normal", pita)
	info.set_meta("tema_tetap", true)    # warnanya tidak ikut dibalik oleh tema terang
	add_child(info)
	# Lebar pita mengikuti panjang tulisan, di tengah bawah layar.
	info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	info.grow_horizontal = Control.GROW_DIRECTION_BOTH
	info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info.offset_left = 0
	info.offset_right = 0
	info.offset_top = -10
	info.offset_bottom = -10
	info.visible = false

	tombol_selesai = Button.new()
	tombol_selesai.text = "Selesaikan masalah"
	tombol_selesai.theme_type_variation = &"ButtonOrange"
	tombol_selesai.focus_mode = Control.FOCUS_NONE
	tombol_selesai.visible = false
	tombol_selesai.pressed.connect(_buka_kasus)
	add_child(tombol_selesai)
	tombol_selesai.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tombol_selesai.offset_left = -180
	tombol_selesai.offset_right = 180
	tombol_selesai.offset_top = -116
	tombol_selesai.offset_bottom = -64


func _perbarui_alarm(delta):
	if ruang_alarm < 0:
		sisa_jeda -= delta
		if sisa_jeda <= 0.0:
			_mulai_alarm()
		return
	# Alarm tetap menyala sampai diselesaikan.
	kedip += delta
	var terang = fmod(kedip, 0.7) < 0.45
	ikon.modulate.a = 1.0 if terang else 0.25
	ikon.scale = Vector2.ONE * (1.15 if terang else 1.0)
	var di_dalam = RUANGAN[ruang_alarm]["area"].has_point(posisi)
	tombol_selesai.visible = di_dalam
	if di_dalam:
		sudah_sampai = true
	if latihan:
		info.text = str(teks_latihan["info_alarm"])
		return
	var nama = RUANGAN[ruang_alarm]["nama"]
	if sudah_sampai:
		info.text = "Tangani masalah di ruang %s" % nama
	elif telat:
		info.text = "TERLAMBAT! Segera ke ruang %s" % nama
	else:
		sisa_sampai -= delta
		info.text = "PERINGATAN! Ke ruang %s dalam %d detik" % [nama, ceili(maxf(sisa_sampai, 0.0))]
		if sisa_sampai <= 0.0:
			telat = true
			_ubah_keamanan(-Level.hukum_telat(Level.level))


func _mulai_alarm():
	if sisa_kasus.is_empty():
		return
	kasus_aktif = sisa_kasus[0]
	ruang_alarm = kasus_aktif["ruang"]
	sisa_sampai = Level.batas_detik(Level.level)
	sudah_sampai = false
	telat = false
	jumlah_salah = 0
	kedip = 0.0
	ikon.position = RUANGAN[ruang_alarm]["ikon"] - ikon.size / 2.0
	ikon.visible = true
	info.text = "PERINGATAN! Ada masalah di ruang %s" % RUANGAN[ruang_alarm]["nama"]
	_bunyikan_sirene()


# Volume mengikuti slider Efek Suara di Pengaturan (0 = senyap).
func _bunyikan_sirene():
	var db = Progres.sfx_db()
	if ruang_alarm < 0 or db <= -79.0:
		return
	sirene.volume_db = db - 3.0
	sirene.play()


func _ubah_keamanan(nilai: int):
	keamanan = clampi(keamanan + nilai, 0, 100)
	_perbarui_status()
	if keamanan == 0:
		_akhiri_shift(false)


func _perbarui_status():
	label_level.text = str(teks_latihan["label_level"]) if latihan else "Level %d" % Level.level
	label_keamanan.text = "%d%%" % keamanan
	_isi_batang(batang_keamanan, keamanan)
	label_koin.text = "Koin: %d" % Progres.koin()


func _jawaban_salah():
	if latihan:
		panel_kasus.catatan = str(teks_latihan["catatan_salah"])
		return
	jumlah_salah += 1
	var hukum = Level.hukum_salah(Level.level)
	panel_kasus.catatan = "(−%d%% Keamanan, sisa %d%%)" % [hukum, maxi(keamanan - hukum, 0)]
	_ubah_keamanan(-hukum)


func _akhiri_shift(menang: bool):
	shift_berakhir = true
	panel_kasus.visible = false
	layar_pengaturan.visible = false
	layar_pause.visible = false
	sirene.stop()
	ikon.visible = false
	tombol_selesai.visible = false
	info.text = ""
	ruang_alarm = -1
	MusicPlayer.stream_paused = false
	get_tree().paused = true

	var bintang = 0
	var kabar = []    # baris tambahan di layar akhir: streak dan badge baru
	if menang:
		bintang = 3 if keamanan >= 80 else (2 if keamanan >= 50 else 1)
		# Level yang sudah pernah lulus hanya memberi koin ulang (dicek sebelum bintang disimpan).
		if Level.bintang(Level.level) > 0:
			koin_shift = int(Global.KOIN["ulang_level"])
		else:
			koin_shift += bintang * KOIN_PER_BINTANG
		# Streak harian dan badge, sama seperti mode kuis (hanya untuk level yang lulus).
		if Progres.catat_hari_main():
			koin_shift += int(Global.KOIN["bonus_streak"])
			kabar.append("Streak %d hari!" % Progres.streak_sekarang())
		for b in Badge.cek_baru():
			koin_shift += int(Global.KOIN["bonus_badge"])
			kabar.append("Badge baru: %s" % b["nama"])
		Progres.tambah_koin(koin_shift)
	else:
		koin_shift = 0    # hanya kelulusan yang memberi koin
	_perbarui_status()
	Level.simpan(Level.level, bintang)

	var layar = ColorRect.new()
	layar.color = Color(0.03, 0.06, 0.1, 0.92)
	add_child(layar)
	layar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tengah = CenterContainer.new()
	layar.add_child(tengah)
	tengah.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var kotak = VBoxContainer.new()
	kotak.add_theme_constant_override("separation", 18)
	tengah.add_child(kotak)
	for baris in [
		("LEVEL %d SELESAI!" if menang else "LEVEL %d GAGAL") % Level.level,
		"★".repeat(bintang) + "☆".repeat(3 - bintang),
		_baris_keamanan_akhir(label_waktu.text),
		"Koin didapat: %d   Total: %d" % [koin_shift, Progres.koin()],
	] + kabar:
		if baris is Control:
			kotak.add_child(baris)
			continue
		var l = Label.new()
		l.text = baris
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 44)
		l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
		kotak.add_child(l)
	if menang and Level.level < Level.JUMLAH:
		kotak.add_child(_tombol("Level berikutnya", func():
			Level.level += 1
			_pindah("res://scenes/menu/peta_kantor.tscn")))
	kotak.add_child(_tombol("Main lagi", _pindah.bind("res://scenes/menu/peta_kantor.tscn")))
	kotak.add_child(_tombol("Beli skin di Toko", _pindah.bind("res://scenes/menu/toko.tscn")))
	kotak.add_child(_tombol("Pilih Level", _pindah.bind("res://scenes/menu/level_peta.tscn")))


func _pindah(tujuan: String):
	get_tree().paused = false
	get_tree().change_scene_to_file(tujuan)


func _buka_kasus():
	if ruang_alarm < 0 or panel_kasus.visible or layar_pengaturan.visible or layar_pause.visible or not RUANGAN[ruang_alarm]["area"].has_point(posisi):
		return
	get_tree().paused = true
	panel_kasus.buka(kasus_aktif)


# Dipanggil setelah kode pemain lulus.
func _selesaikan_alarm():
	get_tree().paused = false
	if latihan:
		_latihan_selesai()
		return
	sisa_kasus.erase(kasus_aktif)
	var nomor = total_kasus - sisa_kasus.size()
	var koin = KOIN_KASUS
	if jumlah_salah == 0:
		koin += KOIN_SEKALI_COBA
		_ubah_keamanan(BONUS_AMAN)
	koin_shift += koin    # dibayarkan di akhir shift, hanya kalau lulus
	_perbarui_status()
	if Level.bintang(Level.level) > 0:
		info.text = "Masalah selesai (%d/%d). Level ulangan: koin kecil di akhir." % [nomor, total_kasus]
	else:
		info.text = "Masalah selesai (%d/%d). +%d koin jika level lulus" % [nomor, total_kasus, koin]
	ruang_alarm = -1
	sirene.stop()
	sisa_jeda = Level.jeda_acak(Level.level)
	ikon.visible = false
	tombol_selesai.visible = false
	if sisa_kasus.is_empty():
		_akhiri_shift(true)


func _unhandled_input(event):
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if panel_kasus.visible or shift_berakhir:
		return
	if event.physical_keycode == KEY_ESCAPE:
		# Esc: tutup pengaturan kalau sedang terbuka; kalau tidak, pause / lanjutkan.
		if layar_pengaturan.visible:
			_atur_pengaturan(false)
		else:
			_atur_pause(not layar_pause.visible)
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_E and not get_tree().paused:
		_buka_kasus()


# ---------------------------------------------------------------- Mode Latihan
# Tiga langkah terpandu: (0) jalan ke lingkaran oranye, (1) jalan ke ruang yang beralarm, (2) buka kasus.
# Tidak ada batas waktu, hukuman Keamanan, koin, bintang, maupun penyimpanan progres.
func _siapkan_latihan():
	latihan = true
	teks_latihan = TeksUI.data()["latihan_peta"]
	sisa_kasus = [Kasus.LATIHAN]
	total_kasus = 1
	sisa_jeda = 1.0e9          # tidak ada alarm acak; alarm dimulai oleh langkah 2
	_perbarui_status()

	# Lingkaran oranye penunjuk tujuan (di bawah maskot).
	var gaya = StyleBoxFlat.new()
	gaya.bg_color = Color(WARNA_AKSEN, 0.25)
	gaya.border_color = WARNA_AKSEN
	gaya.set_border_width_all(6)
	gaya.set_corner_radius_all(55)
	penanda = Panel.new()
	penanda.size = Vector2(110, 110)
	penanda.pivot_offset = penanda.size / 2.0
	penanda.position = TITIK_LATIHAN - penanda.size / 2.0
	penanda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	penanda.add_theme_stylebox_override("panel", gaya)
	dunia.add_child(penanda)
	dunia.move_child(penanda, maskot.get_index())

	# Kotak pemandu di bawah layar (di bawah layar pause/pengaturan, di atas peta).
	panel_pemandu = PanelContainer.new()
	panel_pemandu.add_theme_stylebox_override("panel", _gaya(WARNA_PANEL_HUD, WARNA_AKSEN, 2, 14, 20, 12))
	panel_pemandu.custom_minimum_size = Vector2(900, 0)
	add_child(panel_pemandu)
	move_child(panel_pemandu, layar_pause.get_index())
	panel_pemandu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel_pemandu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel_pemandu.offset_top = -240
	panel_pemandu.offset_bottom = -128
	var kotak = VBoxContainer.new()
	kotak.add_theme_constant_override("separation", 8)
	panel_pemandu.add_child(kotak)
	var atas = HBoxContainer.new()
	kotak.add_child(atas)
	label_langkah_pemandu = Label.new()
	label_langkah_pemandu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_langkah_pemandu.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_langkah_pemandu.add_theme_font_size_override("font_size", 16)
	label_langkah_pemandu.add_theme_color_override("font_color", WARNA_AKSEN)
	atas.add_child(label_langkah_pemandu)
	var keluar = _tombol(str(teks_latihan["keluar"]), _pindah.bind("res://scenes/menu/role_select.tscn"))
	keluar.theme_type_variation = &"ButtonGhost"
	atas.add_child(keluar)
	label_pemandu = Label.new()
	label_pemandu.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_pemandu.custom_minimum_size = Vector2(860, 0)
	label_pemandu.add_theme_font_size_override("font_size", 21)
	label_pemandu.add_theme_color_override("font_color", Color(0.9255, 0.9059, 0.8745))
	kotak.add_child(label_pemandu)
	_atur_langkah_latihan(0)


func _atur_langkah_latihan(n: int):
	langkah_latihan = n
	var daftar = teks_latihan["langkah"]
	var isian = {"ruang": RUANGAN[Kasus.LATIHAN["ruang"]]["nama"], "batas": int(Level.batas_detik(Level.level))}
	label_langkah_pemandu.text = str(teks_latihan["pemandu_langkah"]) % [n + 1, daftar.size()]
	label_pemandu.text = str(daftar[n]).format(isian)


# Dipanggil tiap bingkai: memeriksa apakah pemain sudah menyelesaikan langkah sekarang.
func _perbarui_latihan():
	if not latihan or shift_berakhir:
		return
	if langkah_latihan == 0:
		var denyut = sin(Time.get_ticks_msec() / 160.0)
		penanda.modulate.a = 0.7 + 0.3 * denyut
		penanda.scale = Vector2.ONE * (1.0 + 0.1 * denyut)
		if posisi.distance_to(TITIK_LATIHAN) < 70.0:
			penanda.visible = false
			_atur_langkah_latihan(1)
			_mulai_alarm()
	elif langkah_latihan == 1 and sudah_sampai:
		_atur_langkah_latihan(2)


func _latihan_selesai():
	ruang_alarm = -1
	sirene.stop()
	ikon.visible = false
	tombol_selesai.visible = false
	info.text = ""
	panel_kasus.visible = false
	panel_pemandu.visible = false
	shift_berakhir = true
	get_tree().paused = true

	var lapisan = ColorRect.new()
	lapisan.color = Color(0, 0, 0, 0.7)
	add_child(lapisan)
	lapisan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tengah = CenterContainer.new()
	lapisan.add_child(tengah)
	tengah.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _gaya(WARNA_PANEL_HUD, WARNA_AKSEN, 2, 16, 32, 26))
	tengah.add_child(panel)
	var kotak = VBoxContainer.new()
	kotak.add_theme_constant_override("separation", 16)
	panel.add_child(kotak)
	var judul = Label.new()
	judul.text = str(teks_latihan["selesai_judul"])
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_font_size_override("font_size", 40)
	judul.add_theme_color_override("font_color", WARNA_AKSEN)
	kotak.add_child(judul)
	var isi = Label.new()
	isi.text = str(teks_latihan["selesai_isi"])
	isi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	isi.custom_minimum_size = Vector2(620, 0)
	isi.add_theme_font_size_override("font_size", 20)
	isi.add_theme_color_override("font_color", Color(0.9255, 0.9059, 0.8745))
	kotak.add_child(isi)
	kotak.add_child(_tombol(str(teks_latihan["tombol_main"]), _mulai_level_satu))
	var ulang = _tombol(str(teks_latihan["tombol_ulang"]), _ulangi_latihan)
	ulang.theme_type_variation = &"ButtonGhost"
	kotak.add_child(ulang)
	var kembali = _tombol(str(teks_latihan["tombol_kembali"]), _pindah.bind("res://scenes/menu/role_select.tscn"))
	kembali.theme_type_variation = &"ButtonGhost"
	kotak.add_child(kembali)


func _mulai_level_satu():
	Level.level = 1
	Level.latihan = false
	_pindah("res://scenes/menu/peta_kantor.tscn")


func _ulangi_latihan():
	Level.level = 1
	Level.latihan = true
	_pindah("res://scenes/menu/peta_kantor.tscn")


# Bilah atas: satu panel gelap berbingkai berisi ubin ikon (pengaturan, pause), lalu Level, Keamanan, Waktu, Koin.
func _buat_hud():
	var panel = PanelContainer.new()
	var gaya_panel = _gaya(WARNA_PANEL_HUD, WARNA_BINGKAI_HUD, 2, 14, 8, 6)
	gaya_panel.shadow_color = Color(0, 0, 0, 0.45)
	gaya_panel.shadow_size = 6
	gaya_panel.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", gaya_panel)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.position = Vector2(12, 8)

	var baris = HBoxContainer.new()
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baris.add_theme_constant_override("separation", 10)
	panel.add_child(baris)

	# Ubin pengaturan (roda gigi): membuka pengaturan volume, game tetap berjalan.
	var gir = TextureRect.new()
	gir.texture = _buat_tekstur_gir()
	gir.modulate = WARNA_AKSEN
	gir.custom_minimum_size = Vector2(26, 26)
	gir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gir.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	gir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baris.add_child(_tombol_ikon(gir, _atur_pengaturan.bind(true), "Pengaturan"))

	# Ubin pause (dua batang): menghentikan game sampai dilanjutkan.
	var batang = HBoxContainer.new()
	batang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	batang.add_theme_constant_override("separation", 5)
	for n in 2:
		var b = ColorRect.new()
		b.color = WARNA_AKSEN
		b.custom_minimum_size = Vector2(7, 22)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		batang.add_child(b)
	baris.add_child(_tombol_ikon(batang, _atur_pause.bind(true), "Pause (Esc)"))

	baris.add_child(_pemisah())
	label_level = _chip(baris, 80)                       # label oranye bawaan tema
	label_keamanan = _chip_keamanan(baris)               # slot gelap: batang segmen + persen
	label_waktu = _chip(baris, 70, null, true)
	label_waktu.text = "00:00"
	label_koin = _chip(baris, 90, IKON_KOIN, true)
	# Di tema terang slotnya terang, jadi angka koin memakai cokelat tua supaya jelas.
	label_koin.add_theme_color_override("font_color", Color("7a3e00") if Tema.terang_aktif() else WARNA_KOIN)
	_perbarui_status()
	_buat_layar_pause()
	_buat_layar_pengaturan()


# Kotak berwarna dengan bingkai dan sudut membulat; dipakai untuk panel, ubin, dan slot bilah atas.
func _gaya(warna: Color, tepi: Color, lebar_tepi: int, radius: int, margin_x: int = 0, margin_y: int = 0) -> StyleBoxFlat:
	var g = StyleBoxFlat.new()
	g.bg_color = warna
	g.border_color = tepi
	g.set_border_width_all(lebar_tepi)
	g.set_corner_radius_all(radius)
	g.content_margin_left = margin_x
	g.content_margin_right = margin_x
	g.content_margin_top = margin_y
	g.content_margin_bottom = margin_y
	return g


# Ubin ikon persegi bersudut bulat: cokelat gelap berbingkai oranye, menyala saat disorot.
func _tombol_ikon(ikon: Control, aksi: Callable, petunjuk: String) -> Button:
	var t = Button.new()
	t.custom_minimum_size = Vector2(46, 46)
	t.focus_mode = Control.FOCUS_NONE
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	t.tooltip_text = petunjuk
	t.add_theme_stylebox_override("normal", _gambar_tombol("ghost", 4))
	t.add_theme_stylebox_override("hover", _gambar_tombol("ghost_hover", 4))
	t.add_theme_stylebox_override("pressed", _gambar_tombol("ghost_tekan", 4))
	t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	t.pressed.connect(aksi)
	_ikon_di_tombol(t, ikon)
	return t


# Garis pemisah tegak antar kelompok di bilah atas.
func _pemisah() -> Control:
	var g = ColorRect.new()
	g.color = WARNA_TEPI_SLOT
	g.custom_minimum_size = Vector2(2, 30)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


# Roda gigi putih (cincin dengan 8 gigi) digambar ke sebuah gambar, lalu dipakai sebagai tekstur.
func _buat_tekstur_gir() -> ImageTexture:
	var ukuran = 64
	var gambar = Image.create(ukuran, ukuran, false, Image.FORMAT_RGBA8)
	var pusat = Vector2(ukuran - 1, ukuran - 1) / 2.0
	var r = ukuran / 2.0
	for y in ukuran:
		for x in ukuran:
			var d = Vector2(x, y) - pusat
			var jarak = d.length() / r
			var isi = false
			if jarak >= 0.40 and jarak <= 0.72:
				isi = true
			elif jarak > 0.72 and jarak <= 0.97:
				# 8 gigi, makin ke ujung makin ramping
				var sudut = fposmod(d.angle() + TAU / 16.0, TAU / 8.0) - TAU / 16.0
				isi = absf(sudut) < lerpf(0.26, 0.18, (jarak - 0.72) / 0.25)
			if isi:
				gambar.set_pixel(x, y, Color.WHITE)
	gambar.generate_mipmaps()
	return ImageTexture.create_from_image(gambar)


# Menaruh gambar di tengah tombol tanpa menghalangi klik.
func _ikon_di_tombol(tombol: Button, ikon: Control):
	var tengah = CenterContainer.new()
	tengah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tombol.add_child(tengah)
	tengah.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tengah.add_child(ikon)


# Kotak berbingkai putih berisi segmen merah, seperti bilah loading bergaya pixel.
func _buat_batang(lebar_segmen: float, tinggi_segmen: float, jarak_tepi: int) -> PanelContainer:
	var gaya = StyleBoxFlat.new()
	gaya.bg_color = Color(0.09, 0.11, 0.11)
	gaya.set_border_width_all(2 if tinggi_segmen < 30.0 else 3)
	gaya.border_color = WARNA_TEPI_BATANG
	gaya.set_content_margin_all(jarak_tepi)
	var kotak = PanelContainer.new()
	kotak.add_theme_stylebox_override("panel", gaya)
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var isi = HBoxContainer.new()
	isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	isi.add_theme_constant_override("separation", maxi(2, int(lebar_segmen / 3.0)))
	kotak.add_child(isi)
	var segmen = []
	for i in SEGMEN_KEAMANAN:
		var s = ColorRect.new()
		s.custom_minimum_size = Vector2(lebar_segmen, tinggi_segmen)
		s.color = Color(0, 0, 0, 0)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		isi.add_child(s)
		segmen.append(s)
	kotak.set_meta("segmen", segmen)
	return kotak


# Segmen menyala dari kiri; 1% sampai 10% = 1 segmen, 100% = semua segmen.
func _isi_batang(kotak: Control, persen: int):
	var nyala = ceili(clampi(persen, 0, 100) * SEGMEN_KEAMANAN / 100.0)
	var segmen = kotak.get_meta("segmen")
	for i in segmen.size():
		segmen[i].color = WARNA_SEGMEN if i < nyala else Color(0, 0, 0, 0)


# Chip Keamanan di bilah atas: batang segmen + angka persen.
func _chip_keamanan(induk: Control) -> Label:
	var chip = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", _gaya(WARNA_SLOT, WARNA_TEPI_SLOT, 1, 8, 10, 6))
	chip.tooltip_text = "Keamanan"
	induk.add_child(chip)
	var isi = HBoxContainer.new()
	isi.alignment = BoxContainer.ALIGNMENT_CENTER
	isi.add_theme_constant_override("separation", 10)
	chip.add_child(isi)
	batang_keamanan = _buat_batang(9, 18, 4)
	isi.add_child(batang_keamanan)
	var l = Label.new()
	l.theme_type_variation = &"LabelScore"
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(56, 0)
	isi.add_child(l)
	return l


# Baris Keamanan di layar akhir level: batang besar + persen + waktu.
func _baris_keamanan_akhir(waktu_teks: String) -> HBoxContainer:
	var baris = HBoxContainer.new()
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 20)
	var batang = _buat_batang(22, 38, 5)
	baris.add_child(batang)
	_isi_batang(batang, keamanan)
	var l = Label.new()
	l.text = "%d%%   Waktu %s" % [keamanan, waktu_teks]
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	baris.add_child(l)
	return baris


# Satu kotak info dengan gaya yang sama seperti bilah atas di layar lain.
func _chip(induk: Control, lebar: int, gambar: Texture2D = null, gelap: bool = false) -> Label:
	var chip = PanelContainer.new()
	if gelap:
		chip.add_theme_stylebox_override("panel", _gaya(WARNA_SLOT, WARNA_TEPI_SLOT, 1, 8, 14, 7))
	else:
		chip.theme_type_variation = &"PanelChip"
	induk.add_child(chip)
	var isi = HBoxContainer.new()
	isi.alignment = BoxContainer.ALIGNMENT_CENTER
	isi.add_theme_constant_override("separation", 8)
	isi.custom_minimum_size = Vector2(lebar, 0)
	chip.add_child(isi)
	if gambar:
		var ikon_chip = TextureRect.new()
		ikon_chip.texture = gambar
		ikon_chip.custom_minimum_size = Vector2(24, 24)
		ikon_chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ikon_chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ikon_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		isi.add_child(ikon_chip)
	var l = Label.new()
	l.theme_type_variation = &"LabelScore"
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	isi.add_child(l)
	return l


func _tombol(teks: String, aksi: Callable) -> Button:
	var t = Button.new()
	t.text = teks
	t.theme_type_variation = &"ButtonOrange"
	t.focus_mode = Control.FOCUS_NONE
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	t.pressed.connect(aksi)
	return t


func _slider(kotak: VBoxContainer, judul: String, nilai: float) -> HSlider:
	var l = Label.new()
	l.text = judul
	kotak.add_child(l)
	var g = HSlider.new()
	g.custom_minimum_size = Vector2(380, 28)
	g.max_value = 100
	g.value = roundf(nilai * 100.0)
	g.focus_mode = Control.FOCUS_NONE
	g.value_changed.connect(_ubah_volume)
	kotak.add_child(g)
	return g


# Pengaturan volume. Membukanya TIDAK menghentikan game (waktu, alarm, dan maskot tetap jalan).
func _buat_layar_pengaturan():
	layar_pengaturan = ColorRect.new()
	layar_pengaturan.color = Color(0, 0, 0, 0.4)
	layar_pengaturan.visible = false
	add_child(layar_pengaturan)
	layar_pengaturan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tengah = CenterContainer.new()
	layar_pengaturan.add_child(tengah)
	tengah.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	panel.theme = load(Tema.PATH_TEMA_GELAP)    # latar gelap: teks tetap terang
	tengah.add_child(panel)
	var tepi = MarginContainer.new()
	for sisi in ["left", "top", "right", "bottom"]:
		tepi.add_theme_constant_override("margin_" + sisi, 24)
	panel.add_child(tepi)
	var kotak = VBoxContainer.new()
	kotak.add_theme_constant_override("separation", 14)
	tepi.add_child(kotak)

	var atas = HBoxContainer.new()
	kotak.add_child(atas)
	var judul = Label.new()
	judul.text = "PENGATURAN"
	judul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	judul.add_theme_font_size_override("font_size", 34)
	atas.add_child(judul)
	atas.add_child(_tombol("X", _atur_pengaturan.bind(false)))

	slider_musik = _slider(kotak, "Volume musik", Progres.volume_musik())
	slider_sfx = _slider(kotak, "Volume efek suara & alarm", Progres.volume_sfx())
	kotak.add_child(_tombol("← Kembali ke Pilih Level", _kembali))


# Layar pause: game berhenti (waktu, alarm, dan sirene) sampai pemain menekan Lanjutkan atau Esc.
func _buat_layar_pause():
	layar_pause = ColorRect.new()
	layar_pause.color = Color(0, 0, 0, 0.65)
	layar_pause.visible = false
	add_child(layar_pause)
	layar_pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tengah = CenterContainer.new()
	layar_pause.add_child(tengah)
	kotak_pause = tengah
	tengah.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	panel.theme = load(Tema.PATH_TEMA_GELAP)    # latar gelap: teks tetap terang
	tengah.add_child(panel)
	var tepi = MarginContainer.new()
	for sisi in ["left", "top", "right", "bottom"]:
		tepi.add_theme_constant_override("margin_" + sisi, 24)
	panel.add_child(tepi)
	var kotak = VBoxContainer.new()
	kotak.custom_minimum_size = Vector2(380, 0)
	kotak.add_theme_constant_override("separation", 14)
	tepi.add_child(kotak)

	var judul = Label.new()
	judul.text = "PAUSE"
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_font_size_override("font_size", 34)
	kotak.add_child(judul)
	var petunjuk = Label.new()
	petunjuk.text = "Game dijeda. Waktu dan alarm berhenti."
	petunjuk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kotak.add_child(petunjuk)
	kotak.add_child(_tombol("▶ Lanjutkan", _atur_pause.bind(false)))
	kotak.add_child(_tombol("Pengaturan", _atur_pengaturan.bind(true)))
	kotak.add_child(_tombol("← Kembali ke Pilih Level", _kembali))


# Bisa dibuka dari tombol roda gigi (game jalan) atau dari layar pause (game tetap berhenti).
func _atur_pengaturan(buka: bool):
	layar_pengaturan.visible = buka
	if layar_pause.visible:
		kotak_pause.visible = not buka
	if not buka:
		Progres.set_volume(slider_musik.value / 100.0, slider_sfx.value / 100.0)
		# Sirene mungkin sempat senyap karena volumenya 0 (saat pause, ia dinyalakan lagi ketika game dilanjutkan).
		if not get_tree().paused and not sirene.playing:
			_bunyikan_sirene()


func _atur_pause(jeda: bool):
	if jeda and (shift_berakhir or panel_kasus.visible or layar_pengaturan.visible):
		return
	layar_pause.visible = jeda
	get_tree().paused = jeda
	if not jeda and not sirene.playing:
		_bunyikan_sirene()


func _ubah_volume(_nilai):
	Progres.data["pengaturan"]["volume_musik"] = slider_musik.value / 100.0
	Progres.data["pengaturan"]["volume_sfx"] = slider_sfx.value / 100.0
	MusicPlayer.terapkan_volume()
	if Progres.sfx_db() <= -79.0:
		sirene.stop()
	else:
		sirene.volume_db = Progres.sfx_db() - 3.0
		if not get_tree().paused and not sirene.playing:
			_bunyikan_sirene()


func _kembali():
	Progres.set_volume(slider_musik.value / 100.0, slider_sfx.value / 100.0)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu/level_peta.tscn")


# Jangan tinggalkan musik dalam keadaan berhenti saat keluar dari peta.
func _exit_tree():
	MusicPlayer.stream_paused = false


# Samakan koordinat dunia dengan gambar peta yang ditampilkan di tengah layar.
func _atur_skala():
	var s = minf(size.x / UKURAN_PETA.x, size.y / UKURAN_PETA.y)
	dunia.scale = Vector2(s, s)
	dunia.position = (size - UKURAN_PETA * s) / 2.0


func _tekan(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0


func _boleh(p: Vector2) -> bool:
	for h in HALANGAN:
		if h.has_point(p):
			return false
	for l in LANTAI:
		if l.has_point(p):
			return true
	return false


func _process(delta):
	info.visible = info.text != ""
	# Selama sirene berbunyi, musik latar berhenti; setelahnya lanjut lagi.
	MusicPlayer.stream_paused = ruang_alarm >= 0 and not get_tree().paused and Progres.sfx_db() > -79.0
	if get_tree().paused:
		return
	if not sisa_kasus.is_empty():
		waktu_main += delta
	label_waktu.text = "%02d:%02d" % [int(waktu_main) / 60, int(waktu_main) % 60]
	_perbarui_alarm(delta)
	_perbarui_latihan()
	var gerak = Vector2(
		_tekan(KEY_RIGHT, KEY_D) - _tekan(KEY_LEFT, KEY_A),
		_tekan(KEY_DOWN, KEY_S) - _tekan(KEY_UP, KEY_W))
	if gerak == Vector2.ZERO:
		waktu = 0.0
		_gambar_maskot(BINGKAI_DIAM)
		return
	if gerak.x != 0:
		arah = Arah.KIRI if gerak.x < 0 else Arah.KANAN
	else:
		arah = Arah.ATAS if gerak.y < 0 else Arah.BAWAH
	var langkah = gerak.normalized() * KECEPATAN * minf(delta, 0.05)
	var sebelum = posisi
	# Sumbu diperiksa terpisah supaya maskot bisa meluncur di sepanjang dinding.
	if _boleh(posisi + Vector2(langkah.x, 0)):
		posisi.x += langkah.x
	if _boleh(posisi + Vector2(0, langkah.y)):
		posisi.y += langkah.y
	# Terhalang dinding: tidak berpindah, jadi berdiri diam.
	if posisi == sebelum:
		waktu = 0.0
		_gambar_maskot(BINGKAI_DIAM)
		return
	waktu += delta
	_gambar_maskot(int(waktu / LAMA_LANGKAH) % 4)


func _gambar_maskot(bingkai: int):
	maskot.region_rect = Rect2(Vector2(arah, bingkai) * BINGKAI, BINGKAI)
	maskot.position = posisi - TITIK_KAKI * SKALA
	# Badan sedikit naik saat kaki berpapasan.
	if waktu > 0.0 and bingkai % 2 == 1:
		maskot.position.y -= 4.0


func _gambar_tombol(nama: String, isi := 10) -> StyleBoxTexture:
	var g = StyleBoxTexture.new()
	g.texture = load("res://assets/ui/btn_%s.png" % nama)
	g.texture_margin_left = 30
	g.texture_margin_top = 27
	g.texture_margin_right = 30
	g.texture_margin_bottom = 29
	g.set_content_margin_all(isi)
	return g
