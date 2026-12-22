extends RefCounted
# Panel bukti bergaya konsol SIEM untuk SEMUA peran (t1, t2, ih, th, de, ti, fr, sm) dan semua tipe soal.
# Isi dibangun otomatis dari data soal (skenario dan, kalau ada, field metrik):
#   // tip dari Kak Haechan: ...            (tip pendek per peran)
#   SecurityAlerts                          (nama tabel per peran)
#   | where kasus_id == "T1-L1-Q1"          (query dari id soal dan judul level; soal pilih_banyak tanpa kasus_id,
#   | ditandai 3 baris                       dan diganti penghitung baris yang sedang dicentang)
#   | where level == "Hari Pertama"
#   ▪ 4 baris bukti dikembalikan
#   [tabel timestamp | kejadian]            (baris skenario berawalan jam, mis. "09:12 ...")
#   [detail log]                            (baris skenario lain)
#   [kartu hipotesis]                       (soal pilih_banyak: pengganti detail log, lihat _bangun_hipotesis)
#   [kartu metrik]                          (field "metrik" pada soal, tampil setelah semua baris skenario)
#       "metrik": {"judul": "dashboard bulan ini",
#                  "kartu": [{"label": "MTTR", "nilai": "naik dari 5 ke 9 jam"}, {"label": "Alert", "nilai": "naik 40%"}]}
#       judul boleh dihilangkan; nilai boleh dihilangkan (kartu hanya berisi label).
# IP dan nama host diberi warna biru. Kata glosarium tetap bertooltip karena teks yang
# masuk sudah diproses Istilah.tandai.
#
# Bagian yang selalu ada (tip, query, jumlah baris) adalah node di question_screen.tscn; teksnya
# dibuat oleh teks_tip / teks_query / teks_info. Fungsi bangun() hanya membuat baris bukti,
# memakai scene kecil di scenes/game/evidence/. Nama tabel dan tip per peran ada di data/teks_ui.json.

const TeksUI = preload("res://global/teks_ui.gd")
const Warna = preload("res://global/warna.gd")
const RICH_LOG = preload("res://scenes/game/evidence/rich_log.tscn")
const SECTION_TITLE = preload("res://scenes/game/evidence/section_title.tscn")
const LOG_PANEL = preload("res://scenes/game/evidence/log_panel.tscn")
const WAKTU_TABLE = preload("res://scenes/game/evidence/waktu_table.tscn")
const WAKTU_ROW = preload("res://scenes/game/evidence/waktu_row.tscn")
const SEPARATOR_DIM = preload("res://scenes/game/evidence/separator_dim.tscn")
const METRIK_FLOW = preload("res://scenes/game/evidence/metrik_flow.tscn")
const METRIK_KARTU = preload("res://scenes/game/evidence/metrik_kartu.tscn")
const HIPOTESIS_KARTU = preload("res://scenes/game/evidence/hipotesis_kartu.tscn")

const SUMBER_BAWAAN = {"db": "bukti", "tabel": "Evidence", "tip": "baca buktinya dengan teliti."}


static func _sumber(role_id) -> Dictionary:
	return TeksUI.data().get("sumber", {}).get(role_id, SUMBER_BAWAAN)


static func nama_db(role_id) -> String:
	return str(_sumber(role_id)["db"])


static func teks_tip(role_id) -> String:
	return "[i][color=%s]%s[/color][/i]" % [Warna.hex("hijau"), TeksUI.data()["evidence"]["tip_mentor"] % _esc(_sumber(role_id)["tip"])]


# ditandai: khusus soal "pilih_banyak" (jumlah baris log yang sedang dicentang, diperbarui langsung).
static func teks_query(role_id, soal: Dictionary, level_judul, ditandai = 0) -> String:
	return _query(_sumber(role_id)["tabel"], soal, level_judul, soal.get("skenario", []), ditandai)


static func teks_info(soal: Dictionary) -> String:
	return TeksUI.data()["evidence"]["info_baris"] % soal.get("skenario", []).size()


# Soal "pilih_banyak" tidak punya baris bukti dari skenario (isinya ada di daftar log), jadi
# teks "N baris bukti dikembalikan" disembunyikan supaya tidak bertentangan dengan jumlah baris log.
static func tampilkan_info(soal: Dictionary) -> bool:
	return str(soal.get("tipe", "")) != "pilih_banyak"


