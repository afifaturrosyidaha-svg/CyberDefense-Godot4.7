extends Control
# Toko: pemain membeli avatar Kak Haechan (badan penuh) dengan koin, lalu memakainya.
# Kiri: pratinjau avatar yang dipilih (avatar yang belum dibeli bisa dilihat dulu).
# Kanan: tab koleksi, daftar avatar (kartu), detail avatar terpilih, dan tombol Beli / Pakai.
# Data avatar dan harganya: data/avatar.json (lihat global/avatar.gd). Koin dan avatar yang dimiliki: autoload Progres.
# Avatar yang sudah dibeli otomatis muncul juga di Dressing Room.
# Tata letak dasar ada di toko.tscn; kartu dan tab dibuat dari kode karena jumlahnya mengikuti avatar.json.

const TeksUI = preload("res://global/teks_ui.gd")
const Avatar = preload("res://global/avatar.gd")
const Warna = preload("res://global/warna.gd")
const PopupGame = preload("res://scenes/ui/popup_game.gd")
const POPUP_SCENE = preload("res://scenes/ui/popup_game.tscn")

const Siluet = preload("res://scenes/ui/avatar_siluet.gd")

const IKON_KOIN = preload("res://assets/images/icon_koin.svg")

const KOLOM = 4

@onready var preview = %Preview
@onready var label_pratinjau: Label = %LabelPratinjau
@onready var tab_baris: HBoxContainer = %TabBaris
@onready var grid: GridContainer = %Grid
@onready var detail_nama: Label = %DetailNama
@onready var detail_deskripsi: Label = %DetailDeskripsi
@onready var status: RichTextLabel = %Status
@onready var tombol_aksi: Button = %TombolAksi

var _popup = null
var _filter = "semua"    # "semua" atau id koleksi
var _terpilih = ""       # id avatar yang sedang dipilih ("" = belum ada)
var _teks: Dictionary = {}


func _ready():
	_teks = TeksUI.data()["toko"]
	grid.columns = KOLOM
	preview.normalisasi = true   # tinggi karakter sama dengan Kak Haechan di menu utama
	_popup = POPUP_SCENE.instantiate()
	add_child(_popup)
	_buat_tab()
	_perbarui()
	%Kembali.grab_focus()


# Avatar yang dijual (harga lebih dari 0), sesuai tab yang aktif.
func _dijual() -> Array:
	var hasil = []
	for a in Avatar.semua():
		if Avatar.harga(a) <= 0:
			continue
		if _filter != "semua" and str(a.get("koleksi", "")) != _filter:
			continue
		hasil.append(a)
	return hasil


# ---------------------------------------------------------------- tampilan

func _buat_tab() -> void:
	for c in tab_baris.get_children():
		c.queue_free()
	var daftar_tab = [{"id": "semua", "nama": str(_teks["tab_semua"])}]
	for k in Avatar.koleksi_daftar():
		daftar_tab.append(k)
	for t in daftar_tab:
		var b = Button.new()
		b.text = t["nama"]
		b.custom_minimum_size = Vector2(0, 44)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_pilih_tab.bind(t["id"]))
		b.name = "Tab_" + str(t["id"])
		tab_baris.add_child(b)


func _pilih_tab(id) -> void:
	_filter = str(id)
	_perbarui()


func _perbarui() -> void:
	_perbarui_tab()
	_isi_grid()
	_perbarui_detail()
	_perbarui_preview()


func _perbarui_tab() -> void:
	for b in tab_baris.get_children():
		var aktif = b.name == "Tab_" + _filter
		b.theme_type_variation = &"ButtonOrange" if aktif else &"ButtonGhost"


func _isi_grid() -> void:
	# Grid dibangun ulang tiap ada perubahan; simpan posisi gulir dan fokus supaya tidak lompat ke atas.
	var gulir = grid.get_parent() as ScrollContainer
	var posisi = gulir.scroll_vertical if gulir != null else 0
	var punya_fokus = false
	var pemilik = get_viewport().gui_get_focus_owner()
	if pemilik != null and grid.is_ancestor_of(pemilik):
		punya_fokus = true
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	for a in _dijual():
		grid.add_child(_buat_kartu(a))
	if punya_fokus and _terpilih != "":
		var kartu = grid.get_node_or_null("Kartu_" + _terpilih)
		if kartu != null:
			kartu.grab_focus()
	if gulir != null:
		await get_tree().process_frame
		gulir.scroll_vertical = posisi


