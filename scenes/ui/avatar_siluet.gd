extends Control
# Tampilan karakter pemain bergaya blok. Tanpa texture: menggambar siluet kosong (tempat avatar).
# Dipakai di kartu pemain menu utama dan slot carousel Ruang Ganti.
#   texture : gambar avatar (kosong = siluet)
#   sorot   : true = lebih terang (avatar yang sedang dipilih)
#   tanda   : teks kecil di tengah siluet, mis. "[+]"

@export var texture: Texture2D:
	set(v):
		texture = v
		queue_redraw()
@export var sorot: bool = false:
	set(v):
		sorot = v
		queue_redraw()
# true = semua avatar digambar dengan tinggi karakter yang sama (acuan: Kak Haechan di menu utama),
# tidak peduli selebar apa kanvas gambarnya (aksesori seperti palu/drone melebarkan kanvas).
# Aksesori yang lebar tidak dipotong (kotak dibuat cukup lebar oleh layar yang memakainya). Dipakai Toko.
# Jarak minimal dari tepi layar (bingkai jendela game berada ±30 px dari tepi).
const BATAS_TEPI = 50.0
# Tinggi karakter badan penuh yang sama di semua layar (acuan: Kak Haechan di menu utama).
const TINGGI_ACUAN = 340.0

@export var normalisasi: bool = false:
	set(v):
		normalisasi = v
		queue_redraw()
# Tinggi karakter sebagai bagian dari tinggi kotak (menu utama: 340 / 360 = 0,94; Ruang Ganti memakai 1,0 dengan kotak 340).
@export var isi_tinggi: float = 0.94
# true = badan (bukan seluruh kanvas) yang diletakkan di tengah kotak, seperti Kak Haechan asli;
# aksesori lebar (palu, drone, pesawat) melebar keluar ke samping tanpa menggeser tata letak.
@export var pusat_badan: bool = false:
	set(v):
		pusat_badan = v
		queue_redraw()
# true = seluruh gambar (termasuk hewan pendamping) dikecilkan agar muat di lebar kotak.
var muat_lebar := false
@export var tanda: String = "":
	set(v):
		tanda = v
		queue_redraw()


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Tema.berubah.connect(queue_redraw)


func _draw():
	if texture != null and normalisasi:
		var r = _kotak_karakter(texture)
		# Tidak pernah lebih tinggi dari Kak Haechan di menu utama (340 px), walau kotaknya meregang.
		var skala_n = minf(size.y * isi_tinggi, TINGGI_ACUAN) / r.size.y
		if muat_lebar:
			skala_n = minf(skala_n, size.x / r.size.x)
		var px = _pusat_badan_x(texture) if pusat_badan else r.position.x + r.size.x / 2.0
		var tinggi_penuh = r.size.y * skala_n
		var atas = size.y / 2.0 - tinggi_penuh / 2.0
		var tujuan = Rect2(
			Vector2(size.x / 2.0 - (px - r.position.x) * skala_n, atas),
			Vector2(r.size.x * skala_n, tinggi_penuh))
		if pusat_badan:
			# Aksesori lebar tidak boleh keluar layar: geser seluruh gambar secukupnya ke dalam bingkai jendela.
			var batas_kiri = BATAS_TEPI - global_position.x
			var batas_kanan = get_viewport_rect().size.x - BATAS_TEPI - global_position.x
			if tujuan.end.x > batas_kanan:
				tujuan.position.x -= tujuan.end.x - batas_kanan
			if tujuan.position.x < batas_kiri:
				tujuan.position.x = batas_kiri
		draw_texture_rect_region(texture, tujuan, r)
		return
	if texture != null:
		var ukuran = texture.get_size()
		var skala = minf(size.x / ukuran.x, size.y / ukuran.y)
		var isi = ukuran * skala
		var area = Rect2((size - isi) / 2.0, isi)
		draw_texture_rect(texture, area, false)
		return
	var dasar = get_theme_color("font_color", "LabelSmall")
	var isian = Color(dasar, 0.22 if sorot else 0.10)
	var garis = Color(dasar, 0.60 if sorot else 0.30)
	# Karakter 16 x 32 satuan: kepala 8x8, badan 8x12, lengan 4x12, kaki 4x12.
	var u = minf(size.x / 16.0, size.y / 32.0)
	var asal = Vector2((size.x - 16.0 * u) / 2.0, (size.y - 32.0 * u) / 2.0)
	var bagian = [
		Rect2(4, 0, 8, 8), Rect2(4, 8, 8, 12), Rect2(0, 8, 4, 12),
		Rect2(12, 8, 4, 12), Rect2(4, 20, 4, 12), Rect2(8, 20, 4, 12),
	]
	for b in bagian:
		var r = Rect2(asal + b.position * u, b.size * u)
		draw_rect(r, isian, true)
		draw_rect(r, garis, false, 2.0)
	if tanda != "":
		var font = get_theme_font("font", "LabelSmall")
		var ukuran_font = 22
		var lebar = font.get_string_size(tanda, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran_font).x
		var pos = Vector2(asal.x + 8.0 * u - lebar / 2.0, asal.y + 14.0 * u + ukuran_font / 2.0)
		draw_string(font, pos, tanda, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran_font, garis)


static var _cache_kotak = {}


# Kotak piksel yang terisi (alpha > 0) di dalam gambar = badan karakter beserta aksesorinya.
static func _kotak_karakter(tex: Texture2D) -> Rect2:
	var kunci = tex.resource_path
	if kunci != "" and _cache_kotak.has(kunci):
		return _cache_kotak[kunci]
	var hasil = Rect2(Vector2.ZERO, tex.get_size())
	var img = tex.get_image()
	if img != null:
		var u = img.get_used_rect()
		if u.size.x > 0 and u.size.y > 0:
			hasil = Rect2(u)
	if kunci != "":
		_cache_kotak[kunci] = hasil
	return hasil


static var _cache_pusat = {}


# Titik tengah badan (sumbu x, piksel gambar) = median sebaran piksel terisi.
# Aksesori tipis seperti palu, drone, atau pesawat tidak menggeser median seperti kotak pembatas.
static func _pusat_badan_x(tex: Texture2D) -> float:
	var kunci = tex.resource_path
	if kunci != "" and _cache_pusat.has(kunci):
		return _cache_pusat[kunci]
	var r = _kotak_karakter(tex)
	var hasil = r.position.x + r.size.x / 2.0
	var img = tex.get_image()
	if img != null:
		var lebar = img.get_width()
		var hitung = PackedInt32Array()
		hitung.resize(lebar)
		var total = 0
		for y in range(int(r.position.y), int(r.end.y), 4):
			for x in range(int(r.position.x), int(r.end.x), 4):
				if img.get_pixel(x, y).a > 0.06:
					hitung[x] += 1
					total += 1
		if total > 0:
			var jumlah = 0
			for x in range(lebar):
				jumlah += hitung[x]
				if jumlah * 2 >= total:
					hasil = float(x)
					break
	if kunci != "":
		_cache_pusat[kunci] = hasil
	return hasil

