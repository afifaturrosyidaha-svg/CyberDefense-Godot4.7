extends HBoxContainer
# Satu layar soal untuk semua peran.
# Kerangka layar (panel kiri/kanan, tombol, border hijau/merah, sfx) ada di question_screen.tscn.
# Isi soal dibangun dari kode berdasarkan data (data/bank_soal.json),
# jadi menambah soal cukup menambah entri JSON, tanpa scene baru.
# Empat tipe soal: "putuskan" (keputusan lalu alasan), "pilih" (4 opsi), "urutkan" (susun langkah),
# "pilih_banyak" (centang baris log).
#
# Dipakai oleh quiz_level.gd:
#   var qs = QUESTION_SCENE.instantiate()   # question_screen.tscn
#   qs.data = soal; qs.role_id = "t2"; qs.level_title = "..."
#   add_child(qs)  ->  qs.start(nomor, total)

signal answered(is_right)
signal next_pressed

const Istilah = preload("res://global/istilah.gd")
const TeksUI = preload("res://global/teks_ui.gd")
const Warna = preload("res://global/warna.gd")
const EvidencePanel = preload("res://scenes/game/evidence_panel.gd")
const OPTION_BUTTON = preload("res://scenes/game/option_button.tscn")
const DECISION_BUTTON = preload("res://scenes/game/decision_button.tscn")
const ISTILAH_BUTTON = preload("res://scenes/game/istilah_button.tscn")
const CHECK_ROW = preload("res://scenes/game/check_row.tscn")
const CheckRowSkrip = preload("res://scenes/game/check_row.gd")
const TIPS_BERBURU = preload("res://scenes/game/tips_berburu.tscn")

var data = {}
var role_id = ""
var level_title = ""

var is_answered = false
var selected = ""              # tipe pilih: id opsi yang dipilih
var picked = []                # tipe urutkan: id langkah sesuai urutan klik
var correct_order = []         # tipe urutkan: urutan benar (id)
var step_display = []          # tipe urutkan: id langkah sesuai urutan tampil (sudah diacak)
var step_buttons = {}          # id langkah -> Button
var step_texts = {}            # id langkah -> teks
var option_buttons = []        # tipe pilih: [{button, id, benar, teks}]
var check_rows = []            # tipe pilih_banyak: [{box, no, teks, mencurigakan}]
var decision = ""              # tipe putuskan: keputusan yang dipilih
var decision_buttons = {}      # tipe putuskan: teks keputusan -> Button
var reason_id = ""             # tipe putuskan: id alasan yang dipilih
var reason_buttons = []        # tipe putuskan: [{button, id, benar, teks}]
var istilah_ditemukan = []     # istilah glosarium yang muncul di soal ini (tooltip)
var istilah_buttons = []       # tombol istilah (bisa difokus dengan Tab)

# Node statis dibuat di question_screen.tscn; yang dibuat lewat kode hanya isi soal (opsi jawaban, bukti).
@onready var story_scroll = %StoryScroll
@onready var story_box = %StoryBox
@onready var case_label = %CaseLabel
@onready var title_label = %TitleLabel
@onready var mentor = %Mentor
@onready var qbox = %QBox
@onready var question_label = %QuestionLabel
@onready var question_text = %QuestionText
@onready var answer_scroll = %AnswerScroll
@onready var answer_box = %AnswerBox
@onready var action_row = %ActionRow
@onready var reset_button = %ResetButton
@onready var submit_button = %SubmitButton
@onready var next_button = %NextButton
@onready var db_label = %DbLabel
@onready var body_scroll = %BodyScroll
@onready var body_box = %BodyBox
@onready var border_green = %BorderGreen
@onready var border_red = %BorderRed
@onready var sfx_ok = %SfxOk
@onready var sfx_bad = %SfxBad
@onready var tip_label = %TipLabel
@onready var query_label = %QueryLabel
@onready var info_baris = %InfoBaris
@onready var evidence_box = %EvidenceBox
@onready var log_section = %LogSection
@onready var log_title = %LogTitle
@onready var log_rows = %LogRows
@onready var istilah_section = %IstilahSection
@onready var istilah_flow = %IstilahFlow
@onready var arti_label = %ArtiLabel
@onready var tinjau_label = %TinjauLabel
@onready var dec_box = %DecBox                  # tipe putuskan: baris tombol keputusan
@onready var decision_row = %DecisionRow
@onready var reason_box = %ReasonBox            # tipe putuskan: daftar alasan (langkah 2)


