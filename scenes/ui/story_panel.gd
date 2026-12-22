extends PanelContainer
# Layar teks (judul + cerita + foto mentor + 3 tombol: utama, sekunder, tambahan).
# Dipakai di menu utama, briefing level, dan layar hasil.
# Teksnya diisi lewat Inspector di scene yang memakainya.

const Avatar = preload("res://global/avatar.gd")

signal start_pressed
signal secondary_pressed
signal tertiary_pressed

@export_multiline var headline: String = ""
@export_multiline var story: String = ""
@export var start_text: String = "Mulai"
@export var secondary_text: String = ""
@export var tertiary_text: String = ""
@export var avatar_texture: Texture2D
# Kalau diisi (bukan 0,0), ukuran minimum avatar diganti, misalnya untuk gambar full body yang tinggi.
@export var avatar_min_size: Vector2 = Vector2.ZERO
# Kalau diisi (pilih .tscn dari FileSystem), tombol langsung pindah ke scene itu.
@export_file("*.tscn") var start_scene: String = ""
@export_file("*.tscn") var secondary_scene: String = ""
@export_file("*.tscn") var tertiary_scene: String = ""

@onready var headline_label = %Headline
@onready var story_label = %StoryText
@onready var avatar = %Avatar
@onready var start_button = %StartButton
@onready var secondary_button = %SecondaryButton
@onready var tertiary_button = %TertiaryButton


func _ready():
	story_label.draw.connect(_ukur_cerita)
	story_label.get_parent().resized.connect(_ukur_cerita)
	headline_label.text = headline
	headline_label.visible = headline != ""
	story_label.text = story
	start_button.text = start_text + " →"
	secondary_button.text = secondary_text
	secondary_button.visible = secondary_text != ""
	tertiary_button.text = tertiary_text
	tertiary_button.visible = tertiary_text != ""
	if avatar_texture != null:
		Avatar.pasang(avatar, avatar_texture)
	if avatar_min_size != Vector2.ZERO:
		avatar.custom_minimum_size = avatar_min_size


# Tinggi teks mengikuti isinya supaya kolom bisa diposisikan di tengah; kalau isinya lebih tinggi
# daripada ruang yang ada, teks digulir di dalam kotaknya sendiri.
func _ukur_cerita():
	var kolom: VBoxContainer = story_label.get_parent()
	var sisa = kolom.size.y
	for anak in kolom.get_children():
		if anak != story_label and anak is Control and anak.visible:
			sisa -= anak.get_combined_minimum_size().y + kolom.get_theme_constant("separation")
	var tinggi = floorf(clampf(story_label.get_content_height(), 0.0, maxf(0.0, sisa)))
	if absf(story_label.custom_minimum_size.y - tinggi) >= 1.0:
		story_label.set_deferred("custom_minimum_size", Vector2(0, tinggi))


func set_story(text):
	story_label.text = text


func set_start_text(text):
	start_button.text = text + " →"


func set_headline(text):
	headline_label.text = text
	headline_label.visible = text != ""


func set_secondary_text(text):
	secondary_button.text = text
	secondary_button.visible = text != ""


func set_tertiary_text(text):
	tertiary_button.text = text
	tertiary_button.visible = text != ""


func _on_start_button_pressed():
	if start_scene != "":
		get_tree().change_scene_to_file(start_scene)
		return
	start_pressed.emit()


func _on_secondary_button_pressed():
	if secondary_scene != "":
		get_tree().change_scene_to_file(secondary_scene)
		return
	secondary_pressed.emit()


func _on_tertiary_button_pressed():
	if tertiary_scene != "":
		get_tree().change_scene_to_file(tertiary_scene)
		return
	tertiary_pressed.emit()
