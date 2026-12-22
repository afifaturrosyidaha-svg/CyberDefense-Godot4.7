extends Control
# Layar "Streak": muncul setelah level lulus kalau streak harian baru bertambah (lihat Global.finish_role_level).
# Isinya: kalender berapi, hari ke-N, pesan, tujuh hari pekan ini (hari yang tercapai diberi centang hijau), dan
# badge streak berikutnya beserta bilah progresnya. Tombol Lanjut menuju badge baru (kalau ada) atau layar hasil.
# Seluruh UI dibangun lewat kode; teks di data/teks_ui.json (grup "streak_diraih" dan "streak"), data dari Progres.

const TeksUI = preload("res://global/teks_ui.gd")
const Warna = preload("res://global/warna.gd")
const Badge = preload("res://global/badge.gd")
const API_NYALA = preload("res://assets/images/streak/api_nyala.png")
const API_MATI = preload("res://assets/images/streak/api_mati.png")
const KALENDER = preload("res://assets/images/streak/kalender_streak.png")

const BULAN = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]
const WARNA_PIL = Color("5CC98A")

@onready var kotak: VBoxContainer = %Kotak

var _kalender: TextureRect


func _ready():
	var t = TeksUI.data()["streak_diraih"]
	var hari_ke = maxi(Progres.streak_sekarang(), 1)

	_kalender = TextureRect.new()
	_kalender.texture = KALENDER
	_kalender.custom_minimum_size = Vector2(150, 150)
	_kalender.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_kalender.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_kalender.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	kotak.add_child(_kalender)

	kotak.add_child(_pil(t["pil"] % [hari_ke, _tanggal_hari_ini()]))

	var eyebrow = Label.new()
	eyebrow.theme_type_variation = &"LabelEyebrow"
	eyebrow.text = t["eyebrow_mulai"] if hari_ke == 1 else t["eyebrow_lanjut"]
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kotak.add_child(eyebrow)

	var judul = Label.new()
	judul.theme_type_variation = &"LabelHeadline"
	judul.text = t["judul_mulai"] if hari_ke == 1 else t["judul_lanjut"] % hari_ke
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kotak.add_child(judul)

	var info = Label.new()
	info.theme_type_variation = &"LabelMuted"
	info.text = t["info"] % Progres.target_harian()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(640, 0)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kotak.add_child(info)

	var kartu = PanelContainer.new()
	kartu.theme_type_variation = &"PanelAlt"
	kartu.custom_minimum_size = Vector2(640, 0)
	var isi = VBoxContainer.new()
	isi.add_theme_constant_override("separation", 14)
	kartu.add_child(isi)
	isi.add_child(_pekan())
	var berikut = _badge_berikutnya(t)
	if berikut != null:
		isi.add_child(HSeparator.new())
		isi.add_child(berikut)
	kotak.add_child(kartu)

	var lanjut = Button.new()
	lanjut.theme_type_variation = &"ButtonOrange"
	lanjut.text = t["tombol"]
	lanjut.custom_minimum_size = Vector2(160, 52)
	lanjut.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lanjut.pressed.connect(_lanjut)
	kotak.add_child(lanjut)
	lanjut.grab_focus()

	_animasi_masuk()


func _pil(teks: String) -> PanelContainer:
	var pil = PanelContainer.new()
	pil.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var gaya = StyleBoxFlat.new()
	gaya.bg_color = Color(WARNA_PIL.r, WARNA_PIL.g, WARNA_PIL.b, 0.14)
	gaya.border_color = Color(WARNA_PIL.r, WARNA_PIL.g, WARNA_PIL.b, 0.5)
	gaya.set_border_width_all(1)
	gaya.set_corner_radius_all(22)
	gaya.content_margin_left = 20
	gaya.content_margin_right = 20
	gaya.content_margin_top = 8
	gaya.content_margin_bottom = 8
	pil.add_theme_stylebox_override("panel", gaya)
	var l = Label.new()
	l.text = teks
	l.add_theme_color_override("font_color", Tema.konversi_teks(WARNA_PIL))
	pil.add_child(l)
	return pil


# "29 Nov 2026"
func _tanggal_hari_ini() -> String:
	var d = Time.get_date_dict_from_system()
	return "%d %s %d" % [int(d["day"]), BULAN[clampi(int(d["month"]), 1, 12) - 1], int(d["year"])]


# Tujuh hari pekan ini (Sen sampai Min). Hari yang targetnya tercapai: api menyala + centang hijau.
func _pekan() -> HBoxContainer:
	var nama_hari = TeksUI.data()["streak"]["hari"]
	var baris = HBoxContainer.new()
	baris.alignment = BoxContainer.ALIGNMENT_CENTER
	baris.add_theme_constant_override("separation", 22)
	var hari_ini = Progres.nomor_hari()
	var urutan = (int(Time.get_date_dict_from_system()["weekday"]) + 6) % 7    # 0 = Senin
	for i in 7:
		baris.add_child(_kolom_hari(nama_hari[i], hari_ini - urutan + i, i == urutan))
	return baris


