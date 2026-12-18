# IT Engineer City

Game simulasi IT 3D open-world untuk iPhone, dibuat dengan **Godot 4.4 + GDScript**.
Pemain menjadi IT engineer: dari rakit PC di apartemen sampai membangun data center.

**Status: Tahap 2 selesai** (apartemen berperabot, meja komputer interaktif, desktop OS simulasi dengan 7 aplikasi). Tahap 1: dunia, pemain, kontrol sentuh, siang-malam, simpan/muat, pipeline IPA.
Lihat [docs/ROADMAP.md](docs/ROADMAP.md) untuk tahap berikutnya.

## Isi Tahap 2

- Interior Apartemen: meja komputer, tempat tidur, sofa, dapur kecil, rak buku, lemari.
- Meja komputer interaktif: bidik monitor lalu tekan AKSI. PC mati diberi urutan boot (ketuk untuk melewati),
  layar monitor 3D menyala saat PC hidup, LED tower menyala.
- Desktop ITOS (layar penuh dalam bezel monitor, disentuh langsung): ikon, banyak jendela sekaligus
  (seret bar judul, minimize, maximize, tutup), taskbar, menu Mulai, jam game.
- 7 aplikasi, semuanya terhubung ke state PC yang sama:
  Berkas, Terminal (ls, cd, cat, mkdir, touch, rm, echo >, ps, kill, free, df, neofetch, ping, shutdown, reboot, ...),
  Editor Teks, Browser (halaman itnet:// dalam game), Monitor Sistem (grafik CPU/RAM),
  Task Manager (proses nyata, aplikasi bisa dihentikan), Monitor Perangkat Keras.
- Berkas virtual tersimpan bersama save game. Matikan / Mulai ulang / Berdiri dari meja bekerja.

Catatan: desktop tampil sebagai overlay layar penuh (bukan tekstur di monitor 3D),
dan sentuhan layar langsung menjadi klik (belum ada mode touchpad terpisah).
Apartemen luas tapi masih sedikit perabot.

## Isi Tahap 1

- Kota teknologi prosedural 4x3 blok dengan 9 lokasi berpintu fungsional
  (Apartemen, Bengkel PC, Toko Hardware, Gudang Elektronik, Gedung Perkantoran,
  Fasilitas ISP, Ruang Server, Data Center, Distrik Industri), taman, jalan, lampu jalan.
- Pemain orang pertama dan ketiga, fisika Jolt, tabrakan dinding dan pintu.
- Kontrol sentuh multitouch: joystick melayang, geser untuk melihat, tombol AKSI / KAMERA / MENU.
  Di desktop: WASD, mouse, E (aksi), V (kamera), Shift (lari), Esc (menu).
- Sistem interaksi umum (`get_prompt()` + `interact(player)`), dipakai pintu.
- Siklus siang-malam (1 hari = 10 menit nyata), langit, bayangan matahari, lampu menyala malam hari.
- Grafis Low / Medium / High / Ultra (skala render, MSAA, bayangan), tersimpan otomatis.
- Simpan/muat posisi dan waktu (otomatis tiap 30 detik, saat app ke background, dan lewat menu).
- Area aman iPhone (notch / home indicator) dihormati oleh HUD dan tombol.

Catatan jujur: grafis masih blok sederhana dibuat lewat kode (belum model 3D realistis).
Interior gedung masih kosong; apartemen diisi di Tahap 2.

## Menjalankan

1. Pasang Godot 4.4.1 (standard, bukan .NET) dari godotengine.org.
2. Buka folder ini sebagai proyek, tekan Play.
3. Tes otomatis (tanpa jendela): `godot --headless --path . --import` lalu
   `godot --headless --path . res://tests/smoke_test.tscn`

## Build IPA lewat GitHub

Push ke GitHub, buka tab **Actions** → **Build iOS IPA**. Hasilnya ada di bagian *Artifacts*
(`ITEngineer-ipa`). Panduan lengkap (unsigned vs signed, secrets): [docs/IOS_BUILD.md](docs/IOS_BUILD.md).

## Struktur

```
scenes/main.tscn          titik masuk
scripts/core/             Settings (grafis, input), SaveGame, UiUtil
scripts/world/            CityWorld, Building, DayNightCycle, Geo (helper geometri)
scripts/player/           Player
scripts/interaction/      Door, InteractProxy, ComputerStation
scripts/ui/               TouchControls, Hud, PauseMenu
scripts/os/               Desktop, OSWindow, PCState, VirtualFS
scripts/os/apps/          Terminal, Berkas, Editor, Browser, Monitor Sistem, Task Manager, Perangkat Keras
tests/                    smoke test headless (92 pemeriksaan); shot.tscn = tangkapan layar via Xvfb
.github/workflows/        pipeline iOS
```

Lisensi aset: semua geometri dibuat lewat kode (original). Tidak ada aset pihak ketiga di Tahap 1.
