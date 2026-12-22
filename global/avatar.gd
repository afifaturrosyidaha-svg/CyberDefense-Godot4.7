extends RefCounted
# Avatar Kak Haechan yang bisa diganti pemain lewat Ruang Ganti.
# Daftar pilihan = avatar bawaan (Kak Haechan asli) + isi data/avatar.json yang gratis atau sudah dibeli di Toko.
# Avatar dengan "harga" lebih dari 0 dijual di Toko (scenes/menu/toko.gd); "koleksi" mengelompokkan avatar di Toko.
# Tiap avatar punya gambar badan penuh ("badan", dipakai menu utama, hasil, ending, popup) dan potret
# setengah badan ("potret", dipakai panel mentor di layar soal), hanya ekspresi netral (senang/sedih tidak dipakai).
# Format satu avatar di avatar.json (semua gambar boleh dikosongkan; ekspresi yang kosong memakai gambar netral
# avatar itu, dan kalau netralnya juga kosong memakai gambar bawaan):
#   {"id": "a1", "nama": "Kak Haechan Santai",
#    "badan":  {"netral": "res://...png"},
#    "potret": {"netral": "res://...png"}}
# Layar yang menampilkan Kak Haechan cukup memanggil Avatar.terapkan(gambar_bawaan); gambar bawaan diganti
# dengan gambar avatar terpilih (ekspresi dan jenisnya dikenali dari file bawaan).

const Siluet = preload("res://scenes/ui/avatar_siluet.gd")

const PATH = "res://data/avatar.json"
const BAWAAN = {
	"id": "bawaan",
	"nama": "Kak Haechan",
	"badan": {
		"netral": "res://assets/images/mentor_neutral.png",
		"senang": "res://assets/images/mentor_happy.png",
		"sedih": "res://assets/images/mentor_sad.png",
	},
	"potret": {
		"netral": "res://assets/images/mentor_potret_neutral.png",
		"senang": "res://assets/images/mentor_potret_happy.png",
		"sedih": "res://assets/images/mentor_potret_sad.png",
	},
}

static var _kustom = null
static var _koleksi = {}


static func _muat() -> void:
	if _kustom != null:
		return
	_kustom = []
	var f = FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_error("avatar.json tidak bisa dibuka: " + PATH)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary and parsed.get("avatar", []) is Array:
		for a in parsed["avatar"]:
			if a is Dictionary and str(a.get("id", "")) != "" and str(a["id"]) != BAWAAN["id"]:
				_kustom.append(a)
		if parsed.get("koleksi", {}) is Dictionary:
			_koleksi = parsed["koleksi"]
	else:
		push_error("Isi avatar.json tidak bisa dibaca")


# Semua avatar yang ada (bawaan dulu), termasuk yang belum dibeli. Dipakai Toko.
static func semua() -> Array:
	_muat()
	var hasil = [BAWAAN]
	hasil.append_array(_kustom)
	return hasil


# Harga avatar dalam koin; 0 = gratis (tidak dijual di Toko).
static func harga(avatar: Dictionary) -> int:
	return maxi(int(avatar.get("harga", 0)), 0)


# Avatar yang boleh dipakai pemain: bawaan, yang gratis, dan yang sudah dibeli di Toko.
static func daftar() -> Array:
	var hasil = []
	for a in semua():
		if harga(a) <= 0 or Progres.punya_item(str(a["id"])):
			hasil.append(a)
	return hasil


static func cari(id) -> Dictionary:
	for a in semua():
		if str(a["id"]) == str(id):
			return a
	return {}


# [{id, nama}] urutan mengikuti "koleksi" di avatar.json.
static func koleksi_daftar() -> Array:
	_muat()
	var hasil = []
	for k in _koleksi:
		hasil.append({"id": str(k), "nama": str(_koleksi[k])})
	return hasil


static func nama_koleksi(id) -> String:
	_muat()
	return str(_koleksi.get(str(id), ""))


# Avatar yang sedang dipakai (dari progres); kembali ke bawaan kalau id-nya belum dimiliki / sudah tidak ada.
static func dipilih() -> Dictionary:
	var id = Progres.avatar_id()
	for a in daftar():
		if str(a["id"]) == id:
			return a
	return BAWAAN


# jenis: "badan" atau "potret". Ekspresi selalu netral (parameter ekspresi diabaikan).
static func tekstur(avatar: Dictionary, jenis: String, _ekspresi: String = "netral") -> Texture2D:
	var ekspresi = "netral"
	# Urutan: gambar netral avatar itu, lalu gambar bawaan (Kak Haechan asli).
	var gambar: Dictionary = avatar.get(jenis, {})
	for kunci in [ekspresi]:
		var path = str(gambar.get(kunci, ""))
		if path != "" and ResourceLoader.exists(path):
			var t = load(path)
			if t is Texture2D:
				return t
	return load(BAWAAN[jenis][ekspresi]) as Texture2D


# Mengganti gambar Kak Haechan bawaan dengan gambar avatar terpilih. Gambar lain dikembalikan apa adanya.
static func terapkan(tex: Texture2D) -> Texture2D:
	if tex == null:
		return tex
	# Ekspresi senang/sedih tidak dipakai: avatar selalu tampil netral, benar maupun salah.
	for jenis in ["badan", "potret"]:
		for ekspresi in BAWAAN[jenis]:
			if tex.resource_path == BAWAAN[jenis][ekspresi]:
				return tekstur(dipilih(), jenis, "netral")
	return tex


# Menampilkan Kak Haechan badan penuh di sebuah TextureRect (menu utama, briefing, hasil, ending, popup).
# Ukuran TextureRect tidak berubah, jadi tata letak teks tetap. Karakter digambar dengan tinggi yang sama
# untuk semua avatar (acuan: Kak Haechan asli) dan aksesori lebar tidak dipotong.
static func pasang(tr: TextureRect, tex: Texture2D) -> void:
	var gambar = terapkan(tex)
	var s = tr.get_node_or_null("AvatarSeragam")
	if s == null:
		s = Siluet.new()
		s.name = "AvatarSeragam"
		s.normalisasi = true
		s.pusat_badan = true
		tr.add_child(s)
		s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.texture = gambar
	tr.texture = null
