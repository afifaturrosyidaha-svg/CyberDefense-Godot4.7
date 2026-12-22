extends Control
# Panel kasus berbentuk buku: penjelasan -> soal + kode GDScript -> hasil.

signal selesai
signal ditutup
signal salah          # jawaban keliru (mengurangi Keamanan)

# Kata yang ditolak: bisa menyentuh komputer pemain, jaringan, atau memakan memori sampai game jatuh.
const TERLARANG = "\\b(while|for\\s+\\w+\\s+in\\s+\\d|range|OS|FileAccess|DirAccess|load|preload|Engine|ClassDB|Expression|GDScript|await|get_tree|ProjectSettings|ResourceLoader|ResourceSaver|DisplayServer|HTTPClient|HTTPRequest|TCPServer|StreamPeerTCP|UDPServer|Thread|Mutex|Semaphore|JavaClassWrapper|JavaScriptBridge|repeat|resize|call|callv|connect|get_script|set_script)\\b"

# Pagar langkah: kode pemain disisipi pengecekan di awal tiap fungsi dan tiap putaran for.
# Jika jumlah langkah melewati ANGGARAN_LANGKAH, kode dihentikan (tanpa hukuman Keamanan).
const ANGGARAN_LANGKAH = 20000
const PEMBUKA = "extends RefCounted\nvar _sisa = 0\nvar _habis = false\nfunc _cek():\n\t_sisa -= 1\n\tif _sisa < 0:\n\t\t_habis = true\n\treturn _habis\nfunc _kosong():\n\treturn null\n"
const PESAN_LAMA = "Kode berjalan terlalu lama. Kemungkinan ada perulangan atau pemanggilan fungsi yang tidak pernah berhenti."

var kasus: Dictionary
var isi: Control
var catatan = ""      # diisi peta: sisa Keamanan setelah salah

const TINTA = Color(0.16, 0.1, 0.07)
const KERTAS = Color(0.98, 0.95, 0.82)
const TEPI = Color(0.07, 0.05, 0.15)

# Tulisan tangan untuk isi buku (Caveat, lisensi OFL). Simbol yang tidak ada di font ini (▶ ◀) diambil dari font mono.
const FONT_TULIS = "res://assets/fonts/Caveat-Regular.ttf"
const FONT_TULIS_TEBAL = "res://assets/fonts/Caveat-Bold.ttf"
const FONT_KODE = "res://assets/fonts/JetBrainsMono-Regular.ttf"
const SKALA_TULIS = 1.3    # Caveat berukuran kecil, jadi dibesarkan agar enak dibaca

# Warna editor kode: mengikuti tema gelap IntelliJ.
const PENYOROT = preload("res://resources/penyorot_kode.tres")
const KODE_LATAR = Color("#1e1f22")
const KODE_TEKS = Color("#bcbec4")


static func _font(jalur: String) -> Font:
	if not ResourceLoader.exists(jalur):
		return null    # belum diimpor editor: pakai font tema saja
	var dasar := load(jalur) as Font
	if dasar == null:
		return null
	var v := FontVariation.new()
	v.base_font = dasar
	if ResourceLoader.exists(FONT_KODE):
		var kode := load(FONT_KODE) as Font
		if kode != null:
			var cadangan: Array[Font] = [kode]
			v.fallbacks = cadangan
	return v


func _ready():
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var latar = ColorRect.new()
	latar.color = Color(0.03, 0.06, 0.1, 0.85)
	add_child(latar)
	latar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func buka(data: Dictionary):
	kasus = data
	visible = true
	_halaman_penjelasan()


func tutup():
	visible = false
	ditutup.emit()


# ---------------------------------------------------------------- buku
func _kotak(warna: Color, garis := TEPI, tebal := 0, sudut := 8) -> StyleBoxFlat:
	var g = StyleBoxFlat.new()
	g.bg_color = warna
	g.border_color = garis
	g.set_border_width_all(tebal)
	g.set_corner_radius_all(sudut)
	g.set_content_margin_all(10)
	return g


func _gambar_tombol(nama: String, isi := 10) -> StyleBoxTexture:
	var g = StyleBoxTexture.new()
	g.texture = load("res://assets/ui/btn_%s.png" % nama)
	g.texture_margin_left = 30
	g.texture_margin_top = 27
	g.texture_margin_right = 30
	g.texture_margin_bottom = 29
	g.set_content_margin_all(isi)
	return g


