extends Node
# Tema tampilan: terang atau gelap (disimpan di progres.json -> pengaturan.tema).
# theme.tres adalah tema gelap bawaan. Tema terang dibuat otomatis dari tema gelap saat pertama dibutuhkan
# (warna dibalik secara terukur), sehingga semua layar ikut berganti tanpa perlu menyalin theme.tres.
# Yang disesuaikan di luar theme.tres:
#   - gaya panel/tombol dan warna teks yang dipasang langsung di scene (lewat node_added, bisa dipulihkan ke gelap)
#   - warna lewat kode: pakai Tema.konversi_teks(warna) untuk teks dan Tema.putih(alpha) untuk lapisan transparan
#   - warna palet di Warna.warna()/Warna.hex() sudah otomatis mengikuti tema
# Pergantian tema: Progres.set_tema(mode) lalu Tema.terapkan(). Sinyal `berubah` dikirim setelah tema diterapkan.

signal berubah

const BAHAN_KUNCI = preload("res://resources/bahan_badge_kunci.tres")
const MODE_TERANG = "terang"
const MODE_GELAP = "gelap"
const PATH_TEMA_GELAP = "res://theme.tres"
const LATAR_GELAP = Color(0.063, 0.063, 0.071, 1)
const LATAR_TERANG = Color(0.957, 0.953, 0.945, 1)
const META_GAYA = "_tema_asli"
const GAYA_OVERRIDE = ["panel", "normal", "hover", "pressed", "hover_pressed", "disabled", "focus", "fill", "background",
	"grabber", "grabber_area", "grabber_area_highlight", "scroll", "slider"]
const WARNA_OVERRIDE = ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color",
	"default_color"]

var _gelap: Theme = null
var _terang: Theme = null
var _terang_aktif = false


func _ready():
	_gelap = load(PATH_TEMA_GELAP)
	get_tree().node_added.connect(_node_baru)
	terapkan()


func terang_aktif() -> bool:
	return Progres.tema() == MODE_TERANG


# Pasang tema sesuai pilihan saat ini ke seluruh game, termasuk layar yang sedang terbuka.
func terapkan():
	_terang_aktif = terang_aktif()
	get_tree().root.theme = _tema_terang() if _terang_aktif else _gelap
	RenderingServer.set_default_clear_color(LATAR_TERANG if _terang_aktif else LATAR_GELAP)
	_sesuaikan_pohon(get_tree().root)
	# Badge terkunci: di latar terang dibuat lebih gelap dan tidak tembus pandang.
	BAHAN_KUNCI.set_shader_parameter("abu", 0.35 if _terang_aktif else 0.62)
	BAHAN_KUNCI.set_shader_parameter("alfa", 1.0 if _terang_aktif else 0.75)
	berubah.emit()


# ---------------------------------------------------------------- konversi warna (HSV)

# Lapisan putih transparan (sorotan/hover di tema gelap) menjadi lapisan hitam di tema terang.
func putih(alpha: float) -> Color:
	return Color(0, 0, 0, alpha) if _terang_aktif else Color(1, 1, 1, alpha)


# Warna teks: abu-abu dibalik (terang jadi gelap), warna cerah (aksen) digelapkan agar terbaca di latar terang.
func konversi_teks(c: Color) -> Color:
	if c.s < 0.15:
		var v = clampf(1.0 - c.v, 0.05, 0.95)
		if v > 0.25:
			v *= 0.85    # abu-abu sedang (teks redup) digelapkan sedikit agar kontras di latar terang cukup
		return Color.from_hsv(c.h, c.s, v, c.a)
	if c.v > 0.6:
		return Color.from_hsv(c.h, minf(c.s * 1.1, 1.0), c.v * 0.58, c.a)
	return c


# Warna isi panel/tombol: yang gelap menjadi sangat terang (urutan gelap-ke-terang dipertahankan), aksen cerah tetap.
func konversi_isi(c: Color) -> Color:
	if c.s < 0.15 and c.v >= 0.9 and c.a < 0.6:
		return Color(0, 0, 0, c.a)
	if c.v < 0.5:
		return Color.from_hsv(c.h, c.s * 0.35, 0.90 + 0.2 * c.v, c.a)
	return c


# Warna garis tepi: yang gelap menjadi abu-abu terang agar tetap terlihat pada latar terang.
func konversi_garis(c: Color) -> Color:
	if c.s < 0.15 and c.v >= 0.9 and c.a < 0.95:
		return Color(0, 0, 0, c.a)
	if c.v < 0.5:
		return Color.from_hsv(c.h, c.s * 0.5, 1.0 - c.v, c.a)
	return c