# Baris skenario yang ditampilkan (dan dicari istilahnya). Untuk soal "pilih_banyak", baris pertama berbentuk
# "Hipotesis: isi hipotesis. Catatan:" dipecah menjadi isi hipotesis (+ catatan bila ada), karena kata
# "Hipotesis" dan tanda titik dua sudah diwakili label kartu hipotesis.
static func skenario_tampil(soal: Dictionary) -> Array:
	var mentah: Array = soal.get("skenario", [])
	if str(soal.get("tipe", "")) != "pilih_banyak" or mentah.is_empty():
		return mentah
	var hasil = []
	var pecah = pecah_hipotesis(str(mentah[0]))
	hasil.append(pecah["inti"])
	if pecah["catatan"] != "":
		hasil.append(pecah["catatan"])
	for i in range(1, mentah.size()):
		hasil.append(mentah[i])
	return hasil


static func pecah_hipotesis(teks: String) -> Dictionary:
	var t = _re("(?i)^\\s*hipotesis\\s*:\\s*").sub(teks, "").strip_edges()
	while t.ends_with(":"):
		t = t.substr(0, t.length() - 1).strip_edges()
	var inti = t
	var catatan = ""
	var idx = t.find(". ")
	if idx > 0:
		inti = t.substr(0, idx)
		catatan = t.substr(idx + 2).strip_edges()
	return {"inti": inti, "catatan": catatan}


# box        : VBoxContainer tempat baris bukti ditambahkan (EvidenceBox di question_screen.tscn)
# soal       : Dictionary satu soal dari bank soal
# baris_bb   : teks skenario yang sudah aman untuk bbcode dan bertooltip (Istilah.tandai), searah dengan soal["skenario"]
# judul_blok : judul kotak untuk baris non-waktu ("detail log", "konteks", "hipotesis")
static func bangun(box: VBoxContainer, soal: Dictionary, baris_bb: Array, judul_blok: String) -> void:
	if str(soal.get("tipe", "")) == "pilih_banyak":
		_bangun_hipotesis(box, baris_bb)
		return
	var mentah: Array = soal.get("skenario", [])
	var waktu_rows: Array = []   # [{waktu, bb}]
	var teks_rows: Array = []    # bbcode
	for i in range(mentah.size()):
		var s: String = str(mentah[i])
		var bb: String = str(baris_bb[i]) if i < baris_bb.size() else _esc(s)
		var m = _re("^(\\d{1,2}:\\d{2}(?::\\d{2})?)\\s+(.*)$").search(s)
		if m != null:
			_alirkan_teks(box, teks_rows, judul_blok)
			var m_bb = _re("^(\\d{1,2}:\\d{2}(?::\\d{2})?)\\s+").search(bb)
			var isi = bb.substr(m_bb.get_end()) if m_bb != null else bb
			waktu_rows.append({"waktu": m.get_string(1), "bb": isi})
		else:
			_alirkan_waktu(box, waktu_rows)
			teks_rows.append(bb)
	_alirkan_waktu(box, waktu_rows)
	_alirkan_teks(box, teks_rows, judul_blok)
	_bangun_metrik(box, soal.get("metrik", {}))


# ---------------------------------------------------------------- bagian-bagian

static func _query(tabel, soal, level_judul, mentah, ditandai = 0) -> String:
	var warna_pipa = Warna.hex("pipa")
	var warna_kunci = Warna.hex("kunci")
	var warna_teks = Warna.hex("teks_bukti")
	var pipa = "[color=%s]|[/color]" % warna_pipa
	var kunci = "[color=%s]%%s[/color]" % warna_kunci
	var baris = []
	baris.append("[b]%s[/b]" % tabel)
	var tipe = str(soal.get("tipe", ""))
	# Soal pilih_banyak: nomor kasus sudah ada di judul soal, jadi baris kasus_id dihilangkan.
	if tipe != "pilih_banyak":
		baris.append("%s %s kasus_id [color=%s]==[/color] [color=%s]\"%s\"[/color]" % [pipa, kunci % "where", warna_kunci, warna_teks, _esc(str(soal.get("id", "")).to_upper())])
	baris.append("%s %s level [color=%s]==[/color] [color=%s]\"%s\"[/color]" % [pipa, kunci % "where", warna_kunci, warna_teks, _esc(level_judul)])
	if tipe == "urutkan":
		baris.append("%s %s waktu_acak" % [pipa, kunci % "sort by"])
	elif tipe == "pilih_banyak":
		var teks_ev = TeksUI.data()["evidence"]
		baris.append("%s %s [color=%s]%s[/color]" % [pipa, kunci % teks_ev["ditandai"], warna_teks, teks_ev["ditandai_nilai"] % ditandai])
	else:
		for s in mentah:
			if _re("^\\d{1,2}:\\d{2}").search(str(s)) != null:
				baris.append("%s %s timestamp [color=%s]asc[/color]" % [pipa, kunci % "sort by", warna_teks])
				break
	return "\n".join(baris)


