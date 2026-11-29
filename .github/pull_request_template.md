## Ringkasan Perubahan (Bahasa Indonesia Non-Teknis)

<!-- Jelaskan secara singkat apa yang berubah dan manfaatnya bagi pengguna atau proses pengembangan. -->

## Apa yang Tidak Berubah

<!-- Sebutkan secara eksplisit apa yang sengaja dipertahankan: rumus kalkulasi, skema database, izin Android, perilaku fitur lama, dll. -->
- Rumus kalkulasi:
- Skema database:
- Izin Android:
- Perilaku aplikasi lainnya:

## Screenshot Sebelum & Sesudah

<!-- Untuk perubahan UI: sertakan screenshot sebelum & sesudah. Untuk PR tanpa perubahan visual (mis. CI/dokumentasi), tulis "Tidak ada perubahan visual" dan lampirkan bukti hasil analyze/test. -->

## Bukti Analisis & Pengujian

- `flutter analyze`: <!-- mis. 0 issue -->
- Test yang dijalankan (sebut satu per satu + hasilnya):
  - <!-- contoh: test/calc/... -> lolos -->
- Regresi database & kalkulasi: <!-- hasil test db/migrasi + calc -->

## Checklist Definisi Selesai PR (Wajib)

- [ ] Screenshot **sebelum dan sesudah** tersedia (atau dinyatakan "tidak ada perubahan visual" beserta bukti analyze/test).
- [ ] Penjelasan perubahan ditulis dalam Bahasa Indonesia yang bisa dibaca pemilik non-teknis.
- [ ] Daftar eksplisit **apa yang tidak berubah** (rumus, skema, izin, perilaku yang dipertahankan) sudah dicantumkan.
- [ ] Test yang dijalankan disebut satu per satu beserta hasilnya.
- [ ] `flutter analyze` menghasilkan **0 issue**.
- [ ] Regresi database dan kalkulasi sudah dijalankan dan hasilnya dilaporkan.
- [ ] `CHANGELOG.md` sudah diperbarui di bawah `## [Unreleased]`.
- [ ] Review pemilik sebelum merge (merge adalah tindakan pemilik).
