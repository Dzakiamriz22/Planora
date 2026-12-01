<div align="center">
  <img src="assets/logo/planora_logo.svg" alt="Logo Planora" width="104" height="104" />
  <h1>Planora</h1>
  <p><strong>Aplikasi Android untuk merencanakan banyak tujuan keuangan, memantau komposisi aset, dan mencatat arus kas harian dalam satu tempat — rapi, praktis, dan 100% offline.</strong></p>

  <p>
    <a href="https://github.com/Dzakiamriz22/Planora/releases/latest">
      <img src="https://img.shields.io/badge/Unduh_APK-v3.6.2-0B4A34?style=for-the-badge&logo=android&logoColor=white" alt="Unduh APK Planora v3.6.2" />
    </a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/Versi-3.6.2-0B4A34?style=flat-square" alt="Versi 3.6.2" />
    <img src="https://img.shields.io/badge/Android-Offline-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Android Offline" />
    <img src="https://img.shields.io/badge/Flutter-3.50+-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Skema_DB-v7-43524A?style=flat-square" alt="Skema DB v7" />
    <img src="https://img.shields.io/badge/Lisensi-MIT-43524A?style=flat-square" alt="Lisensi MIT" />
  </p>
</div>

---

## Tentang Planora

Menyiapkan dana darurat, DP rumah, kendaraan, dan tabungan jangka panjang sekaligus mengatur arus kas bulanan sering membingungkan jika dicatat terpisah. Total setoran bisa tanpa sadar melewati kemampuan bulanan, komposisi aset tidak terlihat menyeluruh, dan sisa kas bulanan sulit dipantau.

**Planora** menyatukan perencanaan portofolio, pembagian setoran bulanan (**Plan**), dan catatan **Arus Kas** (pemasukan & pengeluaran) di satu aplikasi. Semua perhitungan berjalan otomatis dan seluruh data tersimpan lokal di HP tanpa akun maupun izin internet.

### Fitur Utama

- **Navigasi 4 Tab + Tombol `+` Tengah & Catat Cepat ≤ 5 Detik** — Menu bawah ringkas (**Beranda | Tabungan | `[+]` | Transaksi | Profil**). Menekan `+` dari layar mana pun langsung membuka lembar **Catat Cepat 3-tab** (*Belanja | Masuk | Nabung*) dengan 4 chip 1-ketuk (*Bensin 50 rb*, *Makan 25 rb*, *Kopi 18 rb*, *Parkir 5 rb*) + tombol **Batalkan** (Undo), serta deteksi kategori otomatis lokal dari catatan.
- **Setor Multi-Kantong & 1 Kantong Sekaligus** — Setor ke semua **Kantong Tabungan** lewat input *Total yang mau disetor* + preset cepat (*Sisa target*, *Penuh 1 bln*, *Rp 1 jt*) di mana nominal tiap kantong tetap bebas diedit per baris, atau setor cepat ke 1 kantong tertentu dari halaman detailnya. Kantong khusus saham otomatis diarahkan ke form **Beli Saham (lot)** tanpa input nominal rupiah.
- **Batas Tabungan Bulanan & Atur Jatah Nabung (Bagi Gaji)** — Bagi dana tabungan bulanan lewat mode **% Persen** (slider, donut live, preset cepat, tombol *Pas-kan ke 100%*) atau **Rp Nominal** yang tersimpan tepat, lengkap dengan hitungan langsung **`Gaji − Nabung = Sisa buat kebutuhan harian`**.
- **Uangmu Tersimpan di Mana (Komposisi Instrumen Per Kantong & Global)** — Atur porsi instrumen (RDPU, Obligasi, Campuran, RD Saham, Emas, Kas, Deposito, atau custom) per kantong, lalu pantau sebaran seluruh aset di bagian atas tab **Tabungan**.
- **Saham Langsung Berbasis Lot (`1 lot = 100 lembar`) + Penjaga Salah Ketik** — Catat beli/jual saham berdasarkan kode saham, jumlah lot, dan harga per lembar langsung dari tombol utama detail kantong saham maupun tab **Nabung** Catat Cepat, lengkap dengan perhitungan harga beli rata-rata (average cost), total modal, serta **Penjaga Salah Ketik** yang menahan simpan jika harga menyimpang `≥ 50%` dari rata-rata beli.
- **Transaksi Harian & Filter 1-Ketuk** — Pantau **Boleh dipakai bulan ini** (`Masuk − Belanja − Nabung`), status budget (*Masih aman* / *Mulai hati-hati* / *Melewati batas*), donut kategori, grafik 6 bulan vs budget, serta filter 1-ketuk (**Semua | Belanja | Uang Masuk**).
- **Insight Pintar (Aturan & Statistik Lokal)** — Menampilkan maksimal 1 kartu ringkasan prioritas di Beranda (`Perlu Perhatian > Peluang > Progres Baik`) dan ringkasan relevan di Transaksi berdasarkan data yang kamu catat sendiri — 100% lokal tanpa internet, menghormati Mode Privasi, dan bisa dimatikan kapan saja di Profil.
- **Mode Privasi (Sembunyikan Saldo)** — Ketuk tombol pil *Sembunyikan* di Kartu Total Beranda atau saklar di Profil untuk menyamarkan seluruh angka rupiah (`Rp ••••••`) di layar, grafik, hingga isi notifikasi — sementara persentase, progress bar, dan status tetap terbaca.
- **Pengingat Lokal Offline & Cadangan Data Mandiri (JSON)** — Pengingat setoran bulanan, pengingat catat harian, notifikasi milestone (`25/50/75/100%`), serta ekspor/pulihkan seluruh data lewat file JSON lokal lintas versi.

