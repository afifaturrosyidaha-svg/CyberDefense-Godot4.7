extends RefCounted
# Pembaca data/badge.json dan penghitung status badge dari progres yang tersimpan.
# Format badge.json: {"grup": {<id grup>: {"bagian": [{"judul", "deskripsi", "badge": [...]}]}}}
# Tiap badge: {"id", "nama", "deskripsi", "gambar" (jalur res://), "syarat": {...}}. Jenis syarat:
#   {"jenis": "total_lulus", "jumlah": N}          -> total level lulus dari semua peran mencapai N
#   {"jenis": "level_peran", "peran": id, "level": N} -> level N di peran itu sudah lulus
#   {"jenis": "streak_hari", "jumlah": N}           -> rekor hari main berturut-turut mencapai N
# Badge boleh punya "satuan" (teks setelah angka progres, bawaan "level").
# Untuk menambah badge cukup menambah entri di badge.json dan menaruh gambarnya di assets/images/badges/.

const PATH = "res://data/badge.json"
const LEVEL_PER_PERAN = 20

static var _cache = null


static func data() -> Dictionary:
	if _cache == null:
		_cache = {}
		var f = FileAccess.open(PATH, FileAccess.READ)
		if f == null:
			push_error("badge.json tidak bisa dibuka: " + PATH)
		else:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_cache = parsed
			else:
				push_error("Isi badge.json tidak bisa dibaca")
	return _cache


# Semua badge dari semua grup. Tiap elemen salinan badge + "grup_id" dan "grup_judul".
static func semua_badge() -> Array:
	var hasil = []
	var grup: Dictionary = data().get("grup", {})
	for gid in grup:
		for bg in grup[gid].get("bagian", []):
			for b in bg.get("badge", []):
				var salin: Dictionary = b.duplicate()
				salin["grup_id"] = str(gid)
				salin["grup_judul"] = str(grup[gid].get("judul", ""))
				hasil.append(salin)
	return hasil


# Badge yang syaratnya sudah terpenuhi tapi belum tercatat. Tanggal hari ini dicatat ke progres,
# lalu daftarnya dikembalikan supaya layar "Badge diraih" bisa menampilkannya satu per satu.
static func cek_baru() -> Array:
	var baru = []
	var hari_ini = Time.get_date_string_from_system()
	for b in semua_badge():
		var id = str(b.get("id", ""))
		if id == "" or Progres.badge_tanggal(id) != "":
			continue
		if status(b)["terbuka"]:
			Progres.set_badge_diraih(id, hari_ini, false)
			baru.append(b)
	if not baru.is_empty():
		Progres.simpan()
	return baru


# [jumlah diraih, jumlah total] untuk satu grup.
static func hitung(grup_id: String) -> Array:
	var diraih = 0
	var total = 0
	for b in semua_badge():
		if str(b["grup_id"]) != grup_id:
			continue
		total += 1
		# Dihitung diraih kalau sudah tercatat ATAU syaratnya terpenuhi (sama dengan tanda "Diraih" di grid badge),
		# supaya angkanya tidak berbeda untuk badge yang terbuka tapi tanggalnya belum sempat dicatat.
		if Progres.badge_tanggal(str(b.get("id", ""))) != "" or status(b)["terbuka"]:
			diraih += 1
	return [diraih, total]


# Daftar bagian satu grup badge (kosong kalau grup tidak ada). Tiap badge di dalamnya adalah salinan
# yang sudah diberi "grup_id" dan "grup_judul", sama seperti semua_badge(), karena layar detail badge
# memakai grup_id untuk menghitung "X dari Y".
static func bagian(grup: String) -> Array:
	var g: Dictionary = data().get("grup", {}).get(grup, {})
	var hasil = []
	for bg in g.get("bagian", []):
		var salin_bagian: Dictionary = bg.duplicate()
		var lencana = []
		for b in bg.get("badge", []):
			var salin: Dictionary = b.duplicate()
			salin["grup_id"] = grup
			salin["grup_judul"] = str(g.get("judul", ""))
			lencana.append(salin)
		salin_bagian["badge"] = lencana
		hasil.append(salin_bagian)
	return hasil


# Total level yang sudah lulus dari semua peran.
static func total_lulus() -> int:
	var n = 0
	for role_id in Global.ROLE_IDS + Global.ROLE_IDS_V2:
		for no in range(1, LEVEL_PER_PERAN + 1):
			if Global.role_passed(role_id, no):
				n += 1
	return n


# Status satu badge: {"terbuka": bool, "nilai": int, "target": int} (nilai dipakai untuk bilah progres).
static func status(b: Dictionary) -> Dictionary:
	var syarat: Dictionary = b.get("syarat", {})
	match str(syarat.get("jenis", "")):
		"total_lulus":
			var target = maxi(int(syarat.get("jumlah", 1)), 1)
			var n = total_lulus()
			return {"terbuka": n >= target, "nilai": mini(n, target), "target": target}
		"streak_hari":
			var target = maxi(int(syarat.get("jumlah", 1)), 1)
			var n = Progres.streak_hari_terbaik()
			return {"terbuka": n >= target, "nilai": mini(n, target), "target": target}
		"level_peran":
			var role_id = str(syarat.get("peran", ""))
			var target = maxi(int(syarat.get("level", 1)), 1)
			var n = 0
			for no in range(1, target + 1):
				if Global.role_passed(role_id, no):
					n += 1
			return {"terbuka": Global.role_passed(role_id, target), "nilai": n, "target": target}
	return {"terbuka": false, "nilai": 0, "target": 1}
