extends HBoxContainer
# Bilah atas: logo, judul level, chip streak (klik untuk membuka rincian streak), jam, dan jumlah koin.

const TeksUI = preload("res://global/teks_ui.gd")
const StreakPopup = preload("res://scenes/ui/streak_popup.tscn")

@onready var level_label = %LevelLabel
@onready var clock_label = %ClockLabel
@onready var score_chip = %ScoreChip
@onready var score_label = %ScoreLabel
@onready var streak_chip: Button = %StreakChip

var _popup = null


func _ready():
	update_clock()
	streak_chip.text = TeksUI.data()["streak"]["chip"] % Progres.streak_sekarang()
	_perbarui_koin()
	Progres.koin_berubah.connect(_perbarui_koin)


# dipanggil tiap 1 detik oleh node ClockTimer (sinyal timeout)
func _on_clock_timer_timeout():
	update_clock()


func update_clock():
	var t = Time.get_time_dict_from_system()
	var h = t["hour"]
	var suffix = "AM"
	if h >= 12:
		suffix = "PM"
	h = h % 12
	if h == 0:
		h = 12
	clock_label.text = "%d:%02d %s" % [h, t["minute"], suffix]


func set_level(text):
	level_label.text = text


func set_score_visible(value):
	score_chip.visible = value


func set_streak_visible(value):
	streak_chip.visible = value


func _perbarui_koin():
	score_label.text = TeksUI.data()["bingkai"]["koin"] % Progres.koin()


func _buka_streak():
	if is_instance_valid(_popup) or get_tree().paused:
		return
	_popup = StreakPopup.instantiate()
	add_child(_popup)
	_popup.tree_exited.connect(streak_chip.grab_focus)
