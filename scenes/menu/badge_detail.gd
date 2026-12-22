extends "res://scenes/ui/popup_dasar.gd"
# Popup "Detail badge": dibuka dengan mengklik kartu badge di menu Badge (lihat badge_slot.gd).
# Badge yang sudah diraih: gambar berwarna, tanggal diraih, pesan, dan dua kartu ringkasan.
# Badge yang belum: gambar abu-abu, deskripsi, dan progres.
# Tata letak ada di badge_detail.tscn; teks di data/teks_ui.json (grup "detail_badge" dan "badge_diraih").

const TeksUI = preload("res://global/teks_ui.gd")
const Badge = preload("res://global/badge.gd")
const WARNA_PIL = Color("5CC98A")

const BULAN = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]

# diisi pemanggil sebelum popup ditambahkan ke tree
var badge: Dictionary = {}
var status: Dictionary = {}
var bahan_kunci: Material = null    # bahan abu-abu untuk badge yang belum diraih


func _ready():
	super()
	var t = TeksUI.data()["detail_badge"]
	var terbuka = bool(status.get("terbuka", false))

	%Judul.text = t["judul"]
	%Silang.tooltip_text = t["tutup"]
	%Tutup.text = t["tutup"]
	%Nama.text = str(badge.get("nama", ""))
	var jalur = str(badge.get("gambar", ""))
	if jalur != "" and ResourceLoader.exists(jalur):
		%Gambar.texture = load(jalur)

	%Diraih.visible = terbuka
	%Belum.visible = not terbuka
	if terbuka:
		var tanggal = Progres.badge_tanggal(str(badge.get("id", "")))
		%Tanggal.text = "✓ " + (t["diraih_pada"] % _format_tanggal(tanggal) if tanggal != "" else t["diraih"])
		%Pesan.text = t["pesan_diraih"]
		%Tanggal.add_theme_color_override("font_color", Tema.konversi_teks(WARNA_PIL))
		_isi_ringkasan()
		%Tutup.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		%Tutup.custom_minimum_size = Vector2(160, 52)
	else:
		%Gambar.material = bahan_kunci
		%BelumJudul.text = t["belum"]
		%Deskripsi.text = str(badge.get("deskripsi", ""))
		%Bar.max_value = float(status.get("target", 1))
		%Bar.value = float(status.get("nilai", 0))
		%Progres.text = _teks_progres()

	%Tutup.grab_focus()
	_munculkan(%Kartu)


func _teks_progres() -> String:
	var n = int(status.get("nilai", 0))
	var target = int(status.get("target", 1))
	if badge.has("progres"):
		return str(badge["progres"]) % [n, target]
	return "%d / %d %s" % [n, target, str(badge.get("satuan", "level"))]


# Dua kartu ringkasan, isinya sama dengan layar "Badge diraih".
func _isi_ringkasan():
	var td = TeksUI.data()["badge_diraih"]
	if str(badge.get("grup_id", "")) == "peran":
		%Ket1.text = td["kartu_level_peran"]
		%Nilai1.text = td["nilai_level_peran"] % [int(status["nilai"]), int(status["target"])]
		%Ket2.text = td["kartu_jalur"]
		%Nilai2.text = td["nilai_jalur"]
	else:
		var h = Badge.hitung(str(badge.get("grup_id", "")))
		%Ket1.text = td["kartu_badge"]
		%Nilai1.text = td["nilai"] % [h[0], h[1]]
		%Ket2.text = td["kartu_level"]
		%Nilai2.text = td["nilai"] % [Badge.total_lulus(), (Global.ROLE_IDS + Global.ROLE_IDS_V2).size() * Badge.LEVEL_PER_PERAN]


# "2026-11-29" -> "29 Nov 2026"
func _format_tanggal(iso: String) -> String:
	var bagian = iso.split("-")
	if bagian.size() != 3:
		return iso
	var bulan = clampi(int(bagian[1]), 1, 12)
	return "%d %s %s" % [int(bagian[2]), BULAN[bulan - 1], bagian[0]]
