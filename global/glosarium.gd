extends CanvasLayer
# Layar Glosarium (autoload "Glosarium"). Buka dengan tombol G atau tombol Glosarium, tutup dengan G, Esc, atau Tutup.
# Daftar bisa dicari, dan istilah yang muncul di level yang sedang dimainkan diberi tanda "● di level ini".
# Tidak tersedia di layar hasil level (lulus/gagal), sesuai GDD bagian 4.
# Saat terbuka, permainan dijeda supaya tombol di belakangnya tidak ikut bereaksi.
# Kerangka UI (overlay, kartu, tombol Tutup, kotak cari, daftar) ada di glosarium.tscn;
# baris istilah di dalam daftar tetap dibuat lewat kode karena jumlahnya bergantung pada data & pencarian.

const Istilah = preload("res://global/istilah.gd")
const TeksUI = preload("res://global/teks_ui.gd")
const Warna = preload("res://global/warna.gd")
const ITEM_SCENE = preload("res://global/glosarium_item.tscn")  # satu baris daftar: teks + garis pemisah
const LAYAR_TERLARANG = ["result_pass.tscn", "result_fail.tscn"]

@onready var _akar: Control = %Akar
@onready var _cari: LineEdit = %Cari
@onready var _daftar: VBoxContainer = %Daftar
@onready var _info: Label = %Info
@onready var _tutup: Button = %Tutup

var terbuka = false
var _id_level: Dictionary = {}


func _ready():
	_akar.hide()


func boleh_dibuka() -> bool:
	var s = get_tree().current_scene
	if s == null:
		return false
	if get_tree().paused:
		return false    # ada popup lain yang sedang menjeda permainan (mis. rincian streak)
	var nama = s.scene_file_path.get_file()
	return not LAYAR_TERLARANG.has(nama)


func buka():
	if terbuka or not boleh_dibuka():
		return
	terbuka = true
	_id_level = _istilah_level_ini()
	_cari.text = ""
	_isi("")
	_akar.show()
	get_tree().paused = true
	_tutup.grab_focus()


func tutup():
	if not terbuka:
		return
	terbuka = false
	_akar.hide()
	get_tree().paused = false


func _unhandled_input(event):
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_G and not terbuka:
		if boleh_dibuka():
			get_viewport().set_input_as_handled()
			buka()


func _input(event):
	if not terbuka:
		return
	if event.is_action_pressed("aksi_kembali"):
		get_viewport().set_input_as_handled()
		tutup()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_G and not _cari.has_focus():
			get_viewport().set_input_as_handled()
			tutup()


# id istilah yang relevan untuk level yang sedang dimainkan (istilah kunci + istilah yang muncul di soal)
func _istilah_level_ini() -> Dictionary:
	var hasil = {}
	var s = get_tree().current_scene
	if s == null or s.scene_file_path.get_file() != "quiz_level.tscn" or Global.current_role == "":
		return hasil
	var level = Global.get_role_level(Global.current_role, Global.current_role_level)
	if level == null:
		return hasil
	# Level dengan istilah_kunci: hanya istilah itu yang dicari, dan hanya yang benar-benar ada di teks
	# log/opsi (sama dengan yang bergaris bawah di layar soal) yang ditandai "di level ini".
	var kunci = level.get("istilah_kunci", [])
	var daftar = Global.get_all_istilah()
	if not kunci.is_empty():
		daftar = daftar.filter(func(t): return kunci.has(str(t.get("id", ""))))
	for q in level.get("soal", []):
		var blok = Istilah.teks_soal(q)
		if not kunci.is_empty():
			blok.erase(str(q.get("pertanyaan", "")))
		var r = Istilah.tandai(blok, daftar, [], {})
		for t in r["ditemukan"]:
			hasil[str(t["id"])] = true
	return hasil


func _isi(kueri: String):
	var teks = TeksUI.data()["glosarium"]
	for c in _daftar.get_children():
		c.queue_free()
	var kata = kueri.strip_edges().to_lower()
	var semua = Global.get_all_istilah().duplicate()
	semua.sort_custom(func(a, b):
		var ma = _id_level.has(str(a["id"]))
		var mb = _id_level.has(str(b["id"]))
		if ma != mb:
			return ma
		return str(a["istilah"]).to_lower() < str(b["istilah"]).to_lower())
	var jumlah = 0
	for t in semua:
		if kata != "":
			var gudang = (str(t["istilah"]) + " " + " ".join(t.get("varian", [])) + " " + str(t["arti"])).to_lower()
			if gudang.find(kata) == -1:
				continue
		jumlah += 1
		var tanda = ""
		if _id_level.has(str(t["id"])):
			tanda = "  [color=%s]%s[/color]" % [Warna.hex("hijau"), teks["di_level_ini"]]
		var item = ITEM_SCENE.instantiate()
		_daftar.add_child(item)
		item.get_node("%Isi").text = "[b][color=%s]%s[/color][/b]%s\n%s" % [Warna.hex("oranye"), str(t["istilah"]).replace("[", "[lb]"), tanda, str(t["arti"]).replace("[", "[lb]")]
	var ket = teks["jumlah"] % jumlah
	if not _id_level.is_empty():
		ket += teks["keterangan_level"]
	if jumlah == 0:
		ket = teks["kosong"]
	_info.text = ket