func _ready():
	sfx_ok.volume_db = Progres.sfx_db()
	sfx_bad.volume_db = Progres.sfx_db()
	_populate()


# ---------------------------------------------------------------- tampilan
# Kerangka layar ada di question_screen.tscn. Fungsi di bawah hanya untuk bagian yang
# bergantung pada data soal, jadi memang harus dibuat lewat kode.

# Saat soal tampil, area cerita (judul, Kak Haechan, arahannya) diberi tinggi sebesar isinya supaya tidak
# terpotong; sisa ruang dipakai area jawaban yang bisa digulir. Setelah dijawab, area cerita mengisi sisa
# ruang dan bisa digulir kalau penjelasan Kak Haechan panjang.
func _fit_story():
	if story_scroll == null or story_box == null:
		return
	if is_answered:
		story_scroll.custom_minimum_size.y = 0
	else:
		story_scroll.custom_minimum_size.y = story_box.get_combined_minimum_size().y


# ---------------------------------------------------------------- isi soal

func _populate():
	var teks = TeksUI.data()
	var tipe = data["tipe"]
	case_label.text = teks["layar_soal"]["judul_kasus"] % [str(data["id"]).to_upper(), teks["tipe_nama"].get(tipe, "")]
	title_label.text = level_title
	question_text.text = data["pertanyaan"]
	db_label.text = teks["layar_soal"]["database"] % EvidencePanel.nama_db(role_id)
	tip_label.text = EvidencePanel.teks_tip(role_id)
	query_label.text = EvidencePanel.teks_query(role_id, data, level_title)
	info_baris.text = EvidencePanel.teks_info(data)
	info_baris.visible = EvidencePanel.tampilkan_info(data)

	# tooltip glosarium: kemunculan pertama tiap istilah per layar (GDD bagian 9)
	var sudah = {}
	var tanpa = data.get("tanpa_tooltip", [])
	var daftar = Global.get_all_istilah()
	# Kalau level punya daftar istilah_kunci, hanya istilah itu yang dicari. Tombol "istilah di soal ini"
	# selalu sama dengan istilah yang bergaris bawah di teks log/opsi: istilah yang tidak ada di teks tidak tampil.
	var kunci = _istilah_kunci_level()
	if not kunci.is_empty():
		daftar = daftar.filter(func(t): return kunci.has(str(t.get("id", ""))))
	var hasil_skenario = Istilah.tandai(EvidencePanel.skenario_tampil(data), daftar, tanpa, sudah)
	var hasil_metrik = Istilah.tandai(Istilah.teks_metrik(data), daftar, tanpa, sudah)
	var hasil_opsi = Istilah.tandai(_teks_opsi(), daftar, tanpa, sudah)
	istilah_ditemukan = hasil_skenario["ditemukan"] + hasil_metrik["ditemukan"] + hasil_opsi["ditemukan"]
	if tipe == "pilih_banyak" and kunci.is_empty():
		_tambah_istilah_hipotesis(daftar)

	EvidencePanel.bangun(evidence_box, data, hasil_skenario["bbcode"], teks["judul_blok"].get(tipe, "bukti"))
	if tipe == "putuskan":
		_build_putuskan()
	elif tipe == "pilih":
		_build_pilih()
	elif tipe == "urutkan":
		_build_urutkan()
	else:
		_build_pilih_banyak()
	_isi_istilah_row()
	# penanda internal untuk peninjau, tidak ditampilkan ke pemain di build rilis
	tinjau_label.visible = data.get("tinjau_soc", false) and OS.is_debug_build()


# Daftar id istilah_kunci untuk level yang sedang dimainkan (kosong kalau level tidak punya).
func _istilah_kunci_level() -> Array:
	var level = Global.get_role_level(role_id, Global.current_role_level)
	if level == null:
		return []
	return level.get("istilah_kunci", [])


# Teks opsi/langkah/baris yang tampil di soal ini (dipakai untuk mencari istilah glosarium).
# Kata "Hipotesis" tidak lagi muncul di teks soal (diwakili label kartu), tetapi istilahnya tetap
# ditampilkan di daftar "istilah di soal ini".
func _tambah_istilah_hipotesis(daftar):
	for t in istilah_ditemukan:
		if str(t.get("id", "")) == "hipotesis":
			return
	for t in daftar:
		if str(t.get("id", "")) == "hipotesis":
			istilah_ditemukan.push_front(t)
			return


