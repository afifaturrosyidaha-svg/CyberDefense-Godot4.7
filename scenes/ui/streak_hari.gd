extends VBoxContainer
# Satu hari: lingkaran berisi api (menyala kalau target tercapai) dan singkatan hari. Hari ini diberi cincin oranye.

const Warna = preload("res://global/warna.gd")
const API_NYALA = preload("res://assets/images/streak/api_nyala.png")


func atur(nama: String, tercapai: bool, hari_ini: bool):
	%Hari.text = nama
	if tercapai:
		%Api.texture = API_NYALA
	var gaya: StyleBoxFlat = %Cincin.get_theme_stylebox("panel").duplicate()
	if hari_ini:
		gaya.set_border_width_all(3)
		gaya.border_color = Warna.warna("oranye")
		%Hari.add_theme_color_override("font_color", Warna.warna("oranye"))
	else:
		gaya.border_color = Tema.putih(0.18)
	%Cincin.add_theme_stylebox_override("panel", gaya)
