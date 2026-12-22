extends PanelContainer
# Satu kartu badge. Dua keadaan:
#   atur_kosong(teks)               -> slot cadangan "?" (kategori yang belum punya badge)
#   atur_badge(badge, status, teks) -> badge dari data/badge.json: gambar pixel-art berwarna kalau sudah diraih,
#                                      abu-abu dengan bilah progres kalau belum.

const BadgeDetail = preload("res://scenes/menu/badge_detail.tscn")
const BAHAN_KUNCI = preload("res://resources/bahan_badge_kunci.tres")
const WARNA_DIRAIH = Color("5CC98A")
const WARNA_NAMA_KUNCI = Color("8B8B93")

var _badge: Dictionary = {}
var _status: Dictionary = {}

@onready var circle: PanelContainer = %Circle
@onready var glyph: Label = %Glyph
@onready var gambar: TextureRect = %Gambar
@onready var nama: Label = %Nama
@onready var status_label: Label = %Status
@onready var bar: ProgressBar = %Bar


func atur_kosong(teks: String):
	glyph.text = "?"
	nama.text = teks


func atur_badge(b: Dictionary, st: Dictionary, teks: Dictionary):
	# kartu badge bisa diklik (atau Enter/Spasi saat difokus) untuk membuka popup "Detail badge"
	_badge = b
	_status = st
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_abaikan_mouse(self)
	if not mouse_entered.is_connected(_sorot):
		mouse_entered.connect(_sorot.bind(true))
		mouse_exited.connect(_sorot.bind(false))
	custom_minimum_size.y = 290
	circle.custom_minimum_size = Vector2(176, 136)
	var gaya = circle.get_theme_stylebox("panel")
	if gaya is StyleBoxFlat:
		var kotak: StyleBoxFlat = gaya.duplicate()
		kotak.set_corner_radius_all(22)
		circle.add_theme_stylebox_override("panel", kotak)

	nama.text = str(b.get("nama", ""))
	tooltip_text = str(b.get("deskripsi", ""))

	var jalur = str(b.get("gambar", ""))
	var tekstur = load(jalur) if jalur != "" and ResourceLoader.exists(jalur) else null
	gambar.visible = tekstur != null
	glyph.visible = tekstur == null
	if tekstur != null:
		gambar.texture = tekstur

	status_label.visible = true
	if st.get("terbuka", false):
		gambar.material = null
		status_label.text = str(teks.get("diraih", "Diraih"))
		status_label.add_theme_color_override("font_color", Tema.konversi_teks(WARNA_DIRAIH))
		bar.visible = false
	else:
		gambar.material = BAHAN_KUNCI
		nama.add_theme_color_override("font_color", Tema.konversi_teks(WARNA_NAMA_KUNCI))
		if b.has("progres"):
			status_label.text = str(b["progres"]) % [int(st["nilai"]), int(st["target"])]
		else:
			status_label.text = str(teks.get("progres", "%d / %d %s")) % [int(st["nilai"]), int(st["target"]), str(b.get("satuan", "level"))]
		bar.visible = true
		bar.max_value = float(st["target"])
		bar.value = float(st["nilai"])


func _sorot(masuk: bool):
	modulate = Color(1.12, 1.12, 1.12) if masuk else Color.WHITE


func _gui_input(event: InputEvent):
	if _badge.is_empty():
		return
	var klik = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if klik or event.is_action_pressed("ui_accept"):
		accept_event()
		_buka_detail()


func _buka_detail():
	var p = BadgeDetail.instantiate()
	p.badge = _badge
	p.status = _status
	p.bahan_kunci = BAHAN_KUNCI
	get_tree().current_scene.add_child(p)
	p.tree_exited.connect(_kembalikan_fokus)


func _kembalikan_fokus():
	if is_inside_tree():
		grab_focus()


# Anak-anak kartu tidak boleh menelan klik; semuanya diteruskan ke kartu.
func _abaikan_mouse(n: Node):
	for anak in n.get_children():
		if anak is Control:
			anak.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_abaikan_mouse(anak)
