# Roadmap

| Tahap | Isi | Status |
|---|---|---|
| 1 | Dunia, pemain, kamera, kontrol sentuh, interaksi, siang-malam, simpan/muat, pipeline IPA | Selesai |
| 2 | Interior apartemen, meja komputer, PC interaktif, desktop OS simulasi (jendela, Terminal, File Manager, Task Manager, dll) | Berikutnya |
| 3 | Rakit PC: komponen, kompatibilitas, kabel, BIOS, install OS, benchmark | |
| 4 | AI workstation: model, VRAM/RAM, listrik, beban kerja simulasi | |
| 5 | Data center: rack, server, kabel, jaringan (IP, VLAN, DNS/DHCP, firewall, RAID), pendinginan | |
| 6 | Misi, ekonomi, progres karier, lokasi lain diisi | |
| 7 | Optimasi iPhone, cuaca, polesan visual, uji di perangkat | |

## Keputusan teknis

- **Fisika**: Jolt bawaan Godot 4.4 (repo JoltPhysics mentah tidak dipakai).
- **Tanpa godot_voxel dan Effekseer** di v1: voxel butuh Godot custom-build untuk iOS;
  Effekseer di repo utama tidak berisi plugin Godot. Efek memakai GPUParticles3D bawaan.
- **Terrain3D**: ditunda; kota datar tidak membutuhkannya. Dipertimbangkan lagi jika ada
  area alam dan build iOS-nya terbukti jalan.
- **Dunia prosedural lewat kode** agar proyek ringan dan mudah diuji; model 3D asli
  ditambahkan bertahap (hanya aset original atau berlisensi jelas).