func _teks_opsi():
	var out = []
	for o in data.get("keputusan", {}).get("opsi", []):
		out.append(str(o))
	for o in data.get("alasan", {}).get("opsi", []):
		out.append(str(o["teks"]))
	for o in data.get("opsi", []):
		out.append(str(o["teks"]))
	for s in data.get("langkah", []):
		out.append(str(s["teks"]))
	for b in data.get("baris", []):
		out.append(str(b["teks"]))
	return out


# Tombol istilah: bisa dijangkau dengan Tab, arti tampil saat kursor atau fokus ada di tombol.
# Wadahnya (IstilahSection) ada di scene; kode hanya membuat satu tombol per istilah.
func _isi_istilah_row():
	if istilah_ditemukan.is_empty():
		return
	istilah_section.visible = true
	for t in istilah_ditemukan:
		var b = ISTILAH_BUTTON.instantiate()
		b.text = str(t["istilah"])
		b.tooltip_text = TeksUI.data()["layar_soal"]["apa_artinya"] + "\n" + str(t["arti"])
		b.mouse_entered.connect(_tampil_arti.bind(t))
		b.focus_entered.connect(_tampil_arti.bind(t))
		b.pressed.connect(_tampil_arti.bind(t))
		istilah_buttons.append(b)
		istilah_flow.add_child(b)


# Tooltip untuk tombol jawaban: arti netral istilah glosarium yang muncul di teks tombol itu
# (hanya istilah yang sudah ditandai di soal ini; arti tidak memberi petunjuk jawaban).
func _tooltip_istilah(teks):
	if istilah_ditemukan.is_empty():
		return ""
	var hasil = Istilah.tandai([str(teks)], istilah_ditemukan, data.get("tanpa_tooltip", []), {})
	if hasil["ditemukan"].is_empty():
		return ""
	var baris = [TeksUI.data()["layar_soal"]["apa_artinya"]]
	for t in hasil["ditemukan"]:
		baris.append("%s: %s" % [str(t["istilah"]), str(t["arti"])])
	return "\n".join(baris)


func _tampil_arti(t):
	arti_label.text = "%s: %s" % [str(t["istilah"]), str(t["arti"])]


func _build_putuskan():
	# Langkah 1 (tombol keputusan) tepat di bawah pertanyaan; Langkah 2 (alasan) di area gulir di bawahnya.
	# DecBox dan ReasonBox ada di scene; kode membuat tombolnya dari data soal.
	var kep = data["keputusan"]["opsi"]
	for i in range(kep.size()):
		var b = DECISION_BUTTON.instantiate()
		b.text = "%s  [%d]" % [str(kep[i]).to_upper(), i + 1]
		b.theme_type_variation = _varian_keputusan(kep[i])
		b.pressed.connect(_on_decision_pressed.bind(kep[i]))
		decision_row.add_child(b)
		decision_buttons[kep[i]] = b

	# alasan diacak; kunci jawaban memakai id, bukan huruf
	var opts = data["alasan"]["opsi"].duplicate(true)
	if data.get("acak_opsi", true):
		opts.shuffle()
	for i in range(opts.size()):
		var rb = OPTION_BUTTON.instantiate()
		rb.text = "[%d]  %s" % [i + 1, opts[i]["teks"]]
		rb.tooltip_text = _tooltip_istilah(opts[i]["teks"])
		rb.pressed.connect(_on_reason_pressed.bind(opts[i]["id"]))
		reason_box.add_child(rb)
		reason_buttons.append({"button": rb, "id": opts[i]["id"], "benar": opts[i]["benar"], "teks": opts[i]["teks"]})
	submit_button.disabled = true


# Warna tombol keputusan: Eskalasi merah, Tutup biru (tombol keputusan lain memakai gaya biasa).
func _varian_keputusan(teks):
	var t = str(teks).to_lower()
	if t == "eskalasi":
		return &"ButtonRed"
	if t == "tutup":
		return &"ButtonBlue"
	return &"ButtonGhost"


