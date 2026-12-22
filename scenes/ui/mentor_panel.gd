extends PanelContainer
# Mentor (Kak Haechan) di panel kasus: avatar dan teks arahan / umpan balik.
# Avatar Kak Haechan selalu tampil netral; gambar happy/sad diteruskan lewat Avatar.terapkan() dan diganti netral.
# Gambar dipasang lewat Inspector (lihat scene mentor_panel.tscn).

@export var neutral_img: Texture2D
@export var happy_img: Texture2D
@export var sad_img: Texture2D

const Avatar = preload("res://global/avatar.gd")

@onready var avatar = %Avatar
@onready var feedback_text = %FeedbackText


func _ready():
	neutral_img = Avatar.terapkan(neutral_img)
	happy_img = Avatar.terapkan(happy_img)
	sad_img = Avatar.terapkan(sad_img)
	# Lewat Avatar.pasang supaya tinggi karakter sama untuk semua avatar (dinormalkan dari kotak piksel gambarnya).
	Avatar.pasang(avatar, neutral_img)


func set_mood(mood):
	if mood == "happy":
		Avatar.pasang(avatar, happy_img)
	elif mood == "sad" or mood == "worried":
		Avatar.pasang(avatar, sad_img)
	else:
		Avatar.pasang(avatar, neutral_img)


func set_text(bbcode):
	feedback_text.text = bbcode
