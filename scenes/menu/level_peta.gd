extends Control
# Pilih level Peta Kantor: angka level dengan 3 bintang di bawahnya.

const Data = preload("res://scenes/menu/level_peta_data.gd")
const BINGKAI = preload("res://scenes/ui/window_frame.tscn")


func _ready():
	var bingkai = BINGKAI.instantiate()
	bingkai.level_title = "Pilih level Peta Kantor"
	bingkai.show_score = false
	add_child(bingkai)
	bingkai.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tengah = CenterContainer.new()
	bingkai.get_node("Margin/Layout/Window/WindowBox/Content").add_child(tengah)
	var kotak = VBoxContainer.new()
	kotak.add_theme_constant_override("separation", 30)
	tengah.add_child(kotak)
	var judul = _label("Peta Kantor — Pilih Level", 44)
	judul.theme_type_variation = &"LabelHeadline"
	kotak.add_child(judul)

	var grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 22)
	kotak.add_child(grid)
	for n in range(1, Data.JUMLAH + 1):
		var sel = VBoxContainer.new()
		grid.add_child(sel)
		var t = _tombol(str(n), _main.bind(n))
		t.custom_minimum_size = Vector2(180, 100)
		t.add_theme_font_size_override("font_size", 38)
		t.disabled = not Data.terbuka(n)
		sel.add_child(t)
		var baris = HBoxContainer.new()
		baris.alignment = BoxContainer.ALIGNMENT_CENTER
		sel.add_child(baris)
		var didapat = Data.bintang(n)
		for i in 3:
			var bintang = _label("★", 34)
			bintang.add_theme_color_override("font_color", Color(0.85, 0.6, 0.05) if i < didapat else Color(0.5, 0.5, 0.52))
			bintang.set_meta("tema_tetap", true)
			baris.add_child(bintang)

	var kembali = _tombol("← Pilih Peran", func(): get_tree().change_scene_to_file("res://scenes/menu/role_select.tscn"))
	kembali.theme_type_variation = &"ButtonGhost"
	kembali.custom_minimum_size = Vector2(0, 52)
	kembali.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	kotak.add_child(kembali)


func _label(teks: String, ukuran: int) -> Label:
	var l = Label.new()
	l.text = teks
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", ukuran)
	return l


func _tombol(teks: String, aksi: Callable) -> Button:
	var t = Button.new()
	t.text = teks
	t.theme_type_variation = &"ButtonOrange"
	t.focus_mode = Control.FOCUS_NONE
	t.pressed.connect(aksi)
	return t


func _main(n: int):
	Data.level = n
	Data.latihan = false
	get_tree().change_scene_to_file("res://scenes/menu/peta_kantor.tscn")
