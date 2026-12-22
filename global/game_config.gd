extends RefCounted
# Pembaca data/game_config.json: angka skor/syarat lulus, daftar peran, dan batas validator yang bisa
# diubah tanpa menyentuh script (mis. mengubah poin benar/salah).
# Dipakai: const GameConfig = preload("res://global/game_config.gd"), lalu GameConfig.data()["min_correct"] dst.

const PATH = "res://data/game_config.json"

static var _cache = null


static func data() -> Dictionary:
	if _cache == null:
		_cache = {}
		var f = FileAccess.open(PATH, FileAccess.READ)
		if f == null:
			push_error("game_config.json tidak bisa dibuka: " + PATH)
		else:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_cache = parsed
			else:
				push_error("Isi game_config.json tidak bisa dibaca")
	return _cache
