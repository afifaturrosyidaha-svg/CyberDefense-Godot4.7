extends Control
# Tutorial Peta Kantor: halaman demi halaman yang menjelaskan cara bermain.
# Semua teks ada di data/teks_ui.json (kunci "tutorial_peta"). Angka (waktu, hukuman, koin) diambil dari
# level_peta_data.gd dan peta_kantor.gd lalu disisipkan ke penanda {nama} di teks, jadi tutorial ini ikut
# berubah kalau aturan permainan diubah.
#
# Kontrol: tombol Lanjut / Sebelumnya, atau panah kiri/kanan di keyboard. Esc kembali ke Pilih peran.

const TeksUI = preload("res://global/teks_ui.gd")
const Data = preload("res://scenes/menu/level_peta_data.gd")
const PetaKantor = preload("res://scenes/menu/peta_kantor.gd")
const IKON = preload("res://assets/images/role_peta.svg")

const BOX_PATH = "WindowFrame/Margin/Layout/Window/WindowBox/Content"
const SCENE_MAIN = "res://scenes/menu/level_peta.tscn"
const SCENE_PETA = "res://scenes/menu/peta_kantor.tscn"
const SCENE_KEMBALI = "res://scenes/menu/role_select.tscn"

const WARNA_AKTIF = Color("#f97316")
const WARNA_PUDAR = Color(0.42, 0.44, 0.5)

var teks = {}
var halaman = []
var indeks = 0

var label_langkah: Label
var label_judul: Label
var label_isi: Label
var tombol_sebelum: Button
var tombol_lanjut: Button
var tombol_langsung: Button
var titik: HBoxContainer


func _ready():
	teks = TeksUI.data()["tutorial_peta"]
	halaman = _susun_halaman()
	_buat_tampilan()
	_tampilkan()


func _susun_halaman() -> Array:
	var ruangan = PackedStringArray()
	for r in PetaKantor.RUANGAN:
		ruangan.append("•  " + str(r["nama"]))
	var akhir = Data.JUMLAH
	var isian = {
		"jumlah_level": akhir,
		"batas_awal": _angka(Data.batas_detik(1)),
		"batas_akhir": _angka(Data.batas_detik(akhir)),
		"jeda_min_awal": _angka(Data.jeda_min(1)),
		"jeda_maks_awal": _angka(Data.jeda_maks(1)),
		"jeda_min_akhir": _angka(Data.jeda_min(akhir)),
		"jeda_maks_akhir": _angka(Data.jeda_maks(akhir)),
		"daftar_ruangan": "\n".join(ruangan),
		"salah_awal": Data.hukum_salah(1),
		"salah_akhir": Data.hukum_salah(akhir),
		"telat_awal": Data.hukum_telat(1),
		"telat_akhir": Data.hukum_telat(akhir),
		"bonus_aman": PetaKantor.BONUS_AMAN,
		"koin_kasus": PetaKantor.KOIN_KASUS,
		"koin_sekali": PetaKantor.KOIN_SEKALI_COBA,
		"koin_bintang": PetaKantor.KOIN_PER_BINTANG,
	}
	var hasil = []
	for h in teks["halaman"]:
		hasil.append({"judul": str(h["judul"]), "isi": str(h["isi"]).format(isian)})
	return hasil


# 8.5 tetap 8.5, tetapi 3.0 ditulis 3.
func _angka(nilai: float) -> String:
	if is_equal_approx(nilai, roundf(nilai)):
		return str(int(roundf(nilai)))
	return str(nilai)


