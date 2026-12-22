extends RefCounted
# Level Peta Kantor: level yang dipilih dan bintang terbaik (disimpan di user://).

const PATH = "user://peta_kantor.cfg"
const JUMLAH = 20

static var level = 1
static var latihan = false    # true = Peta Kantor dibuka sebagai latihan terpandu (tanpa hukuman, tanpa koin)


static func bintang(n: int) -> int:
	var c = ConfigFile.new()
	c.load(PATH)
	return int(c.get_value("bintang", str(n), 0))


# Hanya menyimpan hasil terbaik.
static func simpan(n: int, nilai: int):
	var c = ConfigFile.new()
	c.load(PATH)
	if nilai > int(c.get_value("bintang", str(n), 0)):
		c.set_value("bintang", str(n), nilai)
		c.save(PATH)


static func terbuka(n: int) -> bool:
	return n == 1 or bintang(n - 1) > 0


# Kesulitan naik pelan-pelan dari level 1 sampai 20, tanpa titik berhenti di tengah.
# Makin tinggi level: waktu ke ruangan makin singkat, alarm makin sering, salah/telat makin mahal.
static func batas_detik(n: int) -> float:
	return snappedf(maxf(15.0, 32.0 - 0.9 * (n - 1)), 1.0)


# Jeda acak (detik) sebelum alarm berikutnya. Level 1: 8-20 dtk, level 20: 3-8 dtk.
static func jeda_min(n: int) -> float:
	return snappedf(maxf(3.0, 9.0 - 0.3 * n), 0.5)


static func jeda_maks(n: int) -> float:
	return snappedf(maxf(8.0, 21.0 - 0.65 * n), 0.5)


static func jeda_acak(n: int) -> float:
	return randf_range(jeda_min(n), jeda_maks(n))


# Pengurangan Keamanan (%). Di level tengah nilainya sama dengan aturan lama (salah 10, telat 15).
static func hukum_salah(n: int) -> int:
	return 8 + int(n / 4.0)


static func hukum_telat(n: int) -> int:
	return 12 + int(n / 3.0)
