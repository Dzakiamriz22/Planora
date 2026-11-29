# Panduan Kontribusi & Alur Rilis Planora

Dokumen ini merangkum disiplin branching, Pull Request, dan rilis untuk menjaga `main` selalu stabil, hijau di CI, dan siap dibangun.

## 1. Strategi Branching (Trunk-Based Diperketat)

| Branch | Pola Nama | Aturan |
|---|---|---|
| `main` | — | **Terproteksi.** Tidak ada commit atau push langsung ke `main`. Semua perubahan masuk lewat Pull Request dengan CI hijau. |
| Fitur | `feat/<versi>-<slug>` (mis. `feat/v35-design-system`) | Satu branch = satu tema. Tidak mencampur fitur, refaktor besar, dan kenaikan versi dalam satu PR. |
| Perbaikan | `fix/<slug>` | Perbaikan bug non-rilis; tetap lewat PR. |
| Pengujian | `test/<versi>-<slug>` | Penambahan atau regresi test khusus. |
| Eksperimen | `exp/<slug>` | Tidak pernah di-merge apa adanya; hasil yang terbukti ditulis ulang bersih di branch `feat/`. |
| Rilis | `release/vX.Y.Z` | Hanya bump versi, finalisasi `CHANGELOG.md`, pembaruan dokumen/screenshot, dan perbaikan blocker. |
| Hotfix | `hotfix/vX.Y.Z-<slug>` | Dari tag bermasalah, PR ke `main`, lalu tag patch baru. |

## 2. Aturan Commit & Pull Request

- Gunakan **Conventional Commits**: `feat:`, `fix:`, `refactor:`, `docs:`, `test:`, `chore:`, `ci:` (dengan scope opsional, mis. `ci(release):`).
- **Satu PR = satu tema = satu entri di `CHANGELOG.md`** (di bawah `## [Unreleased]`).
- Metode merge yang dipakai adalah **Squash Merge**; judul PR menjadi judul commit di `main`.
- Setiap PR wajib memenuhi seluruh checklist di `.github/pull_request_template.md`.
- Merge ke `main` selalu dilakukan oleh pemilik repositori setelah review dan CI hijau.

## 3. Versi Aplikasi vs Skema Database

- Versi aplikasi mengikuti **SemVer** (`MAJOR.MINOR.PATCH+BUILD`), dengan nomor build `+N` naik di setiap rilis.
- Kenaikan **skema database Drift** dicatat **terpisah** dari versi aplikasi di `CHANGELOG.md`.
- Catatan rilis GitHub disalin dari `CHANGELOG.md` (sumber kebenaran tunggal), bukan ditulis bebas.

## 4. Alur Rilis & CI/CD

- `.github/workflows/ci.yml` berjalan otomatis pada setiap PR dan push ke `main` (`flutter analyze` dan `flutter test`).
- `.github/workflows/release.yml` berjalan otomatis saat tag `v*` di-push dari `main`: mengulangi `flutter analyze` + `flutter test`, membangun `Planora-vX.Y.Z.apk`, dan membuat **Draft GitHub Release** dengan APK terlampir.
- Publikasi GitHub Release tetap dilakukan manual oleh pemilik setelah menyalin catatan rilis dari `CHANGELOG.md` dan menyelesaikan verifikasi pada perangkat nyata.
