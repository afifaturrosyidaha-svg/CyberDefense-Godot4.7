extends CanvasLayer
# Dasar popup: menjeda permainan selama terbuka; ditutup lewat tombol, klik di luar kartu, atau Esc.
# Scene turunan menghubungkan sinyal: Redup.gui_input -> _klik_luar, tombol tutup.pressed -> _tutup.

var _menjeda = false    # true kalau popup ini yang menjeda permainan (jadi dia pula yang melanjutkannya)


func _ready():
	# Tanpa jeda, Enter/Spasi/1-9 tetap diproses layar di belakang popup.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not get_tree().paused:
		get_tree().paused = true
		_menjeda = true


func _munculkan(kartu: CanvasItem):
	kartu.modulate.a = 0.0
	create_tween().tween_property(kartu, "modulate:a", 1.0, 0.15)


func _klik_luar(event: InputEvent):
	if event is InputEventMouseButton and event.pressed:
		_tutup()


func _input(event: InputEvent):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_tutup()


func _tutup():
	queue_free()


func _exit_tree():
	if _menjeda:
		_menjeda = false
		get_tree().paused = false
