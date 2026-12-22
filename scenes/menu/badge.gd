extends Control
# Layar Badge: tiga kategori (Badge Streak, Kelulusan Peran, Perjalanan Belajar) dalam bentuk tab.
# Kategori yang punya "grup" di data/teks_ui.json menampilkan badge dari data/badge.json (dikelompokkan per bagian,
# lengkap dengan gambar dan progres); kategori lain masih berisi slot kosong "Belum terbuka".
# Tab dan tombol didefinisikan di badge.tscn; kartu badge ada di badge_slot.tscn.

const TeksUI = preload("res://global/teks_ui.gd")
const Badge = preload("res://global/badge.gd")
const SlotScene = preload("res://scenes/menu/badge_slot.tscn")
const KOLOM = 4

@onready var judul: RichTextLabel = %Judul
@onready var tab_row: HBoxContainer = %TabRow
@onready var kategori_judul: Label = %KategoriJudul
@onready var kategori_deskripsi: Label = %KategoriDeskripsi
@onready var bagian: VBoxContainer = %Bagian
@onready var kembali: Button = %Kembali

var teks = {}
var tab_aktif = -1


func _ready():
	teks = TeksUI.data()["badge"]
	judul.text = teks["judul"]
	kembali.text = teks["kembali"]
	var daftar = teks["kategori"]
	for i in tab_row.get_child_count():
		var tombol: Button = tab_row.get_child(i)
		tombol.text = daftar[i]["tab"]
		tombol.pressed.connect(_pilih.bind(i))
	kembali.pressed.connect(_kembali)
	_pilih(0)
	tab_row.get_child(0).grab_focus()


func _pilih(indeks: int):
	if indeks == tab_aktif:
		return
	tab_aktif = indeks
	for i in tab_row.get_child_count():
		var tombol: Button = tab_row.get_child(i)
		tombol.theme_type_variation = &"ButtonOrange" if i == indeks else &"ButtonGhost"
	var k = teks["kategori"][indeks]
	kategori_judul.text = k["judul"]
	kategori_deskripsi.text = k["deskripsi"]
	for anak in bagian.get_children():
		bagian.remove_child(anak)
		anak.queue_free()

	var daftar_bagian = Badge.bagian(str(k.get("grup", "")))
	if daftar_bagian.is_empty():
		var grid = _buat_grid()
		bagian.add_child(grid)
		for n in int(k["slot"]):
			var slot = SlotScene.instantiate()
			grid.add_child(slot)
			slot.atur_kosong(teks["kosong"])
		return
	# Judul bagian hanya ditampilkan kalau satu kategori punya lebih dari satu bagian (kalau cuma satu, sudah ada judul kategori).
	for bg in daftar_bagian:
		_tambah_bagian(bg, daftar_bagian.size() > 1)


# Satu bagian: (judul + jumlah diraih + deskripsi, bila tampil_kepala) lalu grid kartu badge.
func _tambah_bagian(bg: Dictionary, tampil_kepala: bool):
	var daftar = bg.get("badge", [])
	var status = []
	var diraih = 0
	for b in daftar:
		var st = Badge.status(b)
		status.append(st)
		if st["terbuka"]:
			diraih += 1

	if tampil_kepala:
		var kepala = VBoxContainer.new()
		kepala.add_theme_constant_override("separation", 2)
		var l_judul = Label.new()
		l_judul.theme_type_variation = &"LabelName"
		l_judul.text = "%s  ·  %s" % [bg.get("judul", ""), teks["bagian_hitung"] % [diraih, daftar.size()]]
		kepala.add_child(l_judul)
		var l_desk = Label.new()
		l_desk.theme_type_variation = &"LabelMuted"
		l_desk.text = str(bg.get("deskripsi", ""))
		kepala.add_child(l_desk)
		bagian.add_child(kepala)

	var grid = _buat_grid()
	bagian.add_child(grid)
	for i in range(daftar.size()):
		var slot = SlotScene.instantiate()
		grid.add_child(slot)
		slot.atur_badge(daftar[i], status[i], teks)


func _buat_grid() -> GridContainer:
	var grid = GridContainer.new()
	grid.columns = KOLOM
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	return grid


func _kembali():
	get_tree().change_scene_to_file(Global.MAIN_MENU_SCENE)
