extends Control
# Dressing Room: pemain memilih avatar Kak Haechan (carousel kiri / tengah / kanan).
# Pilihan pertama selalu avatar bawaan (Kak Haechan asli); pilihan lain dari data/avatar.json yang
# yang belum ada membuat slot kiri/kanan tampil sebagai siluet kosong "[+]". Avatar yang dibeli di Toko otomatis masuk daftar ini.
# Avatar yang dipakai disimpan di Progres (pengaturan.avatar) dan diterapkan lewat Avatar.terapkan()
# di menu utama, briefing, panel mentor, hasil, ending, dan popup.
# Tata letak ada di ruang_ganti.tscn; skrip ini hanya logika.

const TeksUI = preload("res://global/teks_ui.gd")
const Avatar = preload("res://global/avatar.gd")

@onready var slot_kiri = %SlotKiri
@onready var slot_tengah = %SlotTengah
@onready var slot_kanan = %SlotKanan
@onready var tombol_kiri: Button = %TombolKiri
@onready var tombol_kanan: Button = %TombolKanan
@onready var status: Label = %Status
@onready var tombol_pakai: Button = %TombolPakai

var daftar: Array = []
var indeks = 0           # avatar yang sedang dilihat
var indeks_dipakai = 0   # avatar yang sedang dipakai


func _ready():
	# Karakter tengah 340 px; kiri dan kanan sedikit lebih kecil (300 px) dan diredupkan.
	for slot in [slot_kiri, slot_tengah, slot_kanan]:
		slot.normalisasi = true
		slot.isi_tinggi = 1.0 if slot == slot_tengah else 300.0 / 340.0
	for slot in [slot_kiri, slot_kanan]:
		slot.modulate = Color(1, 1, 1, 0.7)
	daftar = Avatar.daftar()
	var dipakai = str(Avatar.dipilih()["id"])
	for i in range(daftar.size()):
		if str(daftar[i]["id"]) == dipakai:
			indeks_dipakai = i
	indeks = indeks_dipakai
	_perbarui()
	if tombol_kanan.disabled:
		%Kembali.grab_focus()
	else:
		tombol_kanan.grab_focus()


func _on_kiri_pressed():
	_geser(-1)


func _on_kanan_pressed():
	_geser(1)


func _geser(arah):
	indeks = clampi(indeks + arah, 0, daftar.size() - 1)
	_perbarui()


func _on_pakai_pressed():
	indeks_dipakai = indeks
	Progres.set_avatar(daftar[indeks]["id"])
	_perbarui()


func _perbarui():
	var teks = TeksUI.data()["ruang_ganti"]
	_isi_slot(slot_kiri, indeks - 1, teks)
	_isi_slot(slot_tengah, indeks, teks)
	_isi_slot(slot_kanan, indeks + 1, teks)
	slot_tengah.sorot = true
	tombol_kiri.disabled = indeks <= 0
	tombol_kanan.disabled = indeks >= daftar.size() - 1
	var nama = str(daftar[indeks].get("nama", daftar[indeks]["id"]))
	var dipakai = indeks == indeks_dipakai
	tombol_pakai.disabled = dipakai
	status.text = (teks["status_pakai"] if dipakai else teks["status_lihat"]) % nama
	if daftar.size() <= 1:
		status.text += "\n" + str(teks["hint_kosong"])


# Slot yang tidak punya avatar tampil sebagai siluet kosong "[+]".
func _isi_slot(slot, i, teks):
	if i >= 0 and i < daftar.size():
		slot.texture = Avatar.tekstur(daftar[i], "badan", "netral")
		slot.tanda = ""
	else:
		slot.texture = null
		slot.tanda = str(teks["tanda_kosong"])


func _kembali():
	get_tree().change_scene_to_file(Global.MAIN_MENU_SCENE)
