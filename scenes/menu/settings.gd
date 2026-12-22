extends Control
# Pengaturan: tema tampilan (terang / gelap), volume musik, dan volume efek suara. Disimpan otomatis ke progres.json
# (setengah detik setelah slider berhenti digeser, dan saat layar ditutup).
# Tata letak dan node UI sudah didefinisikan di settings.tscn; skrip ini hanya logika.

@onready var label_musik: Label = %LabelMusik
@onready var slider_musik: HSlider = %SliderMusik
@onready var label_sfx: Label = %LabelSfx
@onready var slider_sfx: HSlider = %SliderSfx
@onready var label_tema: Label = %LabelTema
@onready var tombol_tema = {"terang": %TemaTerang, "gelap": %TemaGelap}
@onready var timer_simpan: Timer = %TimerSimpan
@onready var sfx_tes: AudioStreamPlayer = %SfxTes

const TeksUI = preload("res://global/teks_ui.gd")

const PopupGame = preload("res://scenes/ui/popup_game.gd")

var belum_disimpan = false


func _ready():
	slider_musik.value = roundf(Progres.volume_musik() * 100.0)
	slider_sfx.value = roundf(Progres.volume_sfx() * 100.0)
	_perbarui_label()
	var teks = TeksUI.data()["pengaturan"]
	label_tema.text = teks["label_tema"]
	tombol_tema["terang"].tooltip_text = teks["tema_terang"]
	tombol_tema["gelap"].tooltip_text = teks["tema_gelap"]
	tombol_tema[Progres.tema()].set_pressed_no_signal(true)
	for n in [label_tema, label_musik, label_sfx]:
		n.add_theme_font_size_override("font_size", 24)
	$Konfirmasi.atur(PopupGame.Gaya.BAHAYA, TeksUI.data()["menu"]["reset"])
	$Konfirmasi.confirmed.connect(_reset_dikonfirmasi)
	%Reset.pressed.connect($Konfirmasi.tampilkan)
	slider_musik.grab_focus()


func _reset_dikonfirmasi():
	_simpan()
	Progres.reset()
	var menu = TeksUI.data()["menu"]
	var teks = menu["dihapus"].duplicate()
	teks["isi"] = menu["progres_dihapus"]
	$Info.atur(PopupGame.Gaya.SUKSES, teks)
	$Info.tampilkan()


func _pilih_tema(mode):
	Progres.set_tema(mode)
	Tema.terapkan()


func _perbarui_label():
	var teks = TeksUI.data()["pengaturan"]
	label_musik.text = teks["label_musik"] % int(slider_musik.value)
	label_sfx.text = teks["label_sfx"] % int(slider_sfx.value)


func _berubah(_nilai):
	_perbarui_label()
	# terapkan langsung supaya terdengar saat digeser; simpan setelah jeda singkat
	Progres.data["pengaturan"]["volume_musik"] = slider_musik.value / 100.0
	Progres.data["pengaturan"]["volume_sfx"] = slider_sfx.value / 100.0
	MusicPlayer.terapkan_volume()
	belum_disimpan = true
	timer_simpan.start()


func _simpan():
	if belum_disimpan:
		belum_disimpan = false
		Progres.set_volume(slider_musik.value / 100.0, slider_sfx.value / 100.0)


func _tes_bunyi():
	sfx_tes.volume_db = Progres.sfx_db()
	sfx_tes.play()


func _kembali():
	_simpan()
	get_tree().change_scene_to_file(Global.MAIN_MENU_SCENE)


func _exit_tree():
	_simpan()
