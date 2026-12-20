# Rencana Tahap 8 (Fisika Mendalam) dan Tahap 9 (Optimasi UI)

## Prinsip

1. **Semua fisika harus mengubah gameplay.** Suhu mempengaruhi performa, listrik mempengaruhi tagihan dan
   keselamatan, dst. Tidak ada fisika hanya untuk pamer.
2. **Dua kecepatan simulasi.** Fisika benda tegar berjalan 60 Hz di Jolt. Simulasi termal, listrik, aliran
   udara/cairan, dan jaringan berjalan 2 sampai 10 Hz di thread logika dan hanya untuk area yang aktif.
3. **Anggaran frame iPhone** (skill performance-optimization): 16,7 ms per frame, sisakan 20 sampai 30 persen.
   Fisika <= 3 ms, skrip <= 5 ms, UI <= 2 ms.
4. **Semuanya bisa diuji tanpa layar** (tes headless), seperti tes yang sudah ada.

## Tentang "semua hukum fisika"

Semua hukum fisika tidak mungkin dan tidak perlu. Yang direncanakan adalah semua yang relevan dengan
dunia IT dan terasa dalam permainan. Yang sengaja tidak dibuat: relativitas, mekanika kuantum, nuklir,
CFD penuh, kain dan benda lunak penuh.

| Domain | Hukum / model | Dipakai di game | Cara |
|---|---|---|---|
| Mekanika | gravitasi, tumbukan, gesekan statis/kinetik, restitusi, momentum, torsi, pegas, engsel | komponen jatuh dan rusak, pintu, laci, rak terguling, troli | Jolt (RigidBody, joint) |
| Kerusakan | energi benturan = 1/2 m v^2 melawan ambang komponen | menjatuhkan GPU/HDD bisa merusaknya | rumus + ambang per komponen |
| Kabel | tali bermassa (Verlet), batas tekuk | kabel ethernet/fiber/daya yang terjuntai, kabel terlalu pendek | simulasi Verlet ringan |
| Struktur | beban lantai (kg per m2), pusat massa, getaran | batas bobot rack, HDD sensitif getaran | rumus |
| Fluida | Archimedes (apung), Bernoulli/kontinuitas, kurva pompa | water cooling: laju aliran menentukan pendinginan | model satu dimensi + partikel visual |
| Termodinamika | konduksi, konveksi, radiasi, kapasitas panas (jaringan RC) | suhu CPU/GPU, pasta termal, heatsink, throttling, lorong panas/dingin, PUE | jaringan RC per komponen, 4 Hz |
| Aliran udara | kurva kipas P-Q, hambatan, resirkulasi | airflow casing dan ruang server | model kotak-per-zona |
| Listrik | hukum Ohm, P = V I, efisiensi PSU, jatuh tegangan, pemutus (I^2 t), baterai UPS (Peukert), 3 fase sederhana | tagihan kWh, beban PSU, kabel kecil terbakar, UPS habis, genset | rumus 2 Hz |
| Akustik | tingkat dB, penjumlahan dB, hukum kuadrat terbalik, peredaman dinding | kebisingan kipas dan ruang server, pelindung telinga | audio 3D + rumus |
| Optik | PBR, pantulan, redaman serat optik (dB/km) | lampu RGB, panjang maksimum fiber | shader + rumus |
| Jaringan fisik | redaman sinyal, batas 100 m ethernet, latensi = jarak / kecepatan, interferensi | kualitas jaringan data center, Wi-Fi | rumus |
| Cuaca | angin, suhu luar, petir (lonjakan tegangan) | suhu ambien mempengaruhi pendinginan, petir menguji UPS/surge | model sederhana + Tahap 7 |

Urutan pengerjaan: (1) termal + listrik (mulai Tahap 3), (2) kerusakan + struktur + kabel, (3) fluida + udara,
(4) akustik + jaringan fisik + cuaca. Setiap domain punya tes headless dan anggaran CPU.

## Tahap 9: optimasi UI

Bergaya simulator: tombol besar berwarna, bilah mata uang, toast hadiah, tapi tetap rapi dan cepat.

- **Tata letak kontrol dapat diatur**: seret untuk memindah tombol, ukuran tombol dan joystick, joystick tetap
  atau melayang, sensitivitas kamera, balik sumbu, getaran haptik. Disimpan di save.
- **Area aman dan skala**: satu kebijakan skala, uji sapuan ukuran layar (1280x720, 1792x828, 2556x1179, iPad).
- **Alur layar** berupa tumpukan: HUD, toko, inventaris, misi, pengaturan, jeda; hanya layar teratas menerima input.
- **HUD berbasis event** (uang, listrik, suhu, misi), bukan polling tiap frame.
- **Toko dan upgrade** gaya simulator: kartu produk, tombol "beli maksimum", format angka besar (1,2K / 3,4M).
- **Aksesibilitas**: ukuran font, kontras, toggle vs tahan, dukungan gamepad (fokus navigasi).
- **Performa UI**: batasi redraw, atlas tekstur UI, tanpa Control per-frame yang tidak perlu; anggaran UI <= 2 ms.
- **Tes**: cek fokus headless untuk setiap layar, tangkapan layar tiap ukuran, uji sentuhan multi-jari.
- Rebinding input untuk keyboard/gamepad lewat InputMap (skill input-systems).

## Ekonomi simulator (Tahap 6, dari skill roblox-simulator-economy)

- Harga upgrade = `floor(hargaDasar * pertumbuhan ^ jumlahDimiliki)`, pertumbuhan 1,07 sampai 1,15 untuk upgrade
  sering dibeli, 1,5 sampai 3 untuk yang besar dan langka.
- Upgrade awal selesai dalam hitungan detik; tiap "rebirth" (naik skala perusahaan) sedikit lebih lama dari
  sebelumnya (x1,2 sampai x1,5).
- Penghasilan offline: efisiensi 25 sampai 50 persen, batas 8 sampai 12 jam.
- Semua angka dalam satu tabel konfigurasi + kalkulator pacing + tes otomatis.
