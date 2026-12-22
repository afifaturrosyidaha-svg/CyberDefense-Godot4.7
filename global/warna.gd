extends RefCounted
# Pembaca warna dari theme.tres (grup "Palette"): satu tempat untuk warna yang dipakai lewat kode,
# baik sebagai Color (modulate tombol) maupun kode hex untuk [color=#...] di dalam teks bbcode.
# Dipakai: const Warna = preload("res://global/warna.gd")
#   Warna.warna("hijau")   -> Color
#   Warna.hex("hijau")     -> "#5cc98a" (untuk ditaruh di dalam string bbcode)

const PATH = "res://theme.tres"
const GRUP = "Palette"

# Warna palet yang dipakai sebagai warna teks/garis; di tema terang digelapkan lewat Tema.konversi_teks().
# Warna lain (sorot_*, redup_*, penuh) dipakai sebagai modulate dan tidak diubah.
const WARNA_TEKS = ["hijau", "merah", "oranye", "abu", "pipa", "kunci", "teks_bukti", "ip"]

static var _theme: Theme = null


static func _muat() -> Theme:
	if _theme == null:
		_theme = load(PATH)
	return _theme


static func warna(nama: String) -> Color:
	var t = _muat()
	if t == null or not t.has_color(nama, GRUP):
		push_error("Warna '%s' tidak ada di grup %s pada %s" % [nama, GRUP, PATH])
		return Color.MAGENTA
	var c = t.get_color(nama, GRUP)
	if WARNA_TEKS.has(nama) and Tema.terang_aktif():
		return Tema.konversi_teks(c)
	return c


# Kode hex (mis. "#5cc98a") siap ditempel langsung di dalam string bbcode "[color=#...]".
static func hex(nama: String) -> String:
	return "#" + warna(nama).to_html(false)
