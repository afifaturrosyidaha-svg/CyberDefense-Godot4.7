extends Node
# Tekan Esc untuk pindah ke scene lain (kembali). Pasang sebagai anak node di layar menu.
# Tidak bereaksi saat Glosarium terbuka (permainan sedang dijeda).

@export_file("*.tscn") var scene: String = ""


func _unhandled_input(event):
	if scene == "":
		return
	if event.is_action_pressed("aksi_kembali"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(scene)
