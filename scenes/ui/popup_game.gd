extends Control
# Dialog bergaya game: pengganti ConfirmationDialog / AcceptDialog bawaan Godot.
# Tampil sebagai jendela kecil (title bar tiga titik seperti bingkai game) di atas latar yang diredupkan,
# lengkap dengan avatar Kak Haechan dan warna aksen sesuai jenis pesan.
#
# Cara pakai (lihat main_menu.gd):
#   const PopupGame = preload("res://scenes/ui/popup_game.gd")
#   popup.atur(PopupGame.Gaya.BAHAYA, {"jendela": ..., "eyebrow": ..., "judul": ..., "isi": ..., "ok": ..., "batal": ...})
#   popup.tampilkan()
# "batal" dikosongkan kalau dialog hanya punya satu tombol (info). Isi boleh memakai bbcode.
# Sinyal: confirmed (tombol utama), canceled (tombol batal atau Esc). Dialog sudah tertutup saat sinyal dikirim.
# Warna aksen diambil dari palet theme.tres lewat Warna; tombol memakai variasi tema ButtonRed/ButtonOrange/ButtonGhost.

signal confirmed
signal canceled

enum Gaya { BAHAYA, PERINGATAN, SUKSES, INFO }

const Warna = preload("res://global/warna.gd")
const Avatar = preload("res://global/avatar.gd")

const WARNA_GAYA = {
	Gaya.BAHAYA: "merah",
	Gaya.PERINGATAN: "kunci",
	Gaya.SUKSES: "hijau",
	Gaya.INFO: "ip",
}

const DURASI_MASUK = 0.22

@onready var panel: PanelContainer = %Panel
@onready var dim: ColorRect = %Dim
@onready var jendela_label: Label = %WindowTitle
@onready var aksen: ColorRect = %Accent
@onready var avatar_frame: PanelContainer = %AvatarFrame
@onready var avatar: TextureRect = %Avatar
@onready var eyebrow_label: Label = %Eyebrow
@onready var judul_label: Label = %Judul
@onready var isi_label: RichTextLabel = %Isi
@onready var batal_button: Button = %BatalButton
@onready var ok_button: Button = %OkButton

@export var tekstur_netral: Texture2D
@export var tekstur_senang: Texture2D
@export var tekstur_sedih: Texture2D

var _gaya = Gaya.INFO
var _punya_batal = true
var _fokus_sebelumnya: Control = null
var _tween: Tween


func _ready():
	visible = false
	ok_button.pressed.connect(_on_ok_pressed)
	batal_button.pressed.connect(_on_batal_pressed)
	_kunci_fokus()


# teks: jendela, eyebrow, judul, isi, ok, batal (semua opsional; batal kosong = tanpa tombol batal)
func atur(gaya, teks: Dictionary):
	_gaya = gaya
	var warna: Color = Warna.warna(WARNA_GAYA[gaya])
	_punya_batal = str(teks.get("batal", "")) != ""

	jendela_label.text = teks.get("jendela", "")
	eyebrow_label.text = teks.get("eyebrow", "")
	eyebrow_label.add_theme_color_override("font_color", warna)
	judul_label.text = teks.get("judul", "")
	isi_label.text = teks.get("isi", "")
	ok_button.text = teks.get("ok", "OK")
	batal_button.text = teks.get("batal", "")
	batal_button.visible = _punya_batal
	ok_button.theme_type_variation = &"ButtonRed" if gaya == Gaya.BAHAYA else &"ButtonOrange"

	aksen.color = warna
	var bingkai: StyleBoxFlat = avatar_frame.get_theme_stylebox("panel").duplicate()
	bingkai.border_color = warna.darkened(0.2)
	bingkai.bg_color = warna.darkened(0.88)
	avatar_frame.add_theme_stylebox_override("panel", bingkai)
	match gaya:
		Gaya.BAHAYA:
			Avatar.pasang(avatar, tekstur_sedih)
		Gaya.SUKSES:
			Avatar.pasang(avatar, tekstur_senang)
		_:
			Avatar.pasang(avatar, tekstur_netral)
	var gambar = avatar.get_node("AvatarSeragam")
	gambar.pusat_badan = false
	gambar.muat_lebar = true
	gambar.queue_redraw()
	_kunci_fokus()


func tampilkan():
	if visible:
		return
	_fokus_sebelumnya = get_viewport().gui_get_focus_owner()
	modulate.a = 0.0
	panel.scale = Vector2(0.94, 0.94)
	visible = true
	await get_tree().process_frame   # tunggu tata letak supaya pivot skala tepat di tengah
	if not visible:
		return
	panel.pivot_offset = panel.size / 2.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, DURASI_MASUK)
	_tween.tween_property(panel, "scale", Vector2.ONE, DURASI_MASUK).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Pada tindakan merusak, fokus awal di tombol batal supaya Enter tidak langsung menghapus.
	if _gaya == Gaya.BAHAYA and _punya_batal:
		batal_button.grab_focus()
	else:
		ok_button.grab_focus()


func _tutup():
	if _tween != null:
		_tween.kill()
	visible = false
	if _fokus_sebelumnya != null and is_instance_valid(_fokus_sebelumnya) and _fokus_sebelumnya.is_inside_tree():
		_fokus_sebelumnya.grab_focus()
	_fokus_sebelumnya = null


func _on_ok_pressed():
	_tutup()
	confirmed.emit()


func _on_batal_pressed():
	_tutup()
	canceled.emit()


# Fokus keyboard dikurung di dua tombol dialog, supaya Tab tidak lari ke tombol di belakangnya.
func _kunci_fokus():
	if not is_node_ready():
		return
	var diri_ok = ok_button.get_path_to(ok_button)
	if _punya_batal:
		var ke_batal = ok_button.get_path_to(batal_button)
		var ke_ok = batal_button.get_path_to(ok_button)
		ok_button.focus_neighbor_left = ke_batal
		ok_button.focus_neighbor_right = diri_ok
		ok_button.focus_previous = ke_batal
		ok_button.focus_next = ke_batal
		batal_button.focus_neighbor_right = ke_ok
		batal_button.focus_neighbor_left = batal_button.get_path_to(batal_button)
		batal_button.focus_next = ke_ok
		batal_button.focus_previous = ke_ok
	else:
		ok_button.focus_neighbor_left = diri_ok
		ok_button.focus_neighbor_right = diri_ok
		ok_button.focus_next = diri_ok
		ok_button.focus_previous = diri_ok
	ok_button.focus_neighbor_top = diri_ok
	ok_button.focus_neighbor_bottom = diri_ok
	batal_button.focus_neighbor_top = batal_button.get_path_to(batal_button)
	batal_button.focus_neighbor_bottom = batal_button.get_path_to(batal_button)


# _input (bukan gui_input) supaya Esc selalu sampai ke dialog selagi terbuka.
func _input(event):
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_batal_pressed()
