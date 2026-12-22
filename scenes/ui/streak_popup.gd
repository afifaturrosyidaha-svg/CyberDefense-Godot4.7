extends "res://scenes/ui/popup_dasar.gd"
# Rincian streak harian (dibuka dari chip streak di header). Tata letak ada di streak_popup.tscn,
# teks di data/teks_ui.json (grup "streak"), data dari Progres.

const TeksUI = preload("res://global/teks_ui.gd")
const Hari = preload("res://scenes/ui/streak_hari.tscn")


func _ready():
	super()
	var t = TeksUI.data()["streak"]
	var target = Progres.target_harian()
	var hari_ini = Progres.nomor_hari()
	var jumlah = Progres.level_hari(hari_ini)
	var sekarang = Progres.streak_sekarang()

	%Angka.text = str(sekarang)
	%Tutup.tooltip_text = t["tutup"]
	%Pesan.text = t["pesan_aman"] if jumlah >= target else (t["pesan_lanjut"] if sekarang > 0 else t["pesan_mulai"])

	var urutan = (int(Time.get_date_dict_from_system()["weekday"]) + 6) % 7    # 0 = Senin
	for i in 7:
		var kolom = Hari.instantiate()
		%Pekan.add_child(kolom)
		kolom.atur(t["hari"][i], Progres.hari_tercapai(hari_ini - urutan + i), i == urutan)

	%TargetJudul.text = t["target_judul"]
	%TargetIsi.text = t["target_isi"] % target
	%TargetHitung.text = t["target_hitung"] % [mini(jumlah, target), target]
	%Bar.max_value = target
	%Bar.value = mini(jumlah, target)
	%Info.text = t["info"] % target

	%Tutup.grab_focus()
	_munculkan(%Kartu)
