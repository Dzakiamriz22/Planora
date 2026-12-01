# Changelog

Seluruh perubahan penting pada **Planora** dicatat di berkas ini.

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/), dan penomoran versi aplikasi mengikuti [Semantic Versioning](https://semver.org/lang/id/). Kenaikan **skema database** dicatat terpisah dari versi aplikasi agar tidak pernah tertukar.

## [Unreleased]

## [3.6.2] - 2026-12-01

- **Versi aplikasi:** `3.6.2+12`
- **Skema DB:** `7` (tidak berubah)

### Fixed
- **Alur Setor Kantong Khusus Saham (Berbasis Lot):**
  - **Detail Kantong Khusus Saham (`PortfolioDetailScreen`):** tombol utama bawah kini langsung **`Beli Saham`** (membuka form kode saham, jumlah lot `1 lot = 100 lembar`, harga per lembar, dan Penjaga Salah Ketik), bukan form setoran nominal rupiah. Rincian posisi saham juga langsung terbuka otomatis. Untuk kantong campuran (non-saham + saham langsung), tampil 2 tombol berdampingan (**Setor Nominal** & **Beli Saham**).
  - **Catat Cepat (`+`) → Tab `Nabung` (`QuickRecordSheet`):** kantong khusus saham dipisahkan ke bagian **Kantong Saham (Catat per Lot)** tanpa kolom input nominal `Rp` dan langsung memiliki tombol **`Beli Saham`**, sehingga preset *Sisa target / Penuh 1 bln / Rp 1 jt* hanya membagi ke kantong nominal.
  - **Guard Lintas Pintu Masuk:** `showQuickRecordSheet` dan `showContributionSheet` otomatis mengalihkan setoran baru untuk kantong khusus saham ke `BuyStockSheet`.

## [3.6.1] - 2026-12-01

- **Versi aplikasi:** `3.6.1+11`
- **Skema DB:** `7` (tidak berubah)

### Fixed
- **Ikon Aplikasi Android (`ic_launcher`):** memperbarui `drawable/ic_launcher_foreground.xml` (adaptive icon) dan seluruh 5 kepadatan `mipmap-*/ic_launcher.png` (`mdpi` s.d. `xxxhdpi`) agar menggunakan logo monogram baru **Tangga Tujuan** 3 tangga lengkung halus (`#C98A1B`, `#E6AE43`, `#34D399` di latar `#0B4A34`).

## [3.6.0] - 2026-12-01

- **Versi aplikasi:** `3.6.0+10`
- **Skema DB:** `7` (tidak berubah dari `v3.5.1`)

### Added
- **Alur Catat Cepat ≤ 5 Detik & Zero-Friction Flows (PR 3):**
  - **Catat Cepat 1-Ketuk + Undo:** 4 chip cepat (*Bensin 50 rb*, *Makan 25 rb*, *Kopi 18 rb*, *Parkir 5 rb*) di tab *Belanja* beserta SnackBar tombol **Batalkan** (Undo) dan deteksi kategori otomatis lokal dari teks catatan.
  - **Setor 1 Kantong vs Semua Kantong:** dari Beranda/`+`, tab *Nabung* menampilkan setor sekaligus ke semua kantong dengan nominal tiap baris bebas diedit & pratinjau total langsung; dari Detail Kantong, tombol *Setor ke Kantong Ini* membuka mode khusus 1 kantong dengan chip nominal cepat (*Rp 100 rb*, *Rp 250 rb*, *Rp 500 rb*, *Sesuai jatah*).
  - **Filter 1-Ketuk Transaksi:** filter *Semua | Belanja | Uang Masuk* beserta ringkasan jumlah & total hasil filter di `CashFlowScreen`.
  - **Bagi Gaji Langsung:** menampilkan hitungan `Gaji − Nabung = Sisa buat kebutuhan harian` di `PlanFormScreen`.
  - **Penjaga Salah Ketik Saham:** peringatan otomatis di form beli & jual saham jika harga per lembar menyimpang `≥ 50%` dari harga beli rata-rata posisi yang sudah ada, menahan tombol simpan hingga pengguna memilih **Perbaiki** atau **Ya, Sudah Benar**.
  - **Total & Preset Setor Multi-Kantong:** input *Total yang mau disetor* + preset cepat (*Sisa target*, *Penuh 1 bln*, *Rp 1 jt*) yang membagi proporsional ke tiap kantong beserta petunjuk lot bulat untuk kantong saham.

### Changed
- **Penyelarasan Penuh 4 Tab dengan Prototipe UX (Sprint Audit):**
  - **Tabungan (`PortfoliosScreen`):** memindahkan kartu donut **Uangmu tersimpan di mana** (`GlobalCompositionCard`) ke paling atas, menambahkan kartu **Atur Jatah Nabung (Bagi Gaji)** tepat di bawahnya, menyelaraskan status bahasa sehari-hari (*Aman*, *Perlu ditambah*, *Tercapai*, *Belum mulai*), empty state (*Belum ada kantong tabungan* → *Buat Dana Darurat*), serta tombol **Buat Kantong Tabungan Baru** di bawah daftar.
  - **Beranda (`HomeScreen`):** menyusun urutan sesuai prototipe (`Total Saldo Tabungan` → 4 Aksi Cepat → 2 Kartu KPI yang bisa diketuk dengan ikon panah → *Kantong Tabungan* → *Insight Pintar*).
  - **Transaksi (`CashFlowScreen`) & Profil (`SettingsScreen`):** menyelaraskan judul (**Transaksi**, **Profil**), hero **BOLEH DIPAKAI BULAN INI**, dan status bahasa sehari-hari (*Masih aman*, *Mulai hati-hati*, *Melewati batas*), serta memperbarui 7 screenshot `README.md`.
- **Navigasi 4 Tab + Tombol `+` Tengah, Gaya Fintech & Bahasa Sehari-hari (PR 2):**
  - Merombak `PlanoraBottomNavBar` dan `StatefulShellRoute` di `lib/app.dart` menjadi **4 tab (`Beranda | Tabungan | Transaksi | Profil`) + tombol `+` tengah (`50x50dp`, `#0E5F43`)** yang langsung membuka lembar **Catat Cepat 3-tab** (`Belanja | Masuk | Nabung`) di `lib/features/shared/quick_record_sheet.dart` tanpa menu perantara.
  - Menyempurnakan gaya visual fintech modern: latar `#F4F6F5` (terang) / `#0D1411` (gelap), kartu radius `20dp` dengan bayangan lembut, serta tombol pil privasi *Sembunyikan/Tampilkan* di Kartu Total.
  - Menyelaraskan bahasa sehari-hari di Beranda & Tabungan: *Total Saldo Tabungan*, *Boleh dipakai bulan ini*, *Sudah nabung bulan ini*, 4 Aksi Cepat (*Belanja | Uang Masuk | Setor | Bagi Gaji*), *Kantong Tabungan*, dan *Atur Jatah Nabung* (`/plans` tetap dapat diakses langsung dari Beranda & Tabungan).
- **Logo Monogram, Splash Screen & Font Plus Jakarta Sans Offline (PR 1):**
  - Memperbarui logo monogram **Tangga Tujuan** (`PlanoraLogo`, `assets/logo/planora_logo.svg`, `assets/logo/planora_mono.svg`) menjadi 3 anak tangga lengkung halus (`#C98A1B`, `#E6AE43`, `#34D399` di latar gelap / `#0E5F43` di latar terang).
  - Merombak `SplashScreen` dengan latar `#0B4A34`, animasi meluncur bertahap ~1,9 detik (`Cubic(0.22, 1.0, 0.36, 1.0)`), tombol **Lewati** (`>= 48x48dp`), dan dukungan penuh `disableAnimations` (*Reduced Motion*).
  - Menambahkan aset font lokal `Plus Jakarta Sans` (`400/500/600/700/800`) secara 100% offline dan menyelaraskan `AppTheme` serta `PlanoraTypography`.

## [3.5.1] - 2026-12-01

- **Versi aplikasi:** `3.5.1+9`
- **Skema DB:** `7` (tidak berubah dari `v3.5.0`)

### Changed
- **Pemindahan Komposisi Semua Porto ke Halaman Tujuan:** menampilkan kembali kartu `GlobalCompositionCard` (**Komposisi Semua Porto**) di `PortfoliosScreen` (di bawah daftar tujuan, lengkap dengan dukungan Mode Privasi & Mode Gelap) agar fitur agregasi instrumen global tetap mudah diakses setelah Beranda disederhanakan.
- **Redesign Beranda Minimalis 1-Pandangan & Label Navigasi Bahasa Awam:**
  - Menyederhanakan `HomeScreen` ke hierarki 1-pandangan tanpa mengubah rumus, skema DB, atau halaman lain: kartu **Total uang kamu** (`32sp` bold + ikon mata Mode Privasi `48x48dp` + progres target bertahap terdekat), dua kartu sejajar (**Sisa uang bulan ini** dengan rincian `Masuk − Keluar − Ditabung` & **Ditabung bulan ini**), serta satu tombol utama `56dp` (`#0E5F43`) **Catat Pengeluaran** diikuti aksi sekunder **Catat Pemasukan** dan **Setor ke Tujuan**.
  - Memindahkan/menghapus donut **Komposisi Semua Porto**, chip subtotal per instrumen, grafik 6/12 bulan, dan daftar panjang portofolio dari Beranda; menyisakan maksimal **3 Tujuan teratas** (dengan tampilan target bertahap + tautan *Lihat semua*) dan maksimal **1 kartu Insight Pintar L1** (prioritas `Alert > Opportunity > Progress`).
  - Menambahkan keadaan kosong berpanduan di Beranda (*Mulai dari 1 catatan dulu* saat transaksi bulan ini kosong, dan panduan membuat *Dana Darurat* saat belum ada tujuan).
  - Memperbarui label tampilan Bottom Navigation menjadi bahasa awam: **Beranda | Tujuan | Rencana | Uang Keluar-Masuk | Lainnya** (route & key tidak berubah, target sentuh `>= 48dp`, menghormati `disableAnimations`).
- **Dokumentasi & Preview `v3.5.0`:** memperbarui seluruh 9 tangkapan layar (`01-beranda.png` s.d. `09-form-plan.png`) serta menambahkan preview Mode Gelap (`10-mode-gelap.png`) di `docs/screenshots/` dan galeri `README.md` (menampilkan Design System hijau Planora, Insight Pintar L1, dan Mode Gelap).

## [3.5.0] - 2026-11-30

- **Versi aplikasi:** `3.5.0+8`
- **Skema DB:** `7` (naik dari `6` → `7` — penambahan kolom `insights_enabled` dan `dismissed_insights_json` pada tabel `settings` dengan migrasi idempoten)

### Added
- **Regresi & Release Candidate v3.5 (PR 8):**
  - Pengujian integrasi lintas fitur (Portofolio → Plan → Setoran → Arus Kas → Insight Pintar → Mode Privasi) dan kompatibilitas impor cadangan JSON v3.3.0 ke skema DB `7` di `test/widgets/v35_regression_integration_test.dart`.
- **Insight Pintar L1 (PR 7 v3.5):**
  - Arsitektur 3 lapis murni lokal tanpa internet, tanpa dependensi baru, dan tanpa model AI: `lib/core/calc/insight_calc.dart` (7 jenis katalog + ambang kecukupan data + prioritas 3 kategori), `lib/core/insights/insight_templates.dart`, dan `lib/core/insights/insight_service.dart` (`TemplatePolisher`).
  - Aturan tampil terkunci: maksimal 3 kartu (1 *Perlu Perhatian*, 1 *Progres Baik*, 1 *Peluang*), data tidak cukup = area tidak tampil, penutupan kartu persisten per periode, menghormati Mode Privasi, dan membawa label tetap *"Otomatis dari data yang kamu catat — bukan nasihat keuangan."*
  - Integrasi di Beranda, ringkasan relevan di Arus Kas, serta saklar **Insight Pintar** (default aktif) di Pengaturan.
  - Pengujian unit, migrasi DB `6 → 7`, dan widget di `test/calc/insight_calc_test.dart`, `test/db/migration_v35_test.dart`, dan `test/widgets/v35_insight_pintar_test.dart`.
- **Redesign Pengaturan v3.5 (PR 6):**
  - Mengelompokkan ulang `SettingsScreen` ke 6 grup topik sesuai Master Plan Bab 6.5: **Profil Keuangan**, **Privasi**, **Pengingat**, **Cadangan**, **Tampilan** (termasuk pemilih tema `Sistem` / `Terang` / `Gelap` berbasis token PR 1), dan **Tentang**.
  - Menambahkan keterangan akibat dalam bahasa awam di setiap baris pengaturan, mempertahankan konfirmasi ganda reset & format ekspor/impor JSON utuh, serta menyiapkan slot struktur nonaktif untuk saklar Insight Pintar (PR 7).
  - Pengujian pengelompokan 6 topik & perubahan tema gelap di `test/widgets/v35_pengaturan_test.dart`.
- **Redesign Arus Kas v3.5 (PR 5):**
  - Menonjolkan **Sisa Kas Bulan Ini** (`Pemasukan aktual − Pengeluaran − Setoran ke portofolio`) di bagian atas kartu ringkasan memakai skala nominal PR 1.
  - Menyelaraskan status budget (`On Track` / `Hati-hati` / `Over Budget`), progress bar, grafik *Pengeluaran per Kategori* & *Pengeluaran 6 Bulan vs Budget* (`PlanoraMinimalChartCard`), serta `PlanoraEmptyState` dengan token terang/gelap PR 1 tanpa mengubah aturan anti-dobel atau rumus `CashFlowCalc`.
  - Pengujian ringkasan Sisa Kas & status budget mode gelap di `test/widgets/v35_arus_kas_test.dart`.
- **Redesign Plan v3.5 (PR 4):**
  - Menyelaraskan daftar Plan (`PlansScreen`) dan editor Plan (`PlanFormScreen`) dengan Design System PR 1 (`PlanoraTypography`, `PlanoraSemanticColors`, `PlanoraEmptyState`, `PlanoraErrorState`).
  - Memperjelas status **Draf** di tempat saat total porsi belum 100% beserta panduan cara menyelesaikannya dan tombol *Pas-kan ke 100%*, menegaskan mode *Rp Nominal* sebagai kalkulator bantu, serta menambahkan kartu **Pratinjau Pembagian Sebelum Simpan**.
  - Pengujian editor Plan & pratinjau di `test/widgets/v35_plan_test.dart`.
- **Redesign Portofolio v3.5 (PR 3):**
  - Menyelaraskan daftar Portofolio (`PortfoliosScreen`) dengan Design System PR 1 (progress bar konsisten, empty/error state berpanduan, estimasi utama berbasis rata-rata setoran 3 bulan + kalimat asumsi Bab 8 terbaca sekilas).
  - Menyatukan proyeksi di `PortfolioDetailScreen` menjadi **Satu Bahasa Proyeksi (Bab 8)**: menghapus baris estimasi berbasis return yang sebelumnya bertentangan dengan proyeksi laju 3 bulan, memberi label eksplisit *Simulasi* pada kalkulator return di sheet *Atur Target*, dan mengunci **Catat Setoran** sebagai satu-satunya primary action.
  - Pengujian daftar & detail Portofolio di `test/widgets/v35_portofolio_test.dart`.
- **Redesign Beranda v3.5 (PR 2):**
  - Menyusun ulang hierarki Beranda sesuai Master Plan Bab 6.1: Ringkasan Saldo & Mode Privasi → Status Bulan Ini → Quick Actions (maksimal 1 primary action *Catat Setoran*) → Kartu Arus Kas Ringkas → Komposisi Global Ringkas → Grafik Tren Saldo minimal.
  - Menerapkan **Satu Bahasa Proyeksi (Bab 8)**: menampilkan satu estimasi utama berbasis rata-rata setoran 3 bulan terakhir beserta kalimat asumsi transparan, tanpa kartu proyeksi kedua yang bertentangan dan tanpa perhitungan asumsi return di Beranda.
  - Membuang kartu dekoratif (*Catatan Hari Ini* dan metrik duplikat), serta menyiapkan slot placeholder Insight Pintar nonaktif (khusus branch, tidak tampil ke pengguna sampai PR 7).
  - Pengujian hierarki Beranda & satu bahasa proyeksi di `test/widgets/v35_beranda_test.dart`.
- **Design System v3.5 (PR 1):**
  - Token terpusat di `lib/core/theme/planora_tokens.dart` (`PlanoraSpacing`, `PlanoraRadius`, `PlanoraTypography`, dan `PlanoraSemanticColors` sebagai `ThemeExtension` terang → gelap berbasis palet hijau Planora `#0B4A34` yang terkunci).
  - Komponen reusable baru di `lib/widgets/planora_design_system.dart`: `PlanoraPrimaryButton`, `PlanoraSecondaryButton`, `PlanoraBottomSheetContainer`/`showPlanoraBottomSheet`, `PlanoraEmptyState`, `PlanoraErrorState`, `PlanoraMinimalChartCard`, dan `PlanoraProgressStatus`.
  - Pengujian token warna, tipografi, dan komponen terang/gelap di `test/widgets/v35_design_system_test.dart`.
- Fondasi proses engineering (v3.4):
  - `CHANGELOG.md` dengan rekonstruksi riwayat `v2.1.0`–`v3.3.0`, errata `v3.1.0`, dan catatan `v3.2.0`.
  - `CONTRIBUTING.md` yang mendokumentasikan strategi branching, Conventional Commits, dan alur rilis.
  - `.github/pull_request_template.md` dengan checklist Definisi Selesai PR.
  - `.github/workflows/ci.yml` untuk menjalankan `flutter analyze` dan `flutter test` otomatis di setiap Pull Request dan push ke `main`.
  - `.github/workflows/release.yml` untuk membangun APK rilis dan membuat **Draft GitHub Release** otomatis saat tag `v*` di-push (publikasi tetap dilakukan manual oleh pemilik).

## [3.3.0] - 2026-11-27

- **Versi aplikasi:** `3.3.0+7`
- **Skema DB:** `6` (naik dari `5` → `6`)

### Added
- **Modul Arus Kas (Pemasukan & Pengeluaran):**
  - Tabel baru `cash_flow_categories` (5 kategori pemasukan + 10 kategori pengeluaran bawaan) dan `cash_flow_transactions` (soft delete) dengan migrasi idempoten ke skema `6`.
  - Tab navigasi ke-5 **Arus Kas** (urutan tab: Beranda, Porto, Plan, Arus Kas, Pengaturan) beserta ringkasan Arus Kas di Beranda dan lembar catat transaksi cepat.
  - Aturan anti-dobel agar setoran portofolio tidak terhitung ganda sebagai pengeluaran harian.
  - Pengingat harian Arus Kas di Pengaturan.
  - Dukungan ekspor/impor JSON dan reset data untuk seluruh data Arus Kas.
- **Dokumentasi & preview:** pembaruan `README.md`, `PRIVACY.md`, penambahan `docs/ARCHITECTURE.md`, dan 9 tangkapan layar terbaru `v3.3.0`.

### Changed
- Mode Privasi diperluas untuk menyamarkan seluruh nominal di layar Arus Kas dan ringkasannya di Beranda.

## [3.2.0] - 2026-11-27

- **Versi aplikasi:** `3.2.0+6`
- **Skema DB:** `5` (tidak berubah dari `3.1.0`)

> **Catatan rilis:** Versi `v3.2.0` memiliki git tag tanpa halaman GitHub Release terpisah pada saat pembuatannya. Seluruh fitur `v3.2.0` sudah termasuk utuh di rilis `v3.3.0`.

### Added
- **Mode Privasi (`hideAmounts`):**
  - Kolom pengaturan `hide_amounts` untuk menyamarkan seluruh nominal rupiah menjadi `Rp ••••••` di layar aplikasi, label grafik, dan notifikasi pengingat bulanan.
  - Tombol ikon mata di Beranda dan saklar Mode Privasi di Pengaturan.
- **Komposisi Semua Porto (Global):**
  - Kalkulasi dan kartu ringkasan komposisi aktual lintas seluruh portofolio menurut jenis instrumen, beserta persentase pada chip instrumen di Beranda.

## [3.1.0] - 2026-11-26

- **Versi aplikasi:** `3.1.0+5`
- **Skema DB:** `5`

> **Errata:** Catatan rilis GitHub `v3.1.0` sebelumnya keliru menulis *"schema v7"*. Skema database yang sebenarnya pada `v3.1.0` adalah **5**. Catatan rilis GitHub lama dibiarkan apa adanya demi transparansi riwayat; acuan yang benar ada di `CHANGELOG.md` ini.

### Added
- **Saham berbasis lot:** dukungan pencatatan saham dalam satuan lot (`1 lot = 100 lembar`) dengan perhitungan harga rata-rata beli.
- **Plan berbasis persentase & nominal pasti:** alokasi Plan mendukung porsi persentase (`share_percent_x100`) maupun nominal rupiah pasti (`fixed_amount`) serta tombol nonaktifkan Plan.
- **Sinkronisasi Plan otomatis:** Plan aktif otomatis menyinkronkan target setoran bulanan ke tiap portofolio terkait.
- **Logo baru *Tangga Tujuan*** dan pengingat lokal bulanan (`POST_NOTIFICATIONS` dan `RECEIVE_BOOT_COMPLETED`, tetap tanpa izin `INTERNET`).

### Fixed
- Perbaikan UX input form Plan dan editor komponen agar angka tidak tertimpa saat mengetik dan nominal rupiah pasti tidak bergeser saat disimpan.
- Perbaikan kejelasan tampilan *Aktual vs Target*, kondisi saldo nol, dan donut *Tanpa Target*.

## [2.2.0] - 2026-11-25

- **Versi aplikasi:** `2.2.0+2`

### Added
- **Alokasi komponen berbasis persentase (mode ganda `%` & `Rp`):** atur porsi tiap instrumen secara manual lewat slider atau ketik angka langsung, lengkap dengan donut mini live dan tombol *Pas-kan ke 100%*.
- **Pembagian setoran otomatis:** saat mencatat setoran pada portofolio yang sudah memiliki porsi target komponen, nominal otomatis terbagi sesuai persentase target.
- Grafik progres yang lebih lengkap dan Beranda yang lebih dinamis.

### Fixed
- Arahkan navigasi riwayat setoran ke `/history` dan tambahkan fallback route `/` ke `/home`.
- Hapus chip preset alokasi komponen agar input penuh manual dan perbaiki sinkronisasi slider.

## [2.1.0] - 2026-11-25

- **Versi aplikasi:** `2.1.0+1`

### Added
- Rilis perdana **Planora** (local-first, tanpa izin `INTERNET`): manajemen portofolio tujuan keuangan, instrumen & pencatatan setoran, Plan bulanan, kalkulasi progres, serta ekspor/impor cadangan JSON lokal.

### Changed
- Penyelarasan istilah antarmuka dari *"plafon"* menjadi *"batas nabung"* serta penyempurnaan panduan unduh APK di `README.md`.

[Unreleased]: https://github.com/Dzakiamriz22/Planora/compare/v3.5.0...HEAD
[3.5.0]: https://github.com/Dzakiamriz22/Planora/compare/v3.3.0...v3.5.0
[3.3.0]: https://github.com/Dzakiamriz22/Planora/compare/v3.2.0...v3.3.0
[3.2.0]: https://github.com/Dzakiamriz22/Planora/compare/v3.1.0...v3.2.0
[3.1.0]: https://github.com/Dzakiamriz22/Planora/compare/v2.2.0...v3.1.0
[2.2.0]: https://github.com/Dzakiamriz22/Planora/compare/v2.1.0...v2.2.0
[2.1.0]: https://github.com/Dzakiamriz22/Planora/releases/tag/v2.1.0