func _kolom_hari(nama: String, nomor_hari: int, hari_ini: bool) -> VBoxContainer:
	var tercapai = Progres.hari_tercapai(nomor_hari)
	var oranye = Warna.warna("oranye")
	var kolom = VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 6)

	var wadah = Control.new()
	wadah.custom_minimum_size = Vector2(64, 64)
	var cincin = PanelContainer.new()
	cincin.set_anchors_preset(Control.PRESET_FULL_RECT)
	var gaya = StyleBoxFlat.new()
	gaya.bg_color = Color(oranye.r, oranye.g, oranye.b, 0.12) if tercapai else Color(0, 0, 0, 0)
	gaya.set_corner_radius_all(32)
	gaya.set_border_width_all(3 if hari_ini else 2)
	gaya.border_color = oranye if (hari_ini or tercapai) else Tema.putih(0.18)
	gaya.set_content_margin_all(8)
	cincin.add_theme_stylebox_override("panel", gaya)
	var api = TextureRect.new()
	api.texture = API_NYALA if tercapai else API_MATI
	api.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	api.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	api.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cincin.add_child(api)
	wadah.add_child(cincin)

	if tercapai:
		var centang = PanelContainer.new()
		centang.position = Vector2(42, 42)
		centang.custom_minimum_size = Vector2(22, 22)
		var gc = StyleBoxFlat.new()
		gc.bg_color = Warna.warna("hijau")
		gc.set_corner_radius_all(11)
		gc.border_color = Color.WHITE
		gc.set_border_width_all(2)
		gc.set_content_margin_all(0)
		centang.add_theme_stylebox_override("panel", gc)
		var tanda = Label.new()
		tanda.text = "✓"
		tanda.add_theme_font_size_override("font_size", 13)
		tanda.add_theme_color_override("font_color", Color.WHITE)
		tanda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tanda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		centang.add_child(tanda)
		wadah.add_child(centang)
	kolom.add_child(wadah)

	var label = Label.new()
	label.text = nama
	label.theme_type_variation = &"LabelSmall"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if hari_ini:
		label.add_theme_color_override("font_color", oranye)
	kolom.add_child(label)
	return kolom


# Badge streak pertama yang belum terbuka (null kalau semuanya sudah terbuka).
func _badge_berikutnya(t: Dictionary):
	for bg in Badge.bagian("streak"):
		for b in bg.get("badge", []):
			var st = Badge.status(b)
			if st["terbuka"]:
				continue
			return _kartu_badge(b, st, t)
	return null


func _kartu_badge(b: Dictionary, st: Dictionary, t: Dictionary) -> VBoxContainer:
	var kolom = VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 8)
	var judul = Label.new()
	judul.theme_type_variation = &"LabelEyebrow"
	judul.text = t["badge_berikutnya"]
	kolom.add_child(judul)

	var baris = HBoxContainer.new()
	baris.add_theme_constant_override("separation", 16)
	var jalur = str(b.get("gambar", ""))
	var gambar = TextureRect.new()
	gambar.custom_minimum_size = Vector2(72, 72)
	gambar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gambar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gambar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if jalur != "" and ResourceLoader.exists(jalur):
		gambar.texture = load(jalur)
	baris.add_child(gambar)

	var teks = VBoxContainer.new()
	teks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	teks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	teks.add_theme_constant_override("separation", 6)
	var atas = HBoxContainer.new()
	var nama = Label.new()
	nama.theme_type_variation = &"LabelName"
	nama.text = str(b.get("nama", ""))
	nama.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atas.add_child(nama)
	var hitung = Label.new()
	hitung.theme_type_variation = &"LabelName"
	hitung.text = "%d / %d" % [int(st["nilai"]), int(st["target"])]
	atas.add_child(hitung)
	teks.add_child(atas)
	var bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.max_value = float(st["target"])
	bar.value = float(st["nilai"])
	teks.add_child(bar)
	var sisa = Label.new()
	sisa.theme_type_variation = &"LabelMuted"
	sisa.text = t["sisa"] % maxi(int(st["target"]) - int(st["nilai"]), 0)
	teks.add_child(sisa)
	baris.add_child(teks)
	kolom.add_child(baris)
	return kolom


# Kalender muncul membesar sambil memudar masuk.
func _animasi_masuk():
	await get_tree().process_frame
	_kalender.pivot_offset = _kalender.size / 2.0
	_kalender.scale = Vector2(0.6, 0.6)
	_kalender.modulate.a = 0.0
	var tw = create_tween().set_parallel(true)
	tw.tween_property(_kalender, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_kalender, "modulate:a", 1.0, 0.25)


func _lanjut():
	get_tree().change_scene_to_file(Global.scene_setelah_streak())
