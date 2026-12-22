# GDD Cyber Defense: Versi 1 dan Versi 2

Pembagian: **Versi 1** berisi mode kuis dengan 4 peran dasar. **Versi 2** menambahkan 4 peran lanjutan dan mode Peta Kantor.

- **Engine:** Godot Engine 4.7 (2D)
- **Scene Utama:** `res://scenes/menu/main_menu.tscn`

## Menjalankan Proyek

1. Gunakan **Godot Engine 4.7.x**.
2. Buka Godot Project Manager.
3. Klik **Import**, lalu pilih file `project.godot` pada folder proyek ini.
4. Buka proyek, kemudian tekan **F5** untuk menjalankan dari Main Menu.

## Struktur Proyek

```text
CyberDefense-Godot4.7/
├── project.godot
├── theme.tres
├── README.md
├── assets/
├── data/
├── global/
├── resources/
├── scenes/
└── shaders/
```

---

## Versi 1: Meja Analis

### 1. Overview
- **Judul:** Cyber Defense: Tim SOC
- **Genre:** Edukasi / simulasi detektif berbasis kuis
- **Platform:** Desktop
- **Target pemain:** pelajar, mahasiswa, dan pemula keamanan siber; sesi 3–5 menit (perkiraan).
- **High concept:** *Game edukasi di mana pemain menjadi analis SOC, membaca bukti log, lalu mengambil keputusan yang tepat untuk setiap alert.*

### 2. Gameplay
- **Core loop:** pilih peran → baca briefing → periksa log → jawab → dapat penjelasan dan koin → buka level berikutnya.
- **Mekanik inti:**
  1. Keputusan + alasan
  2. Pilihan ganda
  3. Mengurutkan langkah
  4. Menandai beberapa bukti
- **Kontrol:** mouse; tombol angka untuk memilih dan `Enter` untuk mengirim.

### 3. Tujuan & Menang/Kalah
- **Tujuan:** menamatkan 20 level pada tiap peran.
- **Menang:** menjawab benar minimal 1 soal di level (saat ini 1 soal per level).
- **Kalah:** jawaban salah; level dapat diulang tanpa kehilangan koin.
- **Skor:** koin lulus pertama `15`, bonus percobaan pertama `5`, ditambah bonus menurut tipe soal. Ada streak harian dan badge.

### 4. Level & World
- **Setting:** ruang kerja tim SOC, dibimbing Kak Haechan.
- **Peran:** Analis Tier 1, Analis Tier 2, Incident Handler, Threat Hunter.
- **Sketsa level (greybox):**

```text
+------------------------------------------+
| Soal 1/1      Benar: 0       [Glosarium] |
|--------------------+---------------------|
| Cerita & pertanyaan| Bukti log (SIEM)    |
| [Eskalasi] [Tutup] | 09:14  gagal login  |
| Pilihan alasan     | 09:16  BERHASIL     |
| [ Kirim jawaban ]  |                     |
+--------------------+---------------------+
```

- **Progres kesulitan:** level terbuka berurutan; peran berikutnya membahas tugas yang berbeda dan lebih dalam.

### 5. Arah Seni & Audio
- **Visual:** gaya desktop kantor dengan jendela, tema gelap dan terang, aksen oranye, maskot bergaya kotak.
- **Audio:** musik latar, efek benar, salah, klik, dan koin.

### 6. Teknis & Lingkup
- **Engine:** Godot 4.7 (2D).
- **MVP wajib:** menu, pilih peran dan level, 4 tipe soal, panel log, hasil lulus/gagal, simpan progres, pengaturan.
- **Opsional:** glosarium, badge, streak, Toko dan Ruang Ganti avatar.
- **Versi:** `v1.0`

---

## Versi 2: Peta Kantor

### 1. Overview
- **Judul:** Cyber Defense: Peta Kantor
- **Genre:** Edukasi / aksi ringan dengan teka-teki kode
- **Platform:** Desktop
- **Target pemain:** pemain yang sudah mengenal Versi 1; sesi 5–10 menit (perkiraan).
- **High concept:** *Pemain berlari ke ruangan yang alarmnya menyala dan memperbaiki masalah dengan kode GDScript sebelum Keamanan kantor habis.*

### 2. Gameplay
- **Core loop:** alarm menyala → berjalan ke ruangan → baca kasus → tulis atau perbaiki kode → dapat koin → alarm berikutnya.
- **Mekanik inti:**
  1. Menjelajah peta kantor
  2. Alarm acak berbatas waktu
  3. Menyelesaikan kasus dengan kode
  4. Menjaga batang Keamanan
- **Kontrol:** panah atau `WASD` untuk bergerak, `E` untuk menyelesaikan masalah, `Esc` untuk jeda.

### 3. Tujuan & Menang/Kalah
- **Tujuan:** menyelesaikan semua kasus dalam satu level (4–6 kasus).
- **Menang:** semua kasus selesai.
- **Kalah:** Keamanan turun dari `100%` ke `0%`.
- **Skor:** salah `-8%` sampai `-13%`, telat `-12%` sampai `-18%`, benar pada percobaan pertama `+5%`. Bintang 3 jika Keamanan akhir minimal `80%`, bintang 2 jika minimal `50%`, selebihnya bintang 1.

### 4. Level & World
- **Setting:** kantor SOC dengan delapan ruangan tim.
- **Peran tambahan untuk mode kuis:** Detection Engineer, Threat Intel Analyst, Forensik (DFIR), SOC Manager.
- **Sketsa level (greybox):**

```text
+------------------------------------------+
| Keamanan [########--] 80%      Koin: 35  |
|                                          |
|  [Tier 1 !]    [Tier 2]     [Incident]   |
|                                          |
|  [Hunter]      (maskot)     [Detection]  |
|                                          |
|  [Intel]      [Forensik]    [Manager]    |
| Alarm di ruang Analis Tier 1             |
+------------------------------------------+
```

*Denah di atas hanya skema, bukan letak ruangan sebenarnya.*

- **Progres kesulitan:** 20 level. Waktu menuju ruangan turun dari `32` ke `15` detik, jeda alarm dari `8,5–20,5` ke `3–8` detik, dan kasus makin sulit.

### 5. Arah Seni & Audio
- **Visual:** peta kantor 2D dengan animasi jalan maskot dan tanda seru merah berkedip.
- **Audio:** sirene alarm serta efek dari Versi 1.

### 6. Teknis & Lingkup
- **Engine:** Godot 4.7 (2D).
- **MVP wajib:** peta dan gerak, alarm, panel kasus dengan pemeriksa kode, batang Keamanan, menang/kalah, bintang, 4 peran lanjutan.
- **Opsional:** mode latihan terpandu dan tutorial (sudah ada); lebih banyak soal per level dan layar evaluasi (rencana).
- **Versi:** `v2.0`
