extends RefCounted
# Pencari istilah glosarium di dalam teks soal (dipakai tooltip dan layar Glosarium).
# Aturan (GDD bagian 9):
#  - pencarian tidak membedakan huruf besar-kecil;
#  - tiap varian pada kolom "varian" menjadi kata pemicu;
#  - tiap istilah hanya ditandai pada kemunculan pertama per layar;
#  - istilah yang ada di daftar "tanpa_tooltip" soal tidak ditandai.

const Warna = preload("res://global/warna.gd")


# Cari istilah di sejumlah blok teks.
#   blok   : Array teks (satu elemen = satu baris/opsi)
#   daftar : Array istilah dari bank soal
#   tanpa  : Array id istilah yang tidak boleh ditandai
#   sudah  : Dictionary id -> true untuk istilah yang sudah ditandai di layar ini (diisi fungsi ini)
# Mengembalikan {"bbcode": Array teks bbcode per blok (aman, dengan [hint]), "ditemukan": Array istilah}
static func tandai(blok: Array, daftar: Array, tanpa: Array, sudah: Dictionary) -> Dictionary:
	var kandidat = []
	for t in daftar:
		var id = str(t.get("id", ""))
		if id == "" or sudah.has(id) or tanpa.has(id):
			continue
		var terbaik = null
		var varian = t.get("varian", [])
		if varian.is_empty():
			varian = [t.get("istilah", "")]
		for v in varian:
			var re = _regex(str(v))
			if re == null:
				continue
			for i in range(blok.size()):
				var m = re.search(str(blok[i]))
				if m == null:
					continue
				var c = {"blok": i, "mulai": m.get_start(), "akhir": m.get_end()}
				if terbaik == null or c["blok"] < terbaik["blok"] or (c["blok"] == terbaik["blok"] and c["mulai"] < terbaik["mulai"]):
					terbaik = c
				break
		if terbaik != null:
			terbaik["id"] = id
			terbaik["istilah"] = t
			kandidat.append(terbaik)

	# kecocokan yang lebih panjang diutamakan; yang bertabrakan dilewati
	kandidat.sort_custom(func(a, b): return (a["akhir"] - a["mulai"]) > (b["akhir"] - b["mulai"]))
	var diterima = []
	for c in kandidat:
		var bentrok = false
		for d in diterima:
			if d["blok"] == c["blok"] and c["mulai"] < d["akhir"] and d["mulai"] < c["akhir"]:
				bentrok = true
				break
		if not bentrok:
			diterima.append(c)
	diterima.sort_custom(func(a, b): return a["blok"] < b["blok"] or (a["blok"] == b["blok"] and a["mulai"] < b["mulai"]))

	var hasil_bb = []
	for i in range(blok.size()):
		var teks = str(blok[i])
		var out = ""
		var pos = 0
		for d in diterima:
			if d["blok"] != i:
				continue
			out += _esc(teks.substr(pos, d["mulai"] - pos))
			var arti = str(d["istilah"].get("arti", "")).replace("[", "(").replace("]", ")")
			out += "[hint=%s][color=%s][u]%s[/u][/color][/hint]" % [arti, Warna.hex("oranye"), _esc(teks.substr(d["mulai"], d["akhir"] - d["mulai"]))]
			pos = d["akhir"]
		out += _esc(teks.substr(pos))
		hasil_bb.append(out)

	var ditemukan = []
	for d in diterima:
		sudah[d["id"]] = true
		ditemukan.append(d["istilah"])
	return {"bbcode": hasil_bb, "ditemukan": ditemukan}


# Kumpulkan semua teks yang tampil pada satu soal (skenario + opsi), untuk pencarian istilah.
static func teks_soal(q: Dictionary) -> Array:
	var out = []
	for s in q.get("skenario", []):
		out.append(str(s))
	out.append_array(teks_metrik(q))
	out.append(str(q.get("pertanyaan", "")))
	for o in q.get("keputusan", {}).get("opsi", []):
		out.append(str(o))
	for o in q.get("alasan", {}).get("opsi", []):
		out.append(str(o.get("teks", "")))
	for o in q.get("opsi", []):
		out.append(str(o.get("teks", "")))
	for s in q.get("langkah", []):
		out.append(str(s.get("teks", "")))
	for b in q.get("baris", []):
		out.append(str(b.get("teks", "")))
	return out


# Teks kartu metrik soal (judul + label dan nilai tiap kartu), untuk pencarian istilah.
static func teks_metrik(q: Dictionary) -> Array:
	var out = []
	var m = q.get("metrik", {})
	if not (m is Dictionary):
		return out
	if str(m.get("judul", "")) != "":
		out.append(str(m["judul"]))
	for k in m.get("kartu", []):
		if k is Dictionary:
			out.append((str(k.get("label", "")) + " " + str(k.get("nilai", ""))).strip_edges())
	return out


static func _regex(kata: String) -> RegEx:
	if kata.strip_edges() == "":
		return null
	var re = RegEx.new()
	var err = re.compile("(?i)(?<![\\p{L}\\p{N}_])" + _esc_re(kata) + "(?![\\p{L}\\p{N}_])")
	if err != OK:
		return null
	return re


static func _esc_re(s: String) -> String:
	var out = ""
	for ch in s:
		if "\\^$.|?*+()[]{}-/".contains(ch):
			out += "\\" + ch
		else:
			out += ch
	return out


static func _esc(teks: String) -> String:
	return teks.replace("[", "[lb]")
