extends Control
# Satu level untuk semua 8 peran (Versi 1: t1, t2, ih, th; Versi 2: de, ti, fr, sm).
# Peran dan nomor level diambil dari Global (current_role, current_role_level),
# lalu briefing dan soalnya dibaca dari data/bank_soal.json.
# Tidak ada skor: pemain mendapat koin saat level lulus (dihitung di Global.catat_hasil_level).

# Kerangka layar (bingkai, panel briefing, wadah soal, dialog keluar) ada di quiz_level.tscn.
# Kode ini hanya mengisi teks dari bank soal dan membuat satu layar soal per entri JSON.

const QUESTION_SCENE = preload("res://scenes/game/question_screen.tscn")
const TeksUI = preload("res://global/teks_ui.gd")
const Warna = preload("res://global/warna.gd")

var role_id = ""
var level_no = 1
var role_data
var level_data
var siap = false    # true setelah _ready selesai memuat level

@onready var frame = %WindowFrame
@onready var briefing = %Briefing
@onready var holder = %Holder
@onready var keluar_dialog = %KeluarDialog

var queue = []      # urutan soal yang akan dimainkan
var index = 0       # soal ke berapa yang sedang tampil
var correct = 0
var review = []     # per soal: {benar, judul, pertanyaan, penjelasan, tipe}, dibaca layar hasil
var _hasil_tercatat = false    # true setelah hasil level (lulus, koin, streak) ditulis ke progres; mencegah dobel catat


func _ready():
	role_id = Global.current_role
	if role_id == "":
		# dijalankan langsung dengan F6: pakai level pertama Tier 1 untuk uji coba
		role_id = "t1"
		Global.current_role = "t1"
		Global.current_role_level = 1
	level_no = Global.current_role_level
	role_data = Global.get_role(role_id)
	level_data = Global.get_role_level(role_id, level_no)
	if role_data == null or level_data == null:
		push_error("Soal untuk peran '%s' level %d tidak ditemukan." % [role_id, level_no])
		get_tree().change_scene_to_file.call_deferred(Global.ROLE_SELECT_SCENE)
		return

	if level_data["soal"].size() == 0:
		push_warning("Level '%s' level %d belum punya soal." % [role_id, level_no])
		get_tree().change_scene_to_file.call_deferred(Global.scene_pilih_level(role_id))
		return

	frame.level_title = TeksUI.data()["briefing"]["judul_level"] % [role_data["nama"], level_no, level_data["judul"]]
	frame.header.set_level(frame.level_title)   # _ready bingkai sudah jalan, jadi judul diset ulang

	briefing.set_headline("%s\n[i][color=%s]%s[/color][/i]" % [level_data["judul"], Warna.hex("oranye"), TeksUI.data()["briefing"]["dari_mentor"]])
	briefing.set_story(_briefing_text())

	for q in level_data["soal"]:
		var qs = QUESTION_SCENE.instantiate()
		qs.data = q
		qs.role_id = role_id
		qs.level_title = level_data["judul"]
		holder.add_child(qs)
		qs.hide()
		qs.answered.connect(_on_question_answered)
		qs.next_pressed.connect(_on_question_next_pressed)

	# urutan soal diacak setiap sesi
	queue = holder.get_children()
	queue.shuffle()
	frame.set_progress(0, queue.size(), 0, 0, TeksUI.data()["bingkai"]["nama_soal"])
	siap = true
	if Global.skip_briefing:
		Global.skip_briefing = false
		_on_briefing_start_pressed()


func _briefing_text():
	var baris = []
	for b in level_data["briefing"]:
		baris.append(_esc(b))
	var teks = TeksUI.data()["briefing"]
	var text = "\n\n".join(baris)
	text += "\n\n[color=%s]%s[/color]" % [Warna.hex("abu"), teks["target"] % [Global.min_correct_untuk(level_data["soal"].size()), level_data["soal"].size(), level_data["info_soal"]]]
	text += "\n\n[b]%s[/b]" % teks["istilah_kunci"]
	for id in level_data["istilah_kunci"]:
		var t: Variant = Global.get_istilah(id)
		if t != null:
			text += "\n• [color=%s]%s[/color]: %s" % [Warna.hex("oranye"), _esc(t["istilah"]), _esc(t["arti"])]
	return text


func _on_briefing_start_pressed():
	briefing.hide()
	holder.show()
	show_question()


func _on_briefing_secondary_pressed():
	get_tree().change_scene_to_file(Global.scene_pilih_level(role_id))


func show_question():
	queue[index].start(index + 1, queue.size())
	frame.set_progress(index + 1, queue.size(), correct, index, TeksUI.data()["bingkai"]["nama_soal"])


func _on_question_answered(is_right):
	var soal = queue[index].data
	review.append({"benar": is_right, "judul": str(soal["skenario"][0]), "pertanyaan": soal["pertanyaan"], "penjelasan": soal["penjelasan"], "tipe": str(soal.get("tipe", ""))})
	if is_right:
		correct += 1
	frame.set_progress(index + 1, queue.size(), correct, index + 1, TeksUI.data()["bingkai"]["nama_soal"])
	# Soal terakhir sudah dijawab: simpan hasil dan streak sekarang juga, jangan menunggu tombol "Lanjut",
	# supaya tetap tersimpan kalau pemain keluar (Esc atau menutup game) sebelum menekannya.
	if index + 1 >= queue.size():
		_catat_hasil()


# Menulis hasil level ke progres satu kali saja (aman dipanggil berulang).
func _catat_hasil():
	if _hasil_tercatat:
		return
	_hasil_tercatat = true
	Global.catat_hasil_level(role_id, level_no, correct, queue.size(), Global.min_correct_untuk(queue.size()), level_data.get("outro", ""), review)


func _on_question_next_pressed():
	queue[index].hide()
	index += 1
	if index >= queue.size():
		_catat_hasil()    # biasanya sudah tercatat saat soal terakhir dijawab; ini hanya pengaman
		Global.lanjut_setelah_level()
	else:
		show_question()


# Esc di layar briefing: kembali ke daftar level. Saat soal berjalan, Esc menampilkan
# konfirmasi dulu supaya progres level tidak hilang tanpa sengaja.
func _unhandled_input(event):
	if not siap or not event.is_action_pressed("aksi_kembali"):
		return
	if briefing.visible:
		get_viewport().set_input_as_handled()
		_on_briefing_secondary_pressed()
	elif holder.visible and not keluar_dialog.visible:
		get_viewport().set_input_as_handled()
		if _hasil_tercatat:
			keluar_dialog.dialog_text = "Hasil level ini dan streakmu sudah tersimpan. Kamu bisa keluar sekarang."
			keluar_dialog.ok_button_text = "Keluar"
		keluar_dialog.popup_centered()


func _esc(text):
	return str(text).replace("[", "[lb]")
