extends Control
# Menu utama: Main (besar), Glosarium, Badge, Pengaturan, dan Keluar. Reset Progres ada di layar Pengaturan.
# Pesan dari penyimpanan progres (berkas rusak / dari versi game lebih baru) ditampilkan di sini.

const TeksUI = preload("res://global/teks_ui.gd")
const PopupGame = preload("res://scenes/ui/popup_game.gd")

@onready var info = $Info


func _ready():
	var teks = TeksUI.data()["menu"]
	_tonjolkan_main()
	if Progres.pesan != "":
		var pesan = teks["pesan_progres"].duplicate()
		pesan["isi"] = Progres.pesan
		info.atur(PopupGame.Gaya.PERINGATAN, pesan)
		Progres.pesan = ""
		info.call_deferred("tampilkan")


# Tombol "Main" diberi baris sendiri dan dibuat jauh lebih besar daripada tombol lainnya.
func _tonjolkan_main():
	var tombol: Button = $WindowFrame.find_child("StartButton", true, false)
	var baris = tombol.get_parent()
	var kolom = baris.get_parent()
	baris.remove_child(tombol)
	kolom.add_child(tombol)
	kolom.move_child(tombol, baris.get_index())
	tombol.custom_minimum_size = Vector2(460, 104)
	tombol.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tombol.add_theme_font_size_override("font_size", 38)


func _on_keluar_pressed():
	get_tree().quit()