func _balik_stylebox(sb: StyleBoxFlat, asli: Array):
	sb.bg_color = konversi_isi(asli[0])
	sb.border_color = konversi_garis(asli[1])
	sb.shadow_color = Color(asli[2].r, asli[2].g, asli[2].b, asli[2].a * 0.5)


# ---------------------------------------------------------------- tema terang

func _tema_terang() -> Theme:
	if _terang == null:
		_terang = _bangun_terang()
	return _terang


func _bangun_terang() -> Theme:
	# Salinan dangkal: warna disalin, gaya (StyleBox) diganti salinan baru supaya tema gelap tidak ikut berubah.
	var t: Theme = _gelap.duplicate()
	var salinan = {}    # id StyleBox asli -> salinan terbalik (gaya yang dipakai banyak tipe tetap berbagi satu salinan)
	for tipe in t.get_type_list():
		if tipe == "Palette":
			continue    # palet dibaca lewat Warna (ada yang dipakai sebagai modulate, jangan dibalik)
		for nama in t.get_color_list(tipe):
			t.set_color(nama, tipe, konversi_teks(t.get_color(nama, tipe)))
		for nama in t.get_stylebox_list(tipe):
			var sb = t.get_stylebox(nama, tipe)
			if sb is StyleBoxTexture:
				# Tombol bergambar: pakai berkas versi terang kalau ada (btn_ghost.png -> btn_ghost_terang.png).
				var terang = _jalur_terang(sb.texture.resource_path)
				if ResourceLoader.exists(terang):
					var kt: StyleBoxTexture = sb.duplicate()
					kt.texture = load(terang)
					t.set_stylebox(nama, tipe, kt)
				continue
			if not (sb is StyleBoxFlat):
				continue
			var id = sb.get_instance_id()
			if not salinan.has(id):
				var k: StyleBoxFlat = sb.duplicate()
				_balik_stylebox(k, [sb.bg_color, sb.border_color, sb.shadow_color])
				salinan[id] = k
			t.set_stylebox(nama, tipe, salinan[id])
	return t


func _jalur_terang(jalur: String) -> String:
	var dasar = jalur.get_basename()
	for akhir in ["_hover", "_tekan"]:
		if dasar.ends_with(akhir):
			return dasar.trim_suffix(akhir) + "_terang" + akhir + ".png"
	return dasar + "_terang.png"


# ---------------------------------------------------------------- penyesuaian override di scene

func _node_baru(n: Node):
	if n is Control:
		_sesuaikan(n)


func _sesuaikan_pohon(n: Node):
	if n is Control:
		_sesuaikan(n)
	for anak in n.get_children():
		_sesuaikan_pohon(anak)


# Gaya dan warna yang dipasang langsung pada node (theme_override_*) tidak ikut berganti bersama tema,
# jadi dibalik di sini. Nilai asli disimpan sebagai meta supaya bisa dikembalikan ke tema gelap.
func _sesuaikan(c: Control):
	if c.has_meta("tema_tetap"):
		return
	for nama in GAYA_OVERRIDE:
		if c.has_theme_stylebox_override(nama):
			var sb = c.get_theme_stylebox(nama)
			if sb is StyleBoxFlat:
				_sinkron_stylebox(sb)
			elif sb is StyleBoxTexture:
				_sinkron_gambar(sb)
	for nama in WARNA_OVERRIDE:
		if c.has_theme_color_override(nama):
			var kunci = "_tema_warna_" + nama
			if not c.has_meta(kunci):
				if not _terang_aktif:
					continue
				c.set_meta(kunci, c.get_theme_color(nama))
			var asli: Color = c.get_meta(kunci)
			c.add_theme_color_override(nama, konversi_teks(asli) if _terang_aktif else asli)


# Gaya bergambar yang dipasang di scene: tukar ke berkas versi terang, kembalikan di tema gelap.
func _sinkron_gambar(sb: StyleBoxTexture):
	if not sb.has_meta(META_GAYA):
		if not _terang_aktif:
			return
		sb.set_meta(META_GAYA, sb.texture)
	var asli: Texture2D = sb.get_meta(META_GAYA)
	var terang = _jalur_terang(asli.resource_path)
	sb.texture = load(terang) if _terang_aktif and ResourceLoader.exists(terang) else asli


func _sinkron_stylebox(sb: StyleBoxFlat):
	if not sb.has_meta(META_GAYA):
		if not _terang_aktif:
			return
		sb.set_meta(META_GAYA, [sb.bg_color, sb.border_color, sb.shadow_color])
	var asli: Array = sb.get_meta(META_GAYA)
	if _terang_aktif:
		_balik_stylebox(sb, asli)
	else:
		sb.bg_color = asli[0]
		sb.border_color = asli[1]
		sb.shadow_color = asli[2]