static func _alirkan_waktu(box, rows: Array) -> void:
	if rows.is_empty():
		return
	var tabel = WAKTU_TABLE.instantiate()
	box.add_child(tabel)
	var v = tabel.get_node("%Box")
	for i in range(rows.size()):
		var h = WAKTU_ROW.instantiate()
		h.get_node("%Waktu").text = rows[i]["waktu"]
		h.add_child(_rich(_warnai(str(rows[i]["bb"]))))
		v.add_child(h)
		if i < rows.size() - 1:
			v.add_child(SEPARATOR_DIM.instantiate())
	rows.clear()


static func _alirkan_teks(box, rows: Array, judul_blok: String) -> void:
	if rows.is_empty():
		return
	_tambah_judul(box, judul_blok)
	var panel = LOG_PANEL.instantiate()
	box.add_child(panel)
	var gabung = []
	for r in rows:
		gabung.append(_warnai(str(r)))
	panel.get_node("%Isi").text = "\n".join(gabung)
	rows.clear()


# Soal "pilih_banyak": hipotesis tampil sebagai kartu di bagian atas bukti. baris_bb searah dengan skenario_tampil():
# elemen pertama isi hipotesis, sisanya catatan.
static func _bangun_hipotesis(box, baris_bb: Array) -> void:
	var kartu = HIPOTESIS_KARTU.instantiate()
	box.add_child(kartu)
	var inti = str(baris_bb[0]) if baris_bb.size() > 0 else ""
	var catatan = []
	for i in range(1, baris_bb.size()):
		catatan.append(str(baris_bb[i]))
	kartu.isi(inti, "\n".join(catatan))
	kartu.set_arti(_arti("Hipotesis"))


# Kartu metrik dari field "metrik" soal: {"judul": ..., "kartu": [{"label": ..., "nilai": ...}]}
static func _bangun_metrik(box, metrik) -> void:
	if not (metrik is Dictionary) or metrik.get("kartu", []).is_empty():
		return
	var teks = TeksUI.data().get("evidence", {})
	_tambah_judul(box, str(metrik.get("judul", teks.get("judul_dashboard", "dashboard soc"))).strip_edges().to_lower())
	var alir = METRIK_FLOW.instantiate()
	box.add_child(alir)
	for k in metrik["kartu"]:
		if not (k is Dictionary):
			continue
		var label = str(k.get("label", "")).strip_edges()
		if label == "":
			continue
		var kartu = METRIK_KARTU.instantiate()
		kartu.tooltip_text = _arti(label)
		kartu.get_node("%Label").text = label
		var nilai = str(k.get("nilai", "")).strip_edges()
		if nilai != "":
			var n = kartu.get_node("%Nilai")
			n.text = nilai
			n.add_theme_font_size_override("font_size", _ukuran_nilai(nilai))
			n.visible = true
		alir.add_child(kartu)


# ---------------------------------------------------------------- pembantu

# Ukuran angka metrik menyesuaikan panjang teks: nilai pendek (mis. "38 MB per hari") tampil besar,
# nilai panjang (mis. "reset krbtgt dua kali, 24 sampai 48 jam") diperkecil dan turun baris.
static func _ukuran_nilai(nilai: String) -> int:
	var n = nilai.length()
	if n <= 10:
		return 28
	if n <= 20:
		return 24
	return 20


static func _arti(label: String) -> String:
	var k = label.to_lower()
	for t in Global.get_all_istilah():
		for v in t.get("varian", []):
			if str(v).to_lower() == k:
				return str(t["arti"])
	return ""


static func _tambah_judul(box, teks: String) -> void:
	var l = SECTION_TITLE.instantiate()
	l.text = teks
	box.add_child(l)


static func _rich(bb: String) -> RichTextLabel:
	var r = RICH_LOG.instantiate()
	r.text = bb
	return r


# IP dan nama host (mis. SRV-FILE, WEB-01) diberi warna biru seperti di konsol SIEM.
static func _warnai(bb: String) -> String:
	var warna_ip = Warna.hex("ip")
	var hasil = _re("\\b(\\d{1,3}(?:\\.\\d{1,3}){3})\\b").sub(bb, "[color=%s]$1[/color]" % warna_ip, true)
	hasil = _re("\\b([A-Z]{2,}-[A-Z0-9]{2,})\\b").sub(hasil, "[color=%s]$1[/color]" % warna_ip, true)
	return hasil


static func _esc(text) -> String:
	return str(text).replace("[", "[lb]")


static func _re(pola: String) -> RegEx:
	return RegEx.create_from_string(pola)