func _buat_kartu(a: Dictionary) -> Button:
	var id = str(a["id"])
	var b = Button.new()
	b.name = "Kartu_" + id
	b.custom_minimum_size = Vector2(190, 330)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.theme_type_variation = &"ButtonOrange" if id == _terpilih else &"ButtonGhost"
	b.pressed.connect(_pilih_avatar.bind(id))

	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for sisi in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + sisi, 10)
	b.add_child(margin)

	var kotak = VBoxContainer.new()
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_theme_constant_override("separation", 4)
	margin.add_child(kotak)

	var gambar = Siluet.new()
	gambar.normalisasi = true   # semua kartu: tinggi karakter sama
	gambar.texture = Avatar.tekstur(a, "badan", "netral")
	gambar.custom_minimum_size = Vector2(0, 200)
	gambar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gambar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_child(gambar)

	var nama = Label.new()
	nama.text = str(a.get("nama", id))
	nama.theme_type_variation = &"LabelName"
	nama.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nama.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_child(nama)

	var info = Label.new()
	info.theme_type_variation = &"LabelSmall"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _dipakai(id):
		info.text = str(_teks["dipakai"])
		info.add_theme_color_override("font_color", Warna.warna("hijau"))
	elif Progres.punya_item(id):
		info.text = str(_teks["milik"])
		info.add_theme_color_override("font_color", Warna.warna("ip"))
	else:
		info.text = str(_teks["harga"]) % Avatar.harga(a)
		info.add_theme_color_override("font_color", Warna.warna("oranye"))
		# harga: gambar koin di samping tulisan "N koin"
		var baris = HBoxContainer.new()
		baris.alignment = BoxContainer.ALIGNMENT_CENTER
		baris.add_theme_constant_override("separation", 6)
		baris.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ikon = TextureRect.new()
		ikon.texture = IKON_KOIN
		ikon.custom_minimum_size = Vector2(18, 18)
		ikon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ikon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ikon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		baris.add_child(ikon)
		baris.add_child(info)
		kotak.add_child(baris)
		return b
	kotak.add_child(info)
	return b


func _perbarui_detail() -> void:
	var a = Avatar.cari(_terpilih)
	if a.is_empty():
		detail_nama.text = ""
		detail_deskripsi.text = str(_teks["belum_pilih"])
		tombol_aksi.visible = false
		return
	var id = str(a["id"])
	var koleksi = Avatar.nama_koleksi(a.get("koleksi", ""))
	detail_nama.text = str(a.get("nama", id)) + ("   |   " + koleksi if koleksi != "" else "")
	detail_deskripsi.text = str(a.get("deskripsi", ""))
	tombol_aksi.visible = true
	if _dipakai(id):
		tombol_aksi.text = str(_teks["tombol_dipakai"])
		tombol_aksi.icon = null
		tombol_aksi.theme_type_variation = &"ButtonGhost"
		tombol_aksi.disabled = true
	elif Progres.punya_item(id):
		tombol_aksi.text = str(_teks["tombol_pakai"])
		tombol_aksi.icon = null
		tombol_aksi.theme_type_variation = &"ButtonOrange"
		tombol_aksi.disabled = false
	else:
		tombol_aksi.text = str(_teks["tombol_beli"]) % Avatar.harga(a)
		tombol_aksi.icon = IKON_KOIN
		tombol_aksi.add_theme_constant_override("icon_max_width", 26)
		tombol_aksi.theme_type_variation = &"ButtonOrange"
		tombol_aksi.disabled = false


# Pratinjau = avatar yang dipilih; kalau belum memilih, avatar yang sedang dipakai.
func _perbarui_preview() -> void:
	var a = Avatar.cari(_terpilih)
	var melihat = not a.is_empty()
	if not melihat:
		a = Avatar.dipilih()
	preview.texture = Avatar.tekstur(a, "badan", "netral")
	var belum_dibeli = melihat and not Progres.punya_item(str(a["id"]))
	label_pratinjau.text = str(_teks["pratinjau"]) if belum_dibeli else str(_teks["pratinjau_kosong"])


func _dipakai(id) -> bool:
	return str(Avatar.dipilih()["id"]) == str(id)


# ---------------------------------------------------------------- aksi

func _pilih_avatar(id) -> void:
	_terpilih = str(id)
	status.text = ""
	_perbarui()


func _on_aksi_pressed() -> void:
	var a = Avatar.cari(_terpilih)
	if a.is_empty():
		return
	var id = str(a["id"])
	var nama = str(a.get("nama", id))
	if _dipakai(id):
		return
	if Progres.punya_item(id):
		Progres.set_avatar(id)
		status.text = str(_teks["status_pakai"]) % nama
	else:
		var harga = Avatar.harga(a)
		if Progres.koin() < harga:
			var pesan = _teks["kurang"].duplicate()
			pesan["isi"] = str(pesan["isi"]) % [nama, harga, Progres.koin()]
			_popup.atur(PopupGame.Gaya.PERINGATAN, pesan)
			_popup.tampilkan()
			return
		if Progres.beli_item(id, harga):
			status.text = str(_teks["status_beli"]) % [nama, Progres.koin()]
			Sfx.main("beli", 0.08)   # setelah bunyi klik tombol Beli
		else:
			status.text = str(_teks["status_gagal"])
	_perbarui()
	tombol_aksi.grab_focus()


func _kembali() -> void:
	get_tree().change_scene_to_file(Global.MAIN_MENU_SCENE)
