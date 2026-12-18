# Build IPA di GitHub Actions

Workflow: `.github/workflows/ios-build.yml`. Berjalan otomatis pada push ke `main`,
pull request, atau manual (**Actions → Build iOS IPA → Run workflow**).

Urutannya: tes otomatis (Linux) → pasang Godot 4.4.1 + export template iOS (macOS runner)
→ export proyek Xcode → `xcodebuild archive` → IPA → unggah sebagai artifact.

## A. IPA tanpa tanda tangan (default, tanpa akun Apple berbayar)

Hasil: artifact `ITEngineer-ipa` berisi `ITEngineer-unsigned.ipa`.
IPA ini tidak bisa dipasang langsung. Tandatangani saat memasang lewat salah satu:

- **Sideloadly** atau **AltStore** (pakai Apple ID gratis; aplikasi berlaku 7 hari lalu perlu dipasang ulang).
- **TrollStore** pada perangkat/iOS yang didukung.

## B. IPA bertanda tangan (akun Apple Developer berbayar)

Buat di repo: **Settings → Secrets and variables → Actions**.

Secrets:

| Nama | Isi |
|---|---|
| `APPLE_TEAM_ID` | Team ID 10 karakter |
| `IOS_CERT_P12_BASE64` | sertifikat .p12 di-base64 (`base64 -i cert.p12`) |
| `IOS_CERT_PASSWORD` | password .p12 |
| `IOS_PROVISIONING_PROFILE_BASE64` | profil .mobileprovision di-base64 |

Variables (opsional):

| Nama | Isi |
|---|---|
| `IOS_BUNDLE_ID` | bundle id yang cocok dengan profil (default `com.example.itengineer`) |
| `IOS_EXPORT_METHOD` | `development` (default), `ad-hoc`, atau `app-store-connect` |

Lalu jalankan manual dengan **signed = true**. Hasil: `ITEngineer-signed.ipa`.

Jangan pernah meng-commit sertifikat, private key, atau password. `.gitignore` sudah
memblokir `*.p12`, `*.mobileprovision`, `*.cer`, `*.key`, `*.pem`.

## Jika build gagal

Buka log langkah yang merah dan kirim bagian errornya. Langkah yang paling mungkin
perlu penyesuaian adalah *Export proyek Xcode* (nama opsi preset iOS) dan *Archive*
(nama scheme Xcode), karena belum pernah dijalankan di macOS runner nyata.
