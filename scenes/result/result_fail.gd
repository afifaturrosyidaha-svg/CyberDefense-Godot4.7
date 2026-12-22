extends Control
# Layar hasil kalau level belum lulus (GDD §10.3). Dipakai semua peran.
# Judul, template cerita, dan teks tombol ada di result_fail.tscn (StoryPanel); skrip ini mengisi angka
# hasil dan menentukan tujuan tombol (bergantung pada peran dan level yang barusan dimainkan).

const Common = preload("res://scenes/result/result_common.gd")

@onready var panel = %StoryPanel

var utama = ""


func _ready():
	utama = panel.story % [Global.last_correct, Global.last_total, Global.last_min]
	panel.story_label.meta_clicked.connect(_on_meta_clicked)
	panel.set_story(Common.render(utama))


func _on_meta_clicked(meta):
	panel.set_story(Common.render(utama, int(str(meta))))


func _on_story_panel_start_pressed():
	Global.go_to_role_level(Global.current_role, Global.current_role_level, true)


func _on_story_panel_secondary_pressed():
	Global.go_to_role_level(Global.current_role, Global.current_role_level, false)


func _on_story_panel_tertiary_pressed():
	get_tree().change_scene_to_file(Common.daftar_level())
