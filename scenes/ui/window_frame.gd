extends Control
# Bingkai jendela yang dipakai semua layar: background, header, title bar.
# Isi tiap layar dimasukkan ke node Content (lihat scene menu / level).

const TeksUI = preload("res://global/teks_ui.gd")

@export var level_title: String = "Menu utama"
@export var show_progress: bool = false
@export var show_score: bool = true    # chip jumlah koin di header
@export var show_streak: bool = true   # chip streak di header; dimatikan di menu utama

@onready var header = %Header
@onready var progress_row = %ProgressRow
@onready var progress_label = %ProgressLabel
@onready var progress_bar = %ProgressBar


func _ready():
	_selaraskan_latar()
	Tema.berubah.connect(_selaraskan_latar)
	header.set_level(level_title)
	progress_row.visible = show_progress
	header.set_score_visible(show_score)
	header.set_streak_visible(show_streak)


# Ilustrasi latar (bg.svg) dirancang gelap; di tema terang disembunyikan dan warna latar polos dari Tema yang tampil.
func _selaraskan_latar():
	$Background.visible = not Tema.terang_aktif()


# number = alert yang sedang tampil, answered = alert yang sudah dijawab
func set_progress(number, total, correct, answered, noun = "Alert"):
	progress_bar.max_value = total
	progress_bar.value = answered
	progress_label.text = TeksUI.data()["bingkai"]["progres"] % [noun, number, total, correct]