func _build_pilih():
	var opts = data["opsi"].duplicate(true)
	if data.get("acak_opsi", true):
		opts.shuffle()
	for i in range(opts.size()):
		var b = OPTION_BUTTON.instantiate()
		b.text = "[%d]  %s" % [i + 1, opts[i]["teks"]]
		b.tooltip_text = _tooltip_istilah(opts[i]["teks"])
		b.pressed.connect(_on_option_pressed.bind(opts[i]["id"]))
		answer_box.add_child(b)
		option_buttons.append({"button": b, "id": opts[i]["id"], "benar": opts[i]["benar"], "teks": opts[i]["teks"]})
	submit_button.disabled = true


func _build_urutkan():
	var steps = data["langkah"].duplicate(true)
	for s in steps:
		correct_order.append(s["id"])
		step_texts[s["id"]] = s["teks"]
	# acak, dan jamin urutan tampil tidak sama dengan urutan benar
	for i in range(20):
		steps.shuffle()
		var ids = []
		for s in steps:
			ids.append(s["id"])
		if ids != correct_order:
			break
	for i in range(steps.size()):
		var id = steps[i]["id"]
		step_display.append(id)
		var b = OPTION_BUTTON.instantiate()
		b.text = "[%d]  %s" % [i + 1, steps[i]["teks"]]
		b.tooltip_text = _tooltip_istilah(steps[i]["teks"])
		b.pressed.connect(_on_step_pressed.bind(id))
		answer_box.add_child(b)
		step_buttons[id] = b
	reset_button.visible = true
	submit_button.disabled = true


func _build_pilih_banyak():
	log_section.visible = true
	log_title.text = TeksUI.data()["layar_soal"]["judul_log"] % data["baris"].size()
	var lebar_waktu = CheckRowSkrip.lebar_kolom_waktu(data["baris"])
	for r in data["baris"]:
		var cb = CHECK_ROW.instantiate()
		cb.siapkan(r["no"], r["teks"], lebar_waktu)
		cb.toggled.connect(_perbarui_ditandai)
		log_rows.add_child(cb)
		check_rows.append({"box": cb, "no": r["no"], "teks": r["teks"], "mencurigakan": r["mencurigakan"]})
	_tambah_tips_berburu()
	submit_button.disabled = false


# Tips singkat di panel kiri (ruang kosong di bawah pertanyaan); hilang setelah jawaban dikirim.
func _tambah_tips_berburu():
	var teks = TeksUI.data()["tips_berburu"]
	var kartu = TIPS_BERBURU.instantiate()
	answer_box.add_child(kartu)
	kartu.get_node("%Judul").text = teks["judul"]
	var butir = []
	for b in teks["butir"]:
		butir.append("• " + _esc(b))
	kartu.get_node("%Butir").text = "\n".join(butir)


# Memperbarui baris "ditandai N baris" di konsol setiap kali centang berubah.
func _perbarui_ditandai(_pressed = false):
	var n = 0
	for row in check_rows:
		if row["box"].button_pressed:
			n += 1
	query_label.text = EvidencePanel.teks_query(role_id, data, level_title, n)


# ---------------------------------------------------------------- alur soal

# Dipanggil quiz_level.gd saat soal ini giliran tampil.
func start(number, total):
	is_answered = false
	var teks_soal = TeksUI.data()["layar_soal"]
	question_label.text = teks_soal["pertanyaan_header"] % [number, total]
	if number == total:
		next_button.text = teks_soal["tombol_lanjut_selesai"]
	else:
		next_button.text = teks_soal["tombol_lanjut_biasa"]
	mentor.set_mood("neutral")
	mentor.set_text(TeksUI.data()["tips"].get(data["tipe"], ""))
	border_green.hide()
	border_red.hide()
	question_label.show()
	question_text.show()
	answer_scroll.show()
	answer_box.show()
	dec_box.visible = data["tipe"] == "putuskan"
	action_row.show()
	qbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	story_scroll.size_flags_vertical = Control.SIZE_FILL
	_fit_story()
	_fit_story.call_deferred()
	next_button.hide()
	story_scroll.scroll_vertical = 0
	body_scroll.scroll_vertical = 0
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func _on_decision_pressed(teks):
	if is_answered:
		return
	decision = teks
	for k in decision_buttons:
		decision_buttons[k].modulate = Warna.warna("penuh") if k == decision else Warna.warna("redup_pilihan")
	reason_box.visible = true
	submit_button.disabled = (reason_id == "")


