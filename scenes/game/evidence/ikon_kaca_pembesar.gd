extends Control
# Ikon kaca pembesar yang digambar lewat kode (tanpa berkas gambar), dipakai di kartu hipotesis.

const Warna = preload("res://global/warna.gd")


func _draw():
	var warna = Warna.warna("oranye")
	var s = minf(size.x, size.y)
	var pusat = Vector2(s * 0.42, s * 0.42)
	var jari = s * 0.30
	draw_arc(pusat, jari, 0.0, TAU, 32, warna, 2.5, true)
	var arah = Vector2(1, 1).normalized()
	draw_line(pusat + arah * jari, Vector2(s * 0.92, s * 0.92), warna, 3.5, true)
