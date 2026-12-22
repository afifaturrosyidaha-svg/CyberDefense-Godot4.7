extends RefCounted
# Validasi data soal (GDD §11). Dipanggil oleh Global._ready() hanya di build debug.
# Hasilnya: {"error": [...], "peringatan": [...]}. Error menghentikan game.

const GameConfig = preload("res://global/game_config.gd")

# Nilai cadangan; nilai yang dipakai dibaca dari data/game_config.json (min_correct dan grup "validator").
const FRASA_TERLARANG = ["semua benar", "tidak ada yang benar", "semua di atas", "semua jawaban benar"]
const BATAS_PELUANG = 0.055
const MIN_BENAR = 1
const SOAL_PER_LEVEL = 1
# Tetap di sini: grid level di scene pilih-level memang berjumlah 20, jadi bukan angka yang aman diubah lewat data.
const LEVEL_PER_PERAN = 20


static func validasi(bank):
	var cfg = GameConfig.data()
	var v = cfg.get("validator", {})
	var min_benar = int(cfg.get("min_correct", MIN_BENAR))
	var soal_per_level = int(v.get("soal_per_level", SOAL_PER_LEVEL))
	var batas_peluang = float(v.get("batas_peluang", BATAS_PELUANG))
	# false: lewati peringatan peluang lulus dengan menebak (dipakai selama tiap level memang hanya 1 soal)
	var cek_peluang = bool(v.get("cek_peluang_tebak", true))
	var frasa_terlarang = v.get("frasa_terlarang", FRASA_TERLARANG)
	var error = []
	var peringatan = []
	var id_peran = {}
	var id_level = {}
	var id_soal = {}
	var id_istilah = {}

	for t in bank.get("istilah", []):
		id_istilah[str(t.get("id", ""))] = true

	for r in bank.get("peran", []):
		var rid = str(r.get("id", ""))
		if id_peran.has(rid):
			error.append("ID peran ganda: " + rid)
		id_peran[rid] = true
		var levels = r.get("level", [])
		if levels.size() != LEVEL_PER_PERAN:
			error.append("Peran %s harus punya %d level, ada %d." % [rid, LEVEL_PER_PERAN, levels.size()])

		var total_pilihan = 0
		var terpanjang = 0
		for l in levels:
			var lid = str(l.get("id", ""))
			if id_level.has(lid):
				error.append("ID level ganda: " + lid)
			id_level[lid] = true
			var soal = l.get("soal", [])
			for k in l.get("istilah_kunci", []):
				if not id_istilah.has(str(k)):
					error.append("Level %s: istilah_kunci '%s' tidak ada di glosarium." % [lid, str(k)])
			# Level yang soalnya belum ditulis (soal = []) hanya diberi peringatan, bukan error.
			if soal.size() == 0:
				peringatan.append("Level %s belum punya soal (menyusul)." % lid)
				continue
			if soal.size() > soal_per_level:
				error.append("Level %s maksimal %d soal, ada %d." % [lid, soal_per_level, soal.size()])
			elif soal.size() < soal_per_level:
				peringatan.append("Level %s baru punya %d dari %d soal (menyusul)." % [lid, soal.size(), soal_per_level])

			var huruf = []
			var peluang = []
			for q in soal:
				var qid = str(q.get("id", ""))
				if id_soal.has(qid):
					error.append("ID soal ganda: " + qid)
				id_soal[qid] = true
				for k in q.get("tanpa_tooltip", []):
					if not id_istilah.has(str(k)):
						error.append("Soal %s: tanpa_tooltip '%s' tidak ada di glosarium." % [qid, str(k)])
				var daftar = _opsi_soal(q)
				_cek_soal(q, qid, error)
				_cek_metrik(q, qid, error)
				for teks in daftar["teks"]:
					var rendah = str(teks).to_lower()
					for frasa in frasa_terlarang:
						if rendah.find(frasa) != -1:
							error.append("Soal %s memuat frasa terlarang '%s'." % [qid, frasa])
				if daftar["indeks_benar"] >= 0:
					huruf.append(daftar["indeks_benar"])
					total_pilihan += 1
					if daftar["benar_terpanjang"]:
						terpanjang += 1
				peluang.append(_peluang_tebak(q))

			# peringatan: huruf benar sama lebih dari 2 berturut-turut dalam satu level
			var run = 1
			for i in range(1, huruf.size()):
				if huruf[i] == huruf[i - 1]:
					run += 1
					if run > 2:
						peringatan.append("Level %s: huruf benar sama lebih dari 2 berturut-turut." % lid)
						break
				else:
					run = 1
			# peringatan: peluang lulus dengan menebak
			if cek_peluang:
				var p_lulus = _peluang_lulus(peluang, _min_benar_level(cfg, soal.size(), min_benar))
				if p_lulus > batas_peluang:
					peringatan.append("Level %s: peluang lulus dengan menebak %.1f%% (batas %.1f%%)." % [lid, p_lulus * 100.0, batas_peluang * 100.0])

		if total_pilihan > 0 and float(terpanjang) / float(total_pilihan) > 0.4:
			peringatan.append("Peran %s: jawaban benar terpanjang pada %d dari %d soal (lebih dari 40%%)." % [rid, terpanjang, total_pilihan])

	return {"error": error, "peringatan": peringatan}