func _bidang(gaya: StyleBoxFlat, x, y, w, h) -> Panel:
	var n = Panel.new()
	n.add_theme_stylebox_override("panel", gaya)
	_taruh(n, x, y, w, h)
	return n


func _taruh(n: Control, x, y, w, h):
	isi.add_child(n)
	n.position = Vector2(x, y)
	n.size = Vector2(w, h)


func _buku_baru():
	if isi:
		isi.queue_free()
	isi = Control.new()
	add_child(isi)
	# Ukuran dasar 1920 x 1080, ditaruh di tengah layar.
	isi.position = (get_viewport_rect().size - Vector2(1920, 1080)) / 2.0
	_bidang(_kotak(Color(0.93, 0.68, 0.36), TEPI, 7, 30), 50, 70, 1820, 960)
	_bidang(_kotak(Color(0.69, 0.43, 0.27), TEPI, 0, 24), 66, 84, 1788, 930)
	for x in [80, 960]:
		_bidang(_kotak(KERTAS, Color(0.93, 0.83, 0.55), 6, 22), x, 92, 880, 898)
	_bidang(_kotak(Color(0.93, 0.83, 0.55)), 954, 100, 12, 882)
	_taruh(_tombol("X", tutup), 1845, 20, 60, 50)


# Lembaran yang menyapu dari kanan ke kiri, seperti halaman dibalik.
func _balik():
	var lembar = _bidang(_kotak(Color(1.0, 0.97, 0.87), Color(0.85, 0.72, 0.45), 4, 16), 960, 92, 880, 898)
	var t = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(lembar, "size:x", 8.0, 0.18)
	t.tween_property(lembar, "position:x", 80.0, 0.18)
	t.parallel().tween_property(lembar, "size:x", 880.0, 0.18)
	t.tween_callback(lembar.queue_free)


func _tombol(teks: String, aksi: Callable) -> Button:
	var t = Button.new()
	t.text = teks
	t.focus_mode = Control.FOCUS_NONE
	# Gaya lembut: warna kertas tua dengan garis cokelat, senada dengan buku (bukan oranye terang).
	t.add_theme_stylebox_override("normal", _gambar_tombol("kertas", 12))
	t.add_theme_stylebox_override("hover", _gambar_tombol("kertas_hover", 12))
	t.add_theme_stylebox_override("pressed", _gambar_tombol("kertas_tekan", 12))
	t.add_theme_stylebox_override("hover_pressed", _gambar_tombol("kertas_tekan", 12))
	for warna in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.add_theme_color_override(warna, TINTA)
	var f = _font(FONT_TULIS_TEBAL)
	if f:
		t.add_theme_font_override("font", f)
		t.add_theme_font_size_override("font_size", 30)
	t.pressed.connect(aksi)
	return t


func _teks(teks: String, x, y, w, h, ukuran := 24) -> RichTextLabel:
	var l = RichTextLabel.new()
	l.text = teks
	var f = _font(FONT_TULIS)
	if f:
		l.add_theme_font_override("normal_font", f)
		ukuran = int(ukuran * SKALA_TULIS)
	l.add_theme_font_size_override("normal_font_size", ukuran)
	l.add_theme_color_override("default_color", TINTA)
	_taruh(l, x, y, w, h)
	return l


# ---------------------------------------------------------------- halaman 1: penjelasan
func _halaman_penjelasan():
	_buku_baru()
	_teks(kasus["judul"], 130, 130, 780, 60, 40)
	var cerita = ""
	for u in kasus["dialog"]:
		cerita += "%s: %s\n\n" % ["Kak Haechan" if u[0] == "H" else "Kamu", u[1]]
	_teks(cerita, 130, 220, 780, 700, 28)
	_teks("Penjelasan", 1010, 130, 780, 60, 34)
	_teks("%s\n\nTugasmu:\n%s\n\nDi halaman berikutnya, klik baris log yang mencurigakan, lalu perbaiki kodenya." % [kasus["penjelasan"], kasus["tugas"]], 1010, 220, 780, 640, 28)
	_taruh(_tombol("Halaman berikutnya ▶", func():
		_halaman_soal()
		_balik()
	), 1470, 895, 340, 60)


