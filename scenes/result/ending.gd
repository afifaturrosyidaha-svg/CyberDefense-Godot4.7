extends Control
# Ending: muncul saat kotak level ke-10 (game_config.json: ending_level) lulus. Peran Versi 1 menampilkan naskah di
# ending.tscn; peran Versi 2 menampilkan naskah dari teks_ui.json (grup "ending_v2").
# Judul, naskah, dan teks tombol ada di ending.tscn; tombol "Kembali ke menu" memakai start_scene di sana.

const TeksUI = preload("res://global/teks_ui.gd")

@onready var panel = %StoryPanel

var naskah = ""                    # diambil dari properti story StoryPanel di ending.tscn
var teks_sekunder = ""             # teks tombol sekunder awal ("Lihat ringkasan skor"), juga dari scene
var ringkasan_terbuka = false


func _ready():
	var versi = Global.ending_versi(Global.current_role)
	Progres.set_ending_dilihat(maxi(versi, 1))
	naskah = panel.story
	teks_sekunder = panel.secondary_text
	if versi == 2:
		# naskah Versi 2 ada di data/teks_ui.json (grup "ending_v2"); judul, avatar, dan tombol memakai scene yang sama
		var v2 = TeksUI.data()["ending_v2"]
		naskah = v2["naskah"]
		panel.set_headline(v2["judul"])
		panel.set_story(naskah)


func _ringkasan():
	var t = "[b]%s[/b]\n" % TeksUI.data()["ending"]["judul_ringkasan"]
	var r: Variant = Global.get_role(Global.current_role)
	if r == null:
		return t
	for l in r["level"]:
		if int(l["no"]) > Global.ENDING_LEVEL or not Global.level_siap(Global.current_role, int(l["no"])):
			continue
		t += "\n" + TeksUI.data()["ending"]["baris_skor"] % [r["nama"], int(l["no"]), l["judul"], "Lulus" if Global.role_passed(Global.current_role, int(l["no"])) else "Belum lulus"]
	return t


func _on_story_panel_secondary_pressed():
	ringkasan_terbuka = not ringkasan_terbuka
	if ringkasan_terbuka:
		panel.set_story(_ringkasan())
		panel.set_secondary_text(TeksUI.data()["ending"]["tombol_kembali_naskah"])
	else:
		panel.set_story(naskah)
		panel.set_secondary_text(teks_sekunder)
