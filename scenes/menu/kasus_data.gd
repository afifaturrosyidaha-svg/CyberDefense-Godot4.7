extends RefCounted
# Pemilihan kasus Peta Kantor. Data kasusnya ada di data/kasus.tres.
# Tiap kasus: "ruang" = indeks RUANGAN di peta_kantor.gd, "tingkat" 1-4 (lihat untuk_level),
# percakapan ["H", teks] = Kak Haechan / ["K", teks] = pemain, "bukti" = nomor baris log (mulai 0).

const DATA = preload("res://data/kasus.tres")

static var KASUS: Array = DATA.kasus
# Kasus mudah khusus Mode Latihan (di luar KASUS, jadi tidak muncul di level mana pun).
static var LATIHAN: Dictionary = DATA.latihan


# Jumlah kasus per putaran dan tingkat tertinggi yang boleh muncul, naik seiring level.
static func jumlah_kasus(n: int) -> int:
	if n <= 6:
		return 4
	if n <= 13:
		return 5
	return 6


static func tingkat_maks(n: int) -> int:
	return mini(4, 1 + int((n - 1) / 5.0))


# Memilih kasus untuk satu level: setengahnya bertingkat tertinggi yang terbuka, sisanya acak dari yang lebih mudah.
static func untuk_level(n: int) -> Array:
	var maks = tingkat_maks(n)
	var baru = []
	var lama = []
	for k in KASUS:
		if k["tingkat"] == maks:
			baru.append(k)
		elif k["tingkat"] < maks:
			lama.append(k)
	baru.shuffle()
	lama.shuffle()
	var jumlah = jumlah_kasus(n)
	var hasil = baru.slice(0, ceili(jumlah / 2.0))
	for k in lama:
		if hasil.size() >= jumlah:
			break
		hasil.append(k)
	for k in baru:
		if hasil.size() >= jumlah:
			break
		if not hasil.has(k):
			hasil.append(k)
	hasil.shuffle()
	return hasil
