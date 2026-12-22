extends RefCounted
# Bantuan untuk layar hasil level (lulus dan gagal): ringkasan soal ✓/✗ yang bisa diklik.

const TeksUI = preload("res://global/teks_ui.gd")
const Warna = preload("res://global/warna.gd")


static func esc(text):
	return str(text).replace("[", "[lb]")


# utama = teks hasil di atas; pilih = nomor soal yang penjelasannya sedang dibuka (-1 = tidak ada).
static func render(utama, pilih = -1):
	var teks = TeksUI.data()["hasil"]
	var t = utama + "\n\n[b]%s[/b] [color=%s]%s[/color]" % [teks["ringkasan_soal"], Warna.hex("abu"), teks["ringkasan_catatan"]]
	var review = Global.last_review
	# Soal yang salah baru boleh dibuka penjelasannya kalau level sudah lulus; kalau tidak, penjelasan
	# akan membocorkan jawaban untuk percobaan berikutnya.
	var lulus = Global.last_correct >= Global.last_min
	for i in range(review.size()):
		var r = review[i]
		var tanda = "[color=%s]✓[/color]" % Warna.hex("hijau")
		if not r["benar"]:
			tanda = "[color=%s]✗[/color]" % Warna.hex("merah")
		var baris = "%s %s" % [tanda, teks["label_soal"] % [i + 1, esc(r["judul"])]]
		if r["benar"] or lulus:
			t += "\n[url=%d]%s[/url]" % [i, baris]
		else:
			t += "\n" + baris
	if pilih >= 0 and pilih < review.size() and (review[pilih]["benar"] or lulus):
		t += "\n\n[b]%s[/b] %s" % [teks["label_penjelasan"] % (pilih + 1), esc(review[pilih]["penjelasan"])]
	return t


# Daftar level peran yang sedang dimainkan.
static func daftar_level():
	return Global.scene_pilih_level(Global.current_role)