# Cek field "metrik" ({"judul", "kartu": [{"label", "nilai"}]}). Baris skenario berawalan "DASHBOARD"
# (format lama) tidak lagi dibaca, jadi dianggap error supaya tidak tampil sebagai teks biasa.
static func _cek_metrik(q, qid, error):
	for s in q.get("skenario", []):
		if str(s).begins_with("DASHBOARD"):
			error.append("Soal %s: baris skenario berawalan DASHBOARD tidak lagi dibaca; pindahkan ke field metrik." % qid)
	if not q.has("metrik"):
		return
	var m = q["metrik"]
	if not (m is Dictionary):
		error.append("Soal %s: metrik harus berupa objek {judul, kartu}." % qid)
		return
	var kartu = m.get("kartu", [])
	if not (kartu is Array) or kartu.is_empty():
		error.append("Soal %s: metrik.kartu harus berisi minimal satu kartu." % qid)
		return
	for k in kartu:
		if not (k is Dictionary) or str(k.get("label", "")).strip_edges() == "":
			error.append("Soal %s: setiap kartu metrik harus punya label." % qid)


# Kumpulkan teks opsi, indeks jawaban benar (urutan penulisan), dan apakah jawaban benar terpanjang.
static func _opsi_soal(q):
	var teks = []
	var indeks_benar = -1
	var benar_terpanjang = false
	var daftar = []
	var tipe = str(q.get("tipe", ""))
	if tipe == "pilih":
		daftar = q.get("opsi", [])
	elif tipe == "putuskan":
		daftar = q.get("alasan", {}).get("opsi", [])
		for o in q.get("keputusan", {}).get("opsi", []):
			teks.append(str(o))
	elif tipe == "urutkan":
		for s in q.get("langkah", []):
			teks.append(str(s.get("teks", "")))
	for i in range(daftar.size()):
		teks.append(str(daftar[i].get("teks", "")))
		if bool(daftar[i].get("benar", false)):
			indeks_benar = i
	if indeks_benar >= 0:
		var panjang_benar = str(daftar[indeks_benar].get("teks", "")).length()
		benar_terpanjang = true
		for i in range(daftar.size()):
			if i != indeks_benar and str(daftar[i].get("teks", "")).length() >= panjang_benar:
				benar_terpanjang = false
	return {"teks": teks, "indeks_benar": indeks_benar, "benar_terpanjang": benar_terpanjang}


static func _cek_soal(q, qid, error):
	var tipe = str(q.get("tipe", ""))
	if tipe == "pilih":
		var opsi = q.get("opsi", [])
		if opsi.size() != 4:
			error.append("Soal %s (pilih) harus punya tepat 4 opsi, ada %d." % [qid, opsi.size()])
		if _hitung_benar(opsi) != 1:
			error.append("Soal %s (pilih) harus punya tepat 1 opsi benar." % qid)
	elif tipe == "putuskan":
		var alasan = q.get("alasan", {}).get("opsi", [])
		if alasan.size() != 3:
			error.append("Soal %s (putuskan) harus punya tepat 3 alasan, ada %d." % [qid, alasan.size()])
		if _hitung_benar(alasan) != 1:
			error.append("Soal %s (putuskan) harus punya tepat 1 alasan benar." % qid)
		var kep = q.get("keputusan", {})
		if not kep.get("opsi", []).has(kep.get("benar", "")):
			error.append("Soal %s: keputusan.benar tidak ada di keputusan.opsi." % qid)
	elif tipe == "pilih_banyak":
		var sus = 0
		var normal = 0
		for b in q.get("baris", []):
			if bool(b.get("mencurigakan", false)):
				sus += 1
			else:
				normal += 1
		if sus < 1 or normal < 1:
			error.append("Soal %s (pilih_banyak) butuh minimal 1 baris mencurigakan dan 1 baris normal." % qid)
	elif tipe == "urutkan":
		if q.get("langkah", []).size() < 3:
			error.append("Soal %s (urutkan) butuh minimal 3 langkah." % qid)
	else:
		error.append("Soal %s punya tipe tidak dikenal: '%s'." % [qid, tipe])
	for kunci in ["skenario", "pertanyaan", "penjelasan"]:
		if not q.has(kunci):
			error.append("Soal %s tidak punya bidang '%s'." % [qid, kunci])


static func _hitung_benar(opsi):
	var n = 0
	for o in opsi:
		if bool(o.get("benar", false)):
			n += 1
	return n


# Peluang menjawab benar satu soal dengan menebak buta.
static func _peluang_tebak(q):
	var tipe = str(q.get("tipe", ""))
	if tipe == "pilih":
		return 0.25
	if tipe == "putuskan":
		var n_kep = maxi(q.get("keputusan", {}).get("opsi", []).size(), 1)
		return 1.0 / float(n_kep * 3)
	if tipe == "pilih_banyak":
		return 1.0 / pow(2.0, float(q.get("baris", []).size()))
	if tipe == "urutkan":
		var f = 1.0
		for i in range(2, q.get("langkah", []).size() + 1):
			f *= float(i)
		return 1.0 / f
	return 1.0


static func _min_benar_level(cfg, jumlah, tetap):
	var persen = float(cfg.get("min_correct_persen", 0.0))
	if persen <= 0.0:
		return tetap
	return clampi(ceili(jumlah * persen), 1, maxi(jumlah, 1))


# Peluang minimal `minimum` soal benar dari daftar peluang (hitung semua kombinasi).
static func _peluang_lulus(peluang, minimum):
	var n = peluang.size()
	var total = 0.0
	for mask in range(1 << n):
		var benar = 0
		var p = 1.0
		for i in range(n):
			if ((mask >> i) & 1) == 1:
				benar += 1
				p *= peluang[i]
			else:
				p *= 1.0 - peluang[i]
		if benar >= minimum:
			total += p
	return total
