extends Control
# Layar pilih level untuk semua peran: grid tombol bernomor (1..LEVELS_PER_ROLE), bukan kartu
# detail per level. Kerangkanya satu scene: level_select_base.tscn; level_select_<id>.tscn hanyalah
# scene turunan yang mengisi role_id (jalurnya dipakai role_select.tscn dan data/game_config.json).
#
# Catatan: level dibuka berurutan (level n terbuka setelah level n-1 lulus). Level yang belum punya soal
# (level_siap() == false) tetap tampil tetapi dikunci, supaya pemain tidak masuk ke quiz kosong.

@export var role_id: String = ""

const TeksUI = preload("res://global/teks_ui.gd")
const LEVELS_PER_ROLE = 20
const BOX_PATH = "WindowFrame/Margin/Layout/Window/WindowBox/Content/Margin/Box"


func _ready():
	var teks = TeksUI.data()["level_select"]
	_isi_judul(teks)
	_isi_grid()


func _isi_judul(teks):
	var role: Variant = Global.get_role(role_id)
	var frame = get_node("WindowFrame")
	var nama = str(role["nama"]) if role != null else role_id.to_upper()
	frame.level_title = teks["judul_pilih_level"] % nama
	frame.header.set_level(frame.level_title)   # _ready bingkai sudah jalan, jadi judul diset ulang


func _isi_grid():
	var grid = get_node(BOX_PATH + "/GridScroll/LevelGrid")
	for child in grid.get_children():
		child.queue_free()

	for number in range(1, LEVELS_PER_ROLE + 1):
		var cell = CenterContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_vertical = Control.SIZE_EXPAND_FILL

		var button = Button.new()
		button.custom_minimum_size = Vector2(180, 122)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var siap = Global.level_siap(role_id, number)
		var unlocked = Global.role_unlocked(role_id, number) and siap
		var selesai = Global.role_passed(role_id, number)

		if selesai:
			button.theme_type_variation = &"ButtonLevelGridDone"
			button.text = str(number)
			button.add_child(_lencana_selesai())
		else:
			button.theme_type_variation = &"ButtonLevelGrid"
			button.text = str(number)

		button.disabled = not unlocked
		if unlocked:
			button.pressed.connect(_on_level_pressed.bind(number))

		button.add_child(_label_status(selesai, unlocked))
		cell.add_child(button)
		grid.add_child(cell)


# Tulisan status kecil di dasar kartu level (TERBUKA / SELESAI / TERKUNCI).
func _label_status(selesai: bool, unlocked: bool) -> Label:
	var teks = TeksUI.data()["level_select"]
	var l = Label.new()
	l.theme_type_variation = &"LabelEyebrow"
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -28
	l.offset_bottom = -8
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 13)
	if selesai:
		l.text = str(teks["selesai_skor"])
		l.add_theme_color_override("font_color", Tema.konversi_teks(Color("5CC98A")))
	elif unlocked:
		l.text = str(teks["terbuka"])
		l.add_theme_color_override("font_color", Tema.konversi_teks(Color.WHITE))
	else:
		l.text = str(teks["terkunci"])
		l.add_theme_color_override("font_color", Tema.konversi_teks(Color("5A5A62")))
	return l


# Lencana centang bulat di sudut kanan-bawah tombol level yang sudah lulus.
func _lencana_selesai() -> PanelContainer:
	var badge = PanelContainer.new()
	badge.theme_type_variation = &"PanelGridBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.offset_left = -26
	badge.offset_top = -26
	badge.offset_right = 12
	badge.offset_bottom = 12
	var tanda = Label.new()
	tanda.text = "✓"
	tanda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tanda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tanda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tanda.add_theme_font_size_override("font_size", 22)
	tanda.add_theme_color_override("font_color", Color("FFFFFF"))
	badge.add_child(tanda)
	return badge


func _on_level_pressed(number):
	Global.go_to_role_level(role_id, number)
