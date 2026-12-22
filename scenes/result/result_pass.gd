extends Control
# Layar hasil kalau level lulus (GDD §10.3). Dipakai semua peran.
# Judul, template cerita, dan teks tombol tetap ada di result_pass.tscn (StoryPanel). Teks pesan Kak Haechan
# yang dipilih berdasarkan hasil ada di data/teks_ui.json. Skrip ini mengisi angka dan menentukan tujuan tombol,
# karena tombol utama berubah menurut kondisi (ending baru / level berikutnya / pilih peran).

const Common = preload("res://scenes/result/result_common.gd")
const TeksUI = preload("res://global/teks_ui.gd")

@onready var panel = %StoryPanel

var utama = ""
var aksi_utama: Callable    # tombol utama; teksnya bergantung pada kondisi


func _ready():
	var teks = TeksUI.data()["hasil"]
	var sempurna = Global.last_correct >= Global.last_total
	var role = Global.current_role
	var no = Global.current_role_level

	panel.set_headline(teks["headline_sempurna"] if sempurna else teks["headline_lulus"])
	var kak = teks["kak_sempurna"] if sempurna else teks["kak_lulus"]
	utama = panel.story % [Global.last_correct, Global.last_total, kak]
	if Global.last_level_baru:
		utama += "\n\n" + teks["level_baru"]
	if Global.last_koin > 0:
		utama += "\n\n" + _teks_koin(teks)
		Sfx.main("koin", 0.35)   # koin bertambah: bunyi ping setelah layar hasil muncul

	if Global.last_ending_baru:
		panel.set_start_text(teks["tombol_ending"])
		aksi_utama = get_tree().change_scene_to_file.bind(Global.ENDING_SCENE)
	elif Global.level_siap(role, no + 1):
		panel.set_start_text(teks["tombol_level_berikutnya"])
		aksi_utama = Global.go_to_role_level.bind(role, no + 1)
	else:
		panel.set_start_text(teks["tombol_peran_lain"])
		aksi_utama = get_tree().change_scene_to_file.bind(Global.ROLE_SELECT_SCENE)

	panel.story_label.meta_clicked.connect(_on_meta_clicked)
	panel.set_story(Common.render(utama))


# Ringkasan koin yang didapat dari level ini, beserta asalnya.
func _teks_koin(teks) -> String:
	var t = teks["koin_judul"] % [Global.last_koin, Progres.koin()]
	for r in Global.last_koin_rincian:
		var nama = str(teks["koin_rincian"].get(str(r["kunci"]), str(r["kunci"])))
		t += "\n• %s [color=#f97316]+%d[/color] [img=16]res://assets/images/icon_koin.svg[/img]" % [nama, int(r["koin"])]
	return t


func _on_meta_clicked(meta):
	panel.set_story(Common.render(utama, int(str(meta))))


func _on_story_panel_start_pressed():
	aksi_utama.call()


func _on_story_panel_secondary_pressed():
	Global.go_to_role_level(Global.current_role, Global.current_role_level, true)


func _on_story_panel_tertiary_pressed():
	get_tree().change_scene_to_file(Common.daftar_level())
