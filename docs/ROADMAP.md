# Roadmap

Arah game: simulasi IT bergaya game simulator/tycoon (ala Roblox), tapi dengan sistem teknis yang
sungguhan di baliknya: bangun PC, jalankan AI, bangun data center.

| Tahap | Isi | Status |
|---|---|---|
| 1 | Dunia, pemain, kontrol sentuh, interaksi, siang-malam, simpan/muat, pipeline IPA | Selesai |
| 2 | Interior apartemen, meja komputer, desktop ITOS (7 aplikasi) | Selesai |
| 2.5 | Polesan visual (tekstur PBR, fasad, jalan, mobil, langit) + perbaikan kedipan dan tata letak tombol | Selesai |
| 3 | Rakit PC: komponen, kompatibilitas, casing, kabel, BIOS, install OS, benchmark; fisika termal + listrik dasar | Berikutnya |
| 4 | AI workstation: model, VRAM/RAM, listrik, beban kerja simulasi | |
| 5 | Data center: rack, server, kabel, jaringan (IP, VLAN, DNS/DHCP, firewall, RAID), pendinginan | |
| 6 | Misi, ekonomi, progres karier, siklus simulator (upgrade, rebirth, bonus harian, penghasilan offline) | |
| 7 | Optimasi iPhone, cuaca, kompresi tekstur ASTC, uji perangkat | |
| 8 | Fisika mendalam (lihat PHYSICS_AND_UI_PLAN.md) | Baru |
| 9 | Optimasi UI dan polesan (lihat PHYSICS_AND_UI_PLAN.md) | Baru |

Catatan urutan: fisika termal dan listrik versi dasar masuk sejak Tahap 3 (suhu CPU, daya PSU) karena
gameplay rakit PC membutuhkannya. Tahap 8 memperdalam dan memperluasnya.

## Keputusan teknis

- **Fisika 3D**: Jolt bawaan Godot 4.4, interpolasi fisika aktif.
- **Tanpa godot_voxel dan Effekseer** di v1; **Terrain3D** tidak dipakai (zip upload rusak, dan butuh
  compile GDExtension khusus iOS). Medan dibuat dari mesh heightmap Godot.
- **Dunia prosedural lewat kode**; model 3D asli opsional lewat `assets/models/`.
- **Tekstur** dibuat prosedural (`tools/gen_textures.py`, `tools/gen_motherboard.py`) atau diganti aset CC0.

## Skill tambahan yang dipakai (awesome-gamedev-agent-skills)

godot-physics, physics-tuning (fisika dan interpolasi), performance-optimization (anggaran frame),
game-ui-ux, godot-ui-control, input-systems (Tahap 9), godot-gdscript-headless-testing (tes yang sudah ada),
roblox-simulator-economy (rumus ekonomi Tahap 6), godot-export (build iOS).