# ---------------------------------------------------------------- halaman 2: soal + kode
func _halaman_soal():
	_buku_baru()
	_teks("1. Klik baris yang mencurigakan", 130, 130, 780, 44, 30)
	var pilihan: Array[Button] = []
	for i in kasus["log"].size():
		var b = Button.new()
		b.text = kasus["log"][i]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var fl = _font(FONT_KODE)
		if fl:
			b.add_theme_font_override("font", fl)
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_stylebox_override("normal", _gambar_tombol("kertas", 10))
		b.add_theme_stylebox_override("hover", _gambar_tombol("kertas_hover", 10))
		b.add_theme_stylebox_override("pressed", _gambar_tombol("kertas_merah_tekan", 10))
		b.add_theme_stylebox_override("hover_pressed", _gambar_tombol("kertas_merah_tekan", 10))
		for warna in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(warna, TINTA)
		_taruh(b, 130, 190 + i * 62, 780, 52)
		pilihan.append(b)
	_teks("2. " + kasus["tugas"], 130, 590, 780, 300, 26)

	var editor = CodeEdit.new()
	editor.text = kasus["kode"]
	editor.gutters_draw_line_numbers = true
	editor.indent_automatic = true
	editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	editor.syntax_highlighter = PENYOROT
	editor.highlight_current_line = true
	editor.auto_brace_completion_enabled = true
	editor.auto_brace_completion_highlight_matching = true
	_taruh(editor, 1000, 130, 800, 480)
	# Gaya dipasang setelah editor masuk pohon supaya tidak ikut dibalik oleh Tema saat mode terang
	# (editor sengaja tetap gelap di kedua tema, seperti IDE).
	_gaya_editor(editor)
	var pesan = _teks("Bahasa: GDScript. Indentasi pakai tombol Tab.", 1000, 710, 800, 250, 22)
	_taruh(_tombol("Petunjuk", func(): pesan.text = kasus["petunjuk"]), 1000, 630, 200, 56)
	_taruh(_tombol("Ulangi kode", func(): editor.text = kasus["kode"]), 1220, 630, 240, 56)
	_taruh(_tombol("Jalankan", func():
		var dipilih = []
		for i in pilihan.size():
			if pilihan[i].button_pressed:
				dipilih.append(i)
		if dipilih != kasus["bukti"]:
			salah.emit()
			pesan.text = "Bukti di halaman kiri belum tepat. " + catatan
			return
		var galat = periksa(editor.text, kasus)
		if galat == "":
			_halaman_hasil()
			_balik()
			return
		pesan.text = galat
		# Hanya hasil tes yang salah yang dihukum, bukan salah ketik.
		if galat.begins_with("Tes gagal"):
			salah.emit()
			pesan.text += "\n" + catatan
	), 1560, 630, 240, 56)
	_taruh(_tombol("◀ Penjelasan", func():
		_halaman_penjelasan()
		_balik()
	), 130, 895, 260, 60)


func _gaya_editor(editor: CodeEdit):
	var latar = _kotak(KODE_LATAR, Color("#43454a"), 2, 10)
	latar.set_content_margin_all(12)
	editor.add_theme_stylebox_override("normal", latar)
	editor.add_theme_stylebox_override("focus", latar)
	editor.add_theme_color_override("font_color", KODE_TEKS)
	editor.add_theme_color_override("caret_color", Color("#ced0d6"))
	editor.add_theme_color_override("line_number_color", Color("#6f737a"))
	editor.add_theme_color_override("current_line_color", Color("#26282e"))
	editor.add_theme_color_override("selection_color", Color(0.2, 0.36, 0.65, 0.45))
	editor.add_theme_font_size_override("font_size", 22)
	editor.add_theme_constant_override("line_spacing", 6)
	var fk = _font(FONT_KODE)
	if fk:
		editor.add_theme_font_override("font", fk)


# ---------------------------------------------------------------- halaman 3: hasil
func _halaman_hasil():
	_buku_baru()
	_teks("Kasus beres!", 130, 130, 780, 60, 40)
	_teks("Kak Haechan: Bukti tepat dan kodemu lulus semua tes.", 130, 220, 780, 600, 30)
	_teks("Yang dipelajari", 1010, 130, 780, 60, 34)
	_teks(kasus["penjelasan"], 1010, 220, 780, 600, 30)
	_taruh(_tombol("Tutup buku", _beres), 1550, 895, 260, 60)