func _on_reason_pressed(id):
	if is_answered or decision == "":
		return
	reason_id = id
	for rb in reason_buttons:
		rb["button"].theme_type_variation = &"ButtonOrange" if rb["id"] == reason_id else &"ButtonGhost"
	submit_button.disabled = false


func _on_option_pressed(id):
	if is_answered:
		return
	selected = id
	for ob in option_buttons:
		if ob["id"] == selected:
			ob["button"].theme_type_variation = &"ButtonOrange"
		else:
			ob["button"].theme_type_variation = &"ButtonGhost"
	submit_button.disabled = false


func _on_step_pressed(id):
	if is_answered or picked.has(id):
		return
	picked.append(id)
	var b = step_buttons[id]
	b.text = "%d.  %s" % [picked.size(), step_texts[id]]
	b.theme_type_variation = &"ButtonOrange"
	submit_button.disabled = picked.size() < step_display.size()


func _on_reset_pressed():
	if is_answered:
		return
	picked.clear()
	for i in range(step_display.size()):
		var id = step_display[i]
		step_buttons[id].text = "[%d]  %s" % [i + 1, step_texts[id]]
		step_buttons[id].theme_type_variation = &"ButtonGhost"
	submit_button.disabled = true


func _on_submit_pressed():
	if is_answered:
		return
	var tipe = data["tipe"]
	var is_right = false
	var expected = ""
	var half = false
	var sorot_benar = Warna.warna("sorot_benar")
	var sorot_salah = Warna.warna("sorot_salah")
	var sorot_redup = Warna.warna("sorot_redup")

	if tipe == "putuskan":
		if decision == "" or reason_id == "":
			return
		var kep_benar = data["keputusan"]["benar"]
		var alasan_benar_id = ""
		var alasan_benar_teks = ""
		for rb in reason_buttons:
			if rb["benar"]:
				alasan_benar_id = rb["id"]
				alasan_benar_teks = rb["teks"]
		var kep_ok = (decision == kep_benar)
		var alasan_ok = (reason_id == alasan_benar_id)
		is_right = kep_ok and alasan_ok
		half = kep_ok and not alasan_ok
		expected = "%s\n%s" % [kep_benar, TeksUI.data()["layar_soal"]["alasan_benar"] % alasan_benar_teks]
		# Saat salah, kunci jawaban tidak disorot: pemain harus mencoba lagi tanpa melihat jawabannya.
		for k in decision_buttons:
			var db = decision_buttons[k]
			db.disabled = true
			if is_right and k == kep_benar:
				db.modulate = sorot_benar
			elif k == decision and not is_right:
				db.modulate = sorot_salah
			else:
				db.modulate = sorot_redup
		for rb in reason_buttons:
			rb["button"].disabled = true
			if is_right and rb["id"] == alasan_benar_id:
				rb["button"].modulate = sorot_benar
			elif rb["id"] == reason_id and not is_right:
				rb["button"].modulate = sorot_salah
			else:
				rb["button"].modulate = sorot_redup

	elif tipe == "pilih":
		if selected == "":
			return
		var correct_id = ""
		for ob in option_buttons:
			if ob["benar"]:
				correct_id = ob["id"]
				expected = ob["teks"]
		is_right = (selected == correct_id)
		# Saat salah, opsi yang benar tidak disorot (jawaban baru terbuka setelah level lulus).
		for ob in option_buttons:
			ob["button"].disabled = true
			if is_right and ob["id"] == correct_id:
				ob["button"].modulate = sorot_benar
			elif ob["id"] == selected and not is_right:
				ob["button"].modulate = sorot_salah
			else:
				ob["button"].modulate = sorot_redup

	elif tipe == "urutkan":
		if picked.size() < step_display.size():
			return
		is_right = (picked == correct_order)
		var lines = []
		for i in range(correct_order.size()):
			lines.append("%d. %s" % [i + 1, step_texts[correct_order[i]]])
		expected = "\n".join(lines)

	else:
		is_right = true
		var nums = []
		var teks_log = TeksUI.data()["layar_soal"]
		for row in check_rows:
			if (row["box"].button_pressed) != row["mencurigakan"]:
				is_right = false
			if row["mencurigakan"]:
				nums.append(str(int(row["no"])))
		for row in check_rows:
			var dipilih = row["box"].button_pressed
			# Saat salah, baris tidak ditandai tepat/terlewat supaya kunci jawaban tidak terbuka.
			if is_right and row["mencurigakan"] and dipilih:
				row["box"].tandai("tepat", teks_log["log_tepat"])
			else:
				row["box"].tandai("redup")
			row["box"].mouse_filter = Control.MOUSE_FILTER_IGNORE
		expected = "Baris " + ", ".join(nums)

	_finish(is_right, expected, half)


