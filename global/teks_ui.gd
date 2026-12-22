extends RefCounted
# Pembaca data/teks_ui.json: teks tetap yang dipilih berdasarkan kunci (tipe soal, peran, hasil level).
# Teks yang selalu sama ditaruh langsung di scene; file ini hanya untuk teks yang dipilih lewat kode.
# Dipakai: const TeksUI = preload("res://global/teks_ui.gd"), lalu TeksUI.data()["tips"] dst.

const PATH = "res://data/teks_ui.json"

static var _cache = null


static func data() -> Dictionary:
	if _cache == null:
		_cache = {}
		var f = FileAccess.open(PATH, FileAccess.READ)
		if f == null:
			push_error("teks_ui.json tidak bisa dibuka: " + PATH)
		else:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_cache = parsed
			else:
				push_error("Isi teks_ui.json tidak bisa dibaca")
	return _cache