func _buat_tampilan():
	var induk = get_node(BOX_PATH)
	var tepi = MarginContainer.new()
	tepi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tepi.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for sisi in ["left", "right"]:
		tepi.add_theme_constant_override("margin_" + sisi, 34)
	for sisi in ["top", "bottom"]:
		tepi.add_theme_constant_override("margin_" + sisi, 10)
	induk.add_child(tepi)

	var kotak = VBoxContainer.new()
	kotak.add_theme_constant_override("separation", 12)
	tepi.add_child(kotak)

	# Judul besar, sama seperti layar Pilih peran.
	var judul_besar = RichTextLabel.new()
	judul_besar.theme_type_variation = &"RichHero"
	judul_besar.bbcode_enabled = true
	judul_besar.fit_content = true
	judul_besar.scroll_active = false
	for jenis in ["normal", "bold", "italics", "bold_italics", "mono"]:
		judul_besar.add_theme_font_size_override(jenis + "_font_size", 30)
	judul_besar.text = "[i][color=#f97316]%s[/color][/i]" % teks["headline"]
	kotak.add_child(judul_besar)

	# Kartu isi: gaya yang sama dengan kartu peran.
	var gaya = StyleBoxFlat.new()
	gaya.content_margin_left = 28
	gaya.content_margin_right = 28
	gaya.content_margin_top = 22
	gaya.content_margin_bottom = 22
	gaya.bg_color = Color(0.1020, 0.1020, 0.1020, 1)
	gaya.set_border_width_all(1)
	gaya.border_color = Color(0.4196, 0.2314, 0.1098, 1)
	gaya.set_corner_radius_all(14)
	var kartu = PanelContainer.new()
	kartu.theme_type_variation = &"PanelLevel"
	kartu.add_theme_stylebox_override("panel", gaya)
	kartu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kotak.add_child(kartu)

	var isi = VBoxContainer.new()
	isi.add_theme_constant_override("separation", 22)
	isi.alignment = BoxContainer.ALIGNMENT_CENTER
	isi.custom_minimum_size = Vector2(1200, 0)
	isi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	kartu.add_child(isi)

	var atas = HBoxContainer.new()
	atas.add_theme_constant_override("separation", 16)
	isi.add_child(atas)
	var ikon = TextureRect.new()
	ikon.texture = IKON
	ikon.custom_minimum_size = Vector2(56, 56)
	ikon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ikon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	atas.add_child(ikon)
	label_langkah = Label.new()
	label_langkah.theme_type_variation = &"LabelCardDesc"
	label_langkah.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	atas.add_child(label_langkah)

	label_judul = Label.new()
	label_judul.theme_type_variation = &"LabelRule"
	label_judul.add_theme_font_size_override("font_size", 42)
	label_judul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	isi.add_child(label_judul)

	label_isi = Label.new()
	label_isi.theme_type_variation = &"LabelCardDesc"
	label_isi.add_theme_font_size_override("font_size", 27)
	label_isi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	isi.add_child(label_isi)

	# Baris bawah: kembali, indikator halaman, Sebelumnya, Lanjut.
	var bawah = HBoxContainer.new()
	bawah.add_theme_constant_override("separation", 8)
	kotak.add_child(bawah)

	var kembali = _tombol(str(teks["tombol_kembali"]), &"ButtonGhost", func(): get_tree().change_scene_to_file(SCENE_KEMBALI))
	bawah.add_child(kembali)

	var pengisi_kiri = Control.new()
	pengisi_kiri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bawah.add_child(pengisi_kiri)

	titik = HBoxContainer.new()
	titik.add_theme_constant_override("separation", 6)
	titik.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in halaman.size():
		var t = Label.new()
		t.text = "●"
		titik.add_child(t)
	bawah.add_child(titik)

	var pengisi_kanan = Control.new()
	pengisi_kanan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bawah.add_child(pengisi_kanan)

	tombol_langsung = _tombol(str(teks["tombol_langsung"]), &"ButtonGhost", _langsung)
	bawah.add_child(tombol_langsung)
	tombol_sebelum = _tombol(str(teks["tombol_sebelumnya"]), &"ButtonGhost", _sebelumnya)
	bawah.add_child(tombol_sebelum)
	tombol_lanjut = _tombol(str(teks["tombol_lanjut"]), &"ButtonOrange", _lanjut)
	tombol_lanjut.custom_minimum_size = Vector2(190, 44)
	bawah.add_child(tombol_lanjut)


func _tombol(teks: String, variasi: StringName, aksi: Callable) -> Button:
	var t = Button.new()
	t.text = teks
	t.theme_type_variation = variasi
	t.custom_minimum_size = Vector2(0, 44)
	t.focus_mode = Control.FOCUS_NONE
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	t.pressed.connect(aksi)
	return t


func _tampilkan():
	var h = halaman[indeks]
	label_langkah.text = str(teks["langkah"]) % [indeks + 1, halaman.size()]
	label_judul.text = h["judul"]
	label_isi.text = h["isi"]
	tombol_sebelum.disabled = indeks == 0
	tombol_langsung.visible = indeks == halaman.size() - 1
	tombol_lanjut.text = str(teks["tombol_mulai"] if indeks == halaman.size() - 1 else teks["tombol_lanjut"])
	for i in titik.get_child_count():
		titik.get_child(i).add_theme_color_override("font_color", WARNA_AKTIF if i == indeks else WARNA_PUDAR)


func _sebelumnya():
	if indeks > 0:
		indeks -= 1
		_tampilkan()


func _lanjut():
	if indeks >= halaman.size() - 1:
		# Langkah terakhir: buka Peta Kantor sebagai latihan terpandu.
		Data.level = 1
		Data.latihan = true
		get_tree().change_scene_to_file(SCENE_PETA)
		return
	indeks += 1
	_tampilkan()


func _langsung():
	Data.latihan = false
	get_tree().change_scene_to_file(SCENE_MAIN)


func _unhandled_input(event):
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_LEFT:
		get_viewport().set_input_as_handled()
		_sebelumnya()
	elif event.keycode == KEY_RIGHT:
		get_viewport().set_input_as_handled()
		_lanjut()
