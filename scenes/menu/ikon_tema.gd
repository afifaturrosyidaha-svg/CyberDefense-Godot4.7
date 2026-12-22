extends Control
# Ikon kecil untuk tombol pilihan tema, digambar lewat kode supaya warnanya selalu mengikuti warna teks tema
# yang aktif (terang maupun gelap): 0 = terang (matahari), 1 = gelap (bulan sabit).

@export_enum("Terang", "Gelap") var jenis = 0


func _ready():
	custom_minimum_size = Vector2(32, 32)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Tema.berubah.connect(queue_redraw)


func _notification(what):
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw():
	var c = get_theme_color("font_color", "Button")
	var p = size / 2.0
	match jenis:
		0:
			draw_arc(p, 5.5, 0.0, TAU, 28, c, 2.0)
			for i in 8:
				var arah = Vector2.from_angle(i * TAU / 8.0)
				draw_line(p + arah * 9.0, p + arah * 12.5, c, 2.0)
		1:
			var luar = PackedVector2Array()
			var dalam = PackedVector2Array()
			for i in 40:
				var a = i * TAU / 40.0
				luar.append(p + Vector2.from_angle(a) * 10.5)
				dalam.append(p + Vector2(5.5, -4.5) + Vector2.from_angle(a) * 8.5)
			for bentuk in Geometry2D.clip_polygons(luar, dalam):
				draw_colored_polygon(bentuk, c)
