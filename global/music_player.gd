extends AudioStreamPlayer
# Musik latar. Tetap main saat Glosarium membuka jeda, dan volumenya mengikuti Pengaturan.


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	terapkan_volume()


func terapkan_volume():
	volume_db = Progres.musik_db()
