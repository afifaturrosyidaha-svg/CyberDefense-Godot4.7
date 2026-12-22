extends Control
# Layar "Badge diraih": muncul setelah level lulus kalau ada badge yang baru terbuka (lihat Global.finish_role_level).
# Badge ditampilkan satu per satu; tombol Lanjut menuju badge berikutnya, lalu ke layar hasil level.
# Teks ada di data/teks_ui.json (grup "badge_diraih"), data badge di data/badge.json (global/badge.gd).

const TeksUI = preload("res://global/teks_ui.gd")
const Badge = preload("res://global/badge.gd")

const BULAN = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]
const WARNA_KONFETI = [Color("f5c518"), Color("e879f9"), Color("22d3ee"), Color("8b5cf6"), Color("f97316")]
# posisi konfeti pada panggung 640x260: [x, y, indeks warna, ukuran]
const KONFETI = [[92, 52, 0, 14], [540, 30, 1, 12], [44, 188, 3, 12], [592, 122, 2, 14],
	[118, 236, 4, 12], [520, 226, 0, 12], [60, 112, 2, 10], [572, 190, 3, 10]]
const WARNA_PIL = Color("5CC98A")

@onready var panggung: Control = %Panggung
@onready var gambar: TextureRect = %Gambar
@onready var konfeti: Control = %Konfeti
@onready var pil: PanelContainer = %Pil
@onready var pil_teks: Label = %PilTeks
@onready var kategori: Label = %Kategori
@onready var judul: Label = %Judul
@onready var deskripsi: Label = %Deskripsi
@onready var ket_a: Label = %KetA
@onready var nilai_a: Label = %NilaiA
@onready var ket_b: Label = %KetB
@onready var nilai_b: Label = %NilaiB
@onready var lanjut: Button = %Lanjut

var teks = {}
var daftar = []
var indeks = 0


func _ready():
	teks = TeksUI.data()["badge_diraih"]
	daftar = Global.last_badge_baru
	if daftar.is_empty():
		_ke_hasil.call_deferred()
		return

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
	pil_teks.add_theme_color_override("font_color", Tema.konversi_teks(WARNA_PIL))
	for nilai in [nilai_a, nilai_b]:
		nilai.add_theme_font_size_override("font_size", 24)

	lanjut.text = teks["tombol"]
	lanjut.pressed.connect(_lanjut)
	_buat_konfeti()
	_tampil(0)
	lanjut.grab_focus()


func _tampil(i: int):
	indeks = i
	var b: Dictionary = daftar[i]
	var tekstur = null
	var jalur = str(b.get("gambar", ""))
	if jalur != "" and ResourceLoader.exists(jalur):
		tekstur = load(jalur)
	gambar.texture = tekstur
	pil_teks.text = teks["pil"] % _format_tanggal(Progres.badge_tanggal(str(b.get("id", ""))))
	judul.text = str(b.get("nama", ""))
	deskripsi.text = str(b.get("deskripsi", ""))
	if str(b.get("grup_id", "")) == "peran":
		# Badge kelulusan peran: kartunya level yang selesai di peran itu dan jalur kelulusannya.
		var st = Badge.status(b)
		kategori.text = teks["kategori_peran"]
		ket_a.text = teks["kartu_level_peran"]
		nilai_a.text = teks["nilai_level_peran"] % [int(st["nilai"]), int(st["target"])]
		ket_b.text = teks["kartu_jalur"]
		nilai_b.text = teks["nilai_jalur"]
	else:
		kategori.text = teks["kategori"] % str(b.get("grup_judul", "")).to_upper()
		var h = Badge.hitung(str(b.get("grup_id", "")))
		ket_a.text = teks["kartu_badge"]
		nilai_a.text = teks["nilai"] % [h[0], h[1]]
		ket_b.text = teks["kartu_level"]
		nilai_b.text = teks["nilai"] % [Badge.total_lulus(), (Global.ROLE_IDS + Global.ROLE_IDS_V2).size() * Badge.LEVEL_PER_PERAN]
	_animasi_masuk()


# "2026-11-29" -> "29 Nov 2026"
func _format_tanggal(iso: String) -> String:
	var bagian = iso.split("-")
	if bagian.size() != 3:
		return iso
	var bulan = clampi(int(bagian[1]), 1, 12)
	return "%d %s %s" % [int(bagian[2]), BULAN[bulan - 1], bagian[0]]


func _buat_konfeti():
	for k in KONFETI:
		var kotak = ColorRect.new()
		kotak.color = WARNA_KONFETI[k[2]]
		kotak.size = Vector2(k[3], k[3])
		kotak.position = Vector2(k[0], k[1])
		kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
		konfeti.add_child(kotak)


# Badge muncul membesar, konfeti menyusul satu per satu lalu melayang pelan.
func _animasi_masuk():
	gambar.pivot_offset = gambar.size / 2.0
	gambar.scale = Vector2(0.6, 0.6)
	gambar.modulate.a = 0.0
	var t = create_tween().set_parallel(true)
	t.tween_property(gambar, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(gambar, "modulate:a", 1.0, 0.25)
	var n = 0
	for kotak in konfeti.get_children():
		var asal: float = kotak.position.y
		kotak.modulate.a = 0.0
		kotak.position.y = asal + 10.0
		var tk = create_tween()
		tk.tween_interval(0.15 + 0.06 * n)
		tk.tween_property(kotak, "modulate:a", 1.0, 0.2)
		tk.parallel().tween_property(kotak, "position:y", asal, 0.3).set_trans(Tween.TRANS_SINE)
		tk.tween_property(kotak, "position:y", asal - 6.0, 0.9 + 0.1 * (n % 3)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tk.tween_property(kotak, "position:y", asal, 0.9 + 0.1 * (n % 3)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tk.set_loops()
		n += 1


func _lanjut():
	if indeks + 1 < daftar.size():
		_tampil(indeks + 1)
	else:
		_ke_hasil()


func _ke_hasil():
	get_tree().change_scene_to_file(Global.RESULT_PASS_SCENE)
