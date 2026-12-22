extends Button
# Tombol yang membuka layar Glosarium (sama seperti menekan G).

const TeksUI = preload("res://global/teks_ui.gd")


func _ready():
	focus_mode = Control.FOCUS_ALL
	if text == "":
		text = TeksUI.data()["glosarium"]["tombol"]


func _pressed():
	Glosarium.buka()
