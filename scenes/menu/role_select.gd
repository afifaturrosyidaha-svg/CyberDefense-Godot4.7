extends Control
# Layar Pilih Peran: 8 kartu peran (4 Versi 1 dan 4 Versi 2, semuanya sudah punya soal)
# dalam satu baris yang digulir ke samping. Cara menggeser:
#   - roda mouse (di atas baris kartu) atau geser dua jari di trackpad,
#   - tombol panah kiri/kanan di keyboard,
#   - menyeret scrollbar di bawah kartu.
# Setiap kartu membuka layar pilih level peran itu.
# Semua node (kartu, tombol, label petunjuk) sudah didefinisikan di role_select.tscn; skrip ini hanya logika geser.

const LANGKAH_KARTU = 498.0     # lebar kartu (480) + jarak antar kartu (18)
const LANGKAH_RODA = 110.0      # satu "klik" roda mouse (diperkecil supaya geser terasa nyaman, tidak melompat jauh)

@onready var scroll: ScrollContainer = %CardScroll

var tween: Tween
var tujuan = 0.0


func _maks_gulir() -> float:
	var bar = scroll.get_h_scroll_bar()
	return maxf(0.0, bar.max_value - bar.page)


func _geser(delta, durasi = 0.4):
	var dasar = tujuan if (tween != null and tween.is_valid()) else float(scroll.scroll_horizontal)
	tujuan = clampf(dasar + delta, 0.0, _maks_gulir())
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(scroll, "scroll_horizontal", int(tujuan), durasi).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# _input (bukan gui_input) supaya roda mouse tetap menggeser walau kursor ada di atas kartu atau tombol.
func _input(event):
	if scroll == null or not scroll.is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.pressed:
		if not scroll.get_global_rect().has_point(event.position):
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_LEFT:
			get_viewport().set_input_as_handled()
			_geser(-LANGKAH_RODA, 0.4)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			get_viewport().set_input_as_handled()
			_geser(LANGKAH_RODA, 0.4)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_LEFT:
			get_viewport().set_input_as_handled()
			_geser(-LANGKAH_KARTU, 0.5)
		elif event.keycode == KEY_RIGHT:
			get_viewport().set_input_as_handled()
			_geser(LANGKAH_KARTU, 0.5)
