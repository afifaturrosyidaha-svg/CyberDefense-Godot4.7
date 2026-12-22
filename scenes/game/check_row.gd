extends PanelContainer
# Satu baris log pada soal "pilih_banyak" (Tandai Log). Tampil seperti baris tabel log monospace:
#   [x]  3)  02:13:07  admin login sukses dari 192.0.2.44
# Kolom diberi warna ringan: nomor dan waktu abu-abu, host dan IP biru, tujuan setelah tanda → oranye.
# Baris yang dicentang diberi latar dan garis kiri oranye. Setelah jawaban dikirim, tandai() mengganti
# latar sesuai status (tepat, salah, terlewat, redup) dan menambahkan label status di ujung baris.
# Antarmukanya sengaja mirip CheckBox (button_pressed, toggled) supaya question_screen.gd tetap sederhana.

signal toggled(pressed)

const Warna = preload("res://global/warna.gd")

# Satu oktet IP (0-255). Mencegah angka berformat "2.480.000.000 B" (ukuran data) ikut diwarnai sebagai IP.
const OKTET = "(?:25[0-5]|2[0-4]\\d|1?\\d?\\d)"

const STATUS_WARNA = {"tepat": "hijau", "salah": "merah", "terlewat": "kunci"}

var button_pressed = false:
	set(nilai):
		if nilai == button_pressed:
			return
		button_pressed = nilai
		_segarkan()
		toggled.emit(nilai)

var _no = 0
var _teks = ""
var _lebar_waktu = 0
var _status = ""
var _label_status = ""
var _hover = false

@onready var isi: RichTextLabel = %Isi


func _ready():
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	_segarkan()


# lebar_waktu: lebar kolom waktu terpanjang di antara semua baris (lihat lebar_kolom_waktu), supaya kolom sejajar.
func siapkan(no, teks, lebar_waktu):
	_no = int(no)
	_teks = str(teks)
	_lebar_waktu = lebar_waktu
	if is_node_ready():
		_segarkan()


# status: "tepat" | "salah" | "terlewat" | "redup" (baris normal yang benar dibiarkan).
func tandai(status, label = ""):
	_status = status
	_label_status = label
	_hover = false
	_segarkan()


# Lebar kolom waktu terpanjang ("09:05" = 5, "10:00:01" = 8); 0 kalau tidak ada baris yang berawalan jam.
static func lebar_kolom_waktu(baris: Array) -> int:
	var lebar = 0
	var re = RegEx.create_from_string("^(\\d{1,2}:\\d{2}(?::\\d{2})?)\\s+")
	for b in baris:
		var m = re.search(str(b["teks"]))
		if m != null:
			lebar = maxi(lebar, m.get_string(1).length())
	return lebar


func _gui_input(event):
	if _status != "":
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		button_pressed = not button_pressed
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		button_pressed = not button_pressed


func _draw():
	if has_focus() and _status == "":
		var sb = StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_border_width_all(2)
		sb.border_color = Warna.warna("oranye")
		sb.set_corner_radius_all(6)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))


func _on_hover(masuk):
	_hover = masuk
	_segarkan_gaya()


func _segarkan():
	if isi == null:
		return
	isi.text = _bangun_teks()
	_segarkan_gaya()


func _segarkan_gaya():
	var bg = Tema.putih(0.03)
	var garis = Tema.putih(0.08)
	modulate = Color.WHITE
	if STATUS_WARNA.has(_status):
		var w = Warna.warna(STATUS_WARNA[_status])
		bg = Color(w.r, w.g, w.b, 0.16)
		garis = w
	elif _status == "redup":
		modulate = Warna.warna("sorot_redup")
	elif button_pressed:
		var o = Warna.warna("oranye")
		bg = Color(o.r, o.g, o.b, 0.16)
		garis = o
	elif _hover:
		bg = Tema.putih(0.07)
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = garis
	sb.border_width_left = 4
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	add_theme_stylebox_override("panel", sb)
	queue_redraw()


func _bangun_teks() -> String:
	var abu = Warna.hex("abu")
	var t = ""
	if _status == "":
		if button_pressed:
			t += "[color=%s][b][lb]x[rb][/b][/color]" % Warna.hex("oranye")
		else:
			t += "[color=%s][lb] [rb][/color]" % abu
	else:
		t += "[color=%s][lb]%s[rb][/color]" % [abu, "x" if button_pressed else " "]
	t += "  [color=%s]%s[/color]  " % [abu, ("%d)" % _no).lpad(3)]
	t += _format_isi(_teks, _lebar_waktu)
	if _label_status != "":
		var warna = Warna.hex(STATUS_WARNA[_status]) if STATUS_WARNA.has(_status) else abu
		t += "   [color=%s][b]%s[/b][/color]" % [warna, _esc(_label_status)]
	return t


# Waktu abu-abu (dirapatkan ke lebar kolom), host dan IP biru, tujuan setelah "→" oranye.
func _format_isi(teks: String, lebar_waktu: int) -> String:
	var abu = Warna.hex("abu")
	var waktu = ""
	var sisa = teks
	var m_waktu = RegEx.create_from_string("^(\\d{1,2}:\\d{2}(?::\\d{2})?)\\s+").search(teks)
	if m_waktu != null:
		waktu = m_waktu.get_string(1)
		sisa = teks.substr(m_waktu.get_end())
	var hasil = ""
	if lebar_waktu > 0:
		hasil += "[color=%s]%s[/color]  " % [abu, waktu.rpad(lebar_waktu)]
	var pola = RegEx.create_from_string("(→\\s+)(\\S+)|\\b(%s(?:\\.%s){3})\\b(?!\\.\\d)|\\b([A-Z]{2,}-[A-Z0-9]{2,})\\b" % [OKTET, OKTET])
	var pos = 0
	for m in pola.search_all(sisa):
		hasil += _esc(sisa.substr(pos, m.get_start() - pos))
		if m.get_string(2) != "":
			hasil += _esc(m.get_string(1)) + "[color=%s]%s[/color]" % [Warna.hex("oranye"), _esc(m.get_string(2))]
		else:
			hasil += "[color=%s]%s[/color]" % [Warna.hex("ip"), _esc(m.get_string())]
		pos = m.get_end()
	hasil += _esc(sisa.substr(pos))
	return hasil


func _esc(teks) -> String:
	return str(teks).replace("[", "[lb]")
