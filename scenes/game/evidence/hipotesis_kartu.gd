extends PanelContainer
# Kartu hipotesis di bagian atas bukti soal "Tandai Log" (Threat Hunter): label HIPOTESIS dengan ikon kaca
# pembesar, isi hipotesis berukuran besar, catatan kecil (mis. jenis log), dan kalimat pemandu.
# Teks tetap (label dan kalimat pemandu) ada di data/teks_ui.json, grup "evidence".

const TeksUI = preload("res://global/teks_ui.gd")
const Warna = preload("res://global/warna.gd")

@onready var judul: Label = %Judul
@onready var teks: RichTextLabel = %Teks
@onready var catatan: RichTextLabel = %Catatan
@onready var pemandu: Label = %Pemandu


func _ready():
	var oranye = Warna.warna("oranye")
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(oranye.r, oranye.g, oranye.b, 0.08)
	sb.border_color = oranye
	sb.border_width_left = 4
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	add_theme_stylebox_override("panel", sb)
	var ev = TeksUI.data()["evidence"]
	judul.text = ev["hipotesis_label"]
	judul.add_theme_color_override("font_color", oranye)
	pemandu.text = ev["hipotesis_pemandu"]


# bb dan catatan_bb: teks bbcode yang sudah aman (hasil Istilah.tandai), jadi istilah glosarium tetap bertooltip.
func isi(bb, catatan_bb = ""):
	teks.text = bb
	catatan.text = catatan_bb
	catatan.visible = catatan_bb != ""


# Arti istilah "Hipotesis" tampil sebagai tooltip pada label kartu.
func set_arti(arti):
	if arti == "":
		return
	judul.mouse_filter = Control.MOUSE_FILTER_STOP
	judul.tooltip_text = TeksUI.data()["layar_soal"]["apa_artinya"] + "\n" + arti
