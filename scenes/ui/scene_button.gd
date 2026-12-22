extends Button
# Tombol pindah scene. Isi target_scene lewat Inspector (pilih file .tscn
# dari FileSystem). Dipakai di semua tombol navigasi, jadi layar menu
# tidak perlu skrip sendiri.

@export_file("*.tscn") var target_scene: String = ""


func _ready():
	focus_mode = Control.FOCUS_ALL


func _pressed():
	if target_scene != "":
		get_tree().change_scene_to_file(target_scene)