---

## Preview Aplikasi

### Layar Utama

| Beranda | Tabungan | Bagi Gaji | Transaksi | Profil |
| :---: | :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/01-beranda.png" alt="Beranda Planora" width="170" /> | <img src="docs/screenshots/03-portofolio.png" alt="Tabungan Planora" width="170" /> | <img src="docs/screenshots/04-plan.png" alt="Bagi Gaji Planora" width="170" /> | <img src="docs/screenshots/05-arus-kas.png" alt="Transaksi Planora" width="170" /> | <img src="docs/screenshots/06-pengaturan.png" alt="Profil Planora" width="170" /> |

### Mode Privasi, Mode Gelap, Detail Tujuan & Formulir

| Mode Privasi (Beranda) | Mode Gelap (Beranda) | Detail Porto & Saham Lot | Form Portofolio | Form Plan |
| :---: | :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/02-beranda-privasi.png" alt="Beranda Mode Privasi" width="170" /> | <img src="docs/screenshots/10-mode-gelap.png" alt="Beranda Mode Gelap" width="170" /> | <img src="docs/screenshots/07-detail-porto.png" alt="Detail Porto dan Saham Lot" width="170" /> | <img src="docs/screenshots/08-form-porto.png" alt="Form Portofolio" width="170" /> | <img src="docs/screenshots/09-form-plan.png" alt="Form Plan" width="170" /> |

<sub>*Angka, transaksi, dan kode saham pada gambar di atas hanya contoh ilustrasi. Instalasi baru selalu dimulai dari keadaan kosong (`Rp 0`).*</sub>

---

## Unduh & Pasang di Android

1. **Unduh APK terbaru:** [Planora-v3.6.2.apk](https://github.com/Dzakiamriz22/Planora/releases/download/v3.6.2/Planora-v3.6.2.apk) *(atau pilih rilis di halaman [Releases](https://github.com/Dzakiamriz22/Planora/releases/latest))*.
2. Buka file `.apk` di HP Android kamu lalu pilih **Instal / Update** *(data dari versi lama otomatis termigrasi aman)*.
3. Jika diminta izin *Instal aplikasi dari sumber tidak dikenal*, izinkan untuk melanjutkan pemasangan.

---

## Teknologi & Dokumentasi

- **Flutter & Dart** — Antarmuka adaptif mode terang/gelap, logo monogram **Tangga Tujuan**, dan font lokal **Plus Jakarta Sans** (+ `JetBrains Mono`) agar tetap tajam saat offline.
- **Drift (SQLite, skema v7)** — 11 tabel lokal dengan migrasi bertahap yang teruji dan terverifikasi.
- **Riverpod** — State management reaktif untuk sinkronisasi langsung antar layar.
- **fl_chart** — Donut sebaran aset, bar perbandingan Aktual vs Target, donut kategori belanja, dan grafik pengeluaran 6 bulan vs budget.
- **flutter_local_notifications** — Pengingat lokal di perangkat dengan izin minimal (`POST_NOTIFICATIONS` & `RECEIVE_BOOT_COMPLETED`).
- **go_router** — Navigasi 4 tab utama (`StatefulShellRoute.indexedStack`) + tombol `+` Catat Cepat dan rute detail/formulir.

Dokumentasi tambahan:
- [Arsitektur & Skema Database](docs/ARCHITECTURE.md)
- [Kebijakan Privasi](PRIVACY.md)

---

## Menjalankan dari Kode Sumber

Pastikan **Flutter SDK (3.50+)**, **Java JDK 17**, dan **Android SDK** sudah terpasang.

```bash
git clone https://github.com/Dzakiamriz22/Planora.git
cd Planora
flutter pub get
flutter analyze
flutter test
flutter run
```

---

## Privasi & Batasan

- **100% offline & lokal:** Tanpa server, tanpa akun, tanpa iklan/pelacak, **tanpa izin internet**, tanpa izin penyimpanan, dan tidak terhubung ke rekening bank atau sekuritas mana pun.
- **Bukan penasihat keuangan:** Estimasi waktu tercapai, proyeksi, dan simulasi cicilan bersifat ilustratif berdasarkan angka yang kamu masukkan sendiri.

---

## Lisensi

Dirilis di bawah lisensi [MIT](LICENSE).