# Mengembalikan "" jika lulus, atau pesan kesalahan.
static func periksa(kode: String, data: Dictionary) -> String:
	var saring = RegEx.create_from_string(TERLARANG)
	var temu = saring.search(kode)
	if temu:
		return "Perintah '%s' tidak diizinkan di latihan ini." % temu.get_string()
	var pagar = _pasang_pagar(kode)
	if pagar.has("galat"):
		return pagar["galat"]
	var skrip = GDScript.new()
	# Pembuka memakai indentasi yang sama dengan kode pemain (Godot menolak campuran Tab dan spasi).
	skrip.source_code = PEMBUKA.replace("\t", pagar["satuan"]) + pagar["kode"]
	if skrip.reload() != OK:
		return "Kode belum bisa dijalankan. Cek ejaan, tanda kurung, titik dua, dan indentasi."
	var objek = skrip.new()
	if not objek.has_method(data["fungsi"]):
		return "Fungsi %s tidak ditemukan. Jangan ubah namanya." % data["fungsi"]
	for t in data["tes"]:
		objek.set("_sisa", ANGGARAN_LANGKAH)
		objek.set("_habis", false)
		var hasil = objek.callv(data["fungsi"], t[0].duplicate(true))
		if objek.get("_habis"):
			return PESAN_LAMA
		if typeof(hasil) != typeof(t[1]) or hasil != t[1]:
			return "Tes gagal.\nMasukan: %s\nHarapan: %s\nHasil kodemu: %s" % [str(t[0]), str(t[1]), str(hasil)]
	return ""


# Menyisipkan pengecekan langkah ke awal tiap "func nama" dan tiap "for". Mengembalikan {"kode", "satuan"} atau {"galat"}.
static func _pasang_pagar(kode: String) -> Dictionary:
	var rx_func = RegEx.create_from_string("^\\s*(static\\s+)?func\\s+\\w+")
	var rx_for = RegEx.create_from_string("^\\s*for\\s")
	var rx_void = RegEx.create_from_string("->\\s*void")
	var satuan = "    " if RegEx.create_from_string("(?m)^ +\\S").search(kode) else "\t"
	var baris = kode.split("\n")
	var hasil: PackedStringArray = []
	for i in baris.size():
		var b = baris[i]
		var jenis = ""
		if rx_func.search(b):
			jenis = "func"
		elif rx_for.search(b):
			jenis = "for"
		if jenis == "":
			hasil.append(b)
			continue
		var pos = _titik_dua_kepala(b)
		if pos < 0:
			return {"galat": "Tulis baris '%s' dalam satu baris saja, lengkap sampai tanda titik dua." % jenis}
		var kepala = b.substr(0, pos + 1)
		var sisa = b.substr(pos + 1).strip_edges()
		var indent_kepala = b.substr(0, b.length() - b.strip_edges(true, false).length())
		var cek = "if _cek(): break"
		if jenis == "func":
			if rx_void.search(kepala) or kepala.find("->") < 0:
				cek = "if _cek(): return"
			else:
				cek = "if _cek(): return _kosong()"
		if sisa != "" and not sisa.begins_with("#"):
			# Badan satu baris: pecah jadi kepala, pengecekan, lalu badan.
			var dalam = indent_kepala + satuan
			hasil.append(kepala)
			hasil.append(dalam + cek)
			hasil.append(dalam + sisa)
			continue
		hasil.append(b)
		# Badan di baris berikutnya: ikuti indentasi baris pertama yang berisi kode.
		for j in range(i + 1, baris.size()):
			var n = baris[j].strip_edges()
			if n == "" or n.begins_with("#"):
				continue
			var indent_badan = baris[j].substr(0, baris[j].length() - baris[j].strip_edges(true, false).length())
			if indent_badan.length() > indent_kepala.length():
				hasil.append(indent_badan + cek)
			break
	return {"kode": "\n".join(hasil), "satuan": satuan}


# Posisi titik dua yang menutup kepala func/for (di luar tanda kurung, string, dan komentar); -1 jika tidak ada.
static func _titik_dua_kepala(b: String) -> int:
	var dalam = 0
	var kutip = ""
	var i = 0
	while i < b.length():
		var c = b[i]
		if kutip != "":
			if c == "\\":
				i += 1
			elif c == kutip:
				kutip = ""
		elif c == "\"" or c == "'":
			kutip = c
		elif c == "#":
			return -1
		elif c in "([{":
			dalam += 1
		elif c in ")]}":
			dalam -= 1
		elif c == ":" and dalam == 0:
			return i
		i += 1
	return -1


func _beres():
	visible = false
	selesai.emit()