func _finish(is_right, expected, half = false):
	is_answered = true
	if is_right:
		sfx_ok.play()
		border_green.show()
		mentor.set_mood("happy")
		mentor.set_text("[color=%s][b]%s[/b][/color]\n\n%s" % [Warna.hex("hijau"), _acak(TeksUI.data()["umpan_benar"]), _esc(data["penjelasan"])])
	else:
		sfx_bad.play()
		border_red.show()
		mentor.set_mood("sad")
		var daftar_salah = TeksUI.data()["umpan_salah"]
		if data["tipe"] == "pilih_banyak":
			daftar_salah = TeksUI.data().get("umpan_salah_log", daftar_salah)
		var kepala = _acak(daftar_salah)
		if half:
			kepala = TeksUI.data()["umpan_setengah"]
		# Kunci jawaban dan penjelasan sengaja disembunyikan; penjelasan terbuka di layar hasil setelah level lulus.
		mentor.set_text("[color=%s][b]%s[/b][/color]\n\n%s" % [Warna.hex("merah"), kepala, TeksUI.data()["layar_soal"]["kunci_disembunyikan"]])
	# pertanyaan sudah dijawab: sembunyikan supaya penjelasan mentor punya ruang
	question_label.hide()
	question_text.hide()
	answer_scroll.hide()
	dec_box.hide()
	action_row.hide()
	qbox.size_flags_vertical = Control.SIZE_FILL
	story_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	story_scroll.custom_minimum_size.y = 0
	next_button.show()
	story_scroll.scroll_vertical = 0
	answered.emit(is_right)


func _acak(daftar):
	return daftar[randi() % daftar.size()]


func _on_next_pressed():
	next_pressed.emit()


# ---------------------------------------------------------------- keyboard

# Memakai _input (bukan _unhandled_input) supaya Enter tetap mengirim jawaban walau ada tombol yang
# sedang difokus lewat Tab. Pengecualian: tombol Ulangi dan tombol istilah tetap memakai Enter sendiri.
# Tombol-tombol ini (aksi_kirim, aksi_lanjut, pilih_1..pilih_9) adalah InputMap action di project.godot,
# jadi pemain bisa mengubah bindingnya lewat Project Settings > Input Map tanpa menyentuh kode ini.
func _input(event):
	if not is_visible_in_tree():
		return
	if not event.is_pressed():
		return
	var is_enter = event.is_action_pressed("aksi_kirim")
	var fokus = get_viewport().gui_get_focus_owner()
	if is_enter and fokus != null and (fokus == reset_button or istilah_buttons.has(fokus)):
		return

	if is_answered:
		if is_enter or event.is_action_pressed("aksi_lanjut"):
			get_viewport().set_input_as_handled()
			_on_next_pressed()
		return

	if is_enter:
		get_viewport().set_input_as_handled()
		_on_submit_pressed()
		return

	var index = -1
	for i in range(9):
		if event.is_action_pressed("pilih_%d" % (i + 1)):
			index = i
			break
	if index == -1:
		return
	if data["tipe"] == "putuskan":
		if reason_box.visible:
			if index < reason_buttons.size():
				get_viewport().set_input_as_handled()
				_on_reason_pressed(reason_buttons[index]["id"])
		elif index < data["keputusan"]["opsi"].size():
			get_viewport().set_input_as_handled()
			_on_decision_pressed(data["keputusan"]["opsi"][index])
	elif data["tipe"] == "pilih" and index < option_buttons.size():
		get_viewport().set_input_as_handled()
		_on_option_pressed(option_buttons[index]["id"])
	elif data["tipe"] == "urutkan" and index < step_display.size():
		get_viewport().set_input_as_handled()
		_on_step_pressed(step_display[index])


# Teks dari data bisa memuat tanda [ ], jadi dibuat aman untuk bbcode mentor.
func _esc(text):
	return str(text).replace("[", "[lb]")
