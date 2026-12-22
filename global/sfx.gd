extends Node
# Efek suara umum: klik tombol, pembelian berhasil, dan koin bertambah. Autoload bernama Sfx.
# Suara benar/salah di layar soal tetap diputar question_screen.gd. Volume mengikuti slider Efek Suara di Pengaturan.
#   Sfx.main("beli")          # langsung
#   Sfx.main("koin", 0.3)     # setelah jeda 0,3 detik
# Klik tombol otomatis: semua tombol (BaseButton) yang muncul di layar mana pun berbunyi saat ditekan.
# Untuk tombol yang tidak boleh berbunyi: tombol.set_meta("tanpa_klik", true)

const SUARA = {
	"klik": {"path": "res://assets/audio/sfx_klik.wav", "db": -8.0},
	"beli": {"path": "res://assets/audio/sfx_beli.wav", "db": -3.0},
	"koin": {"path": "res://assets/audio/sfx_koin.wav", "db": -4.0},
}
const JUMLAH_PEMAIN = 6

var _pemain: Array = []
var _stream: Dictionary = {}
var _klik_frame = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(JUMLAH_PEMAIN):
		var p = AudioStreamPlayer.new()
		add_child(p)
		_pemain.append(p)
	for nama in SUARA:
		var path = str(SUARA[nama]["path"])
		if ResourceLoader.exists(path):
			_stream[nama] = load(path)
	get_tree().node_added.connect(_node_baru)
	_pasang_klik(get_tree().root)


func main(nama: String, jeda: float = 0.0) -> void:
	if not _stream.has(nama):
		return
	if jeda > 0.0:
		await get_tree().create_timer(jeda).timeout
	var db = Progres.sfx_db()
	if db <= -79.0:
		return   # volume efek suara 0
	for p in _pemain:
		if not p.playing:
			p.stream = _stream[nama]
			p.volume_db = db + float(SUARA[nama]["db"])
			p.play()
			return
	# semua pemain sibuk: pakai yang pertama (suara tertua terpotong)
	_pemain[0].stream = _stream[nama]
	_pemain[0].volume_db = db + float(SUARA[nama]["db"])
	_pemain[0].play()


func _node_baru(node: Node) -> void:
	if node is BaseButton:
		_hubungkan(node)


# Tombol yang sudah ada di pohon saat game mulai (mis. scene utama yang dimuat lebih dulu).
func _pasang_klik(node: Node) -> void:
	for anak in node.get_children():
		if anak is BaseButton:
			_hubungkan(anak)
		_pasang_klik(anak)


func _hubungkan(tombol: BaseButton) -> void:
	if tombol.has_meta("tanpa_klik") or tombol.pressed.is_connected(_saat_ditekan):
		return
	tombol.pressed.connect(_saat_ditekan)


func _saat_ditekan() -> void:
	# beberapa tombol bisa terhubung ke aksi yang sama dalam satu frame; satu klik cukup
	var f = Engine.get_process_frames()
	if f == _klik_frame:
		return
	_klik_frame = f
	main("klik")
