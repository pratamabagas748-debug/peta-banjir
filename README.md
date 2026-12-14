# PetaBanjir — Pemetaan Banjir Berbasis Laporan Warga

Aplikasi mobile Flutter (Android & iOS) untuk memetakan titik banjir secara *real-time* berbasis laporan warga, menggunakan peta OpenStreetMap (`flutter_map`), state management `flutter_riverpod`, navigasi `go_router`, serta backend Firebase (Auth, Cloud Firestore, Firebase Storage) dengan abstraksi *repository* yang siap diganti ke Supabase.

---

## Fitur Utama

- **Peta Banjir Real-time**:
  - Menampilkan posisi pengguna (`geolocator`) dan marker titik banjir dari Cloud Firestore secara *stream*.
  - Warna marker berdasarkan tingkat keparahan:
    - **Ringan** (`< 30 cm`, Kuning)
    - **Sedang** (`30–70 cm`, Oranye)
    - **Berat** (`> 70 cm`, Merah)
    - **Surut / Selesai** (Hijau)
  - *Marker clustering* otomatis saat peta di-zoom out (`flutter_map_marker_cluster`).
  - Layer **Heatmap** area rawan banjir, **Pencarian Alamat/Wilayah** (OpenStreetMap Nominatim, tanpa API key), dan info **Curah Hujan Terkini** (Open-Meteo, tanpa API key).
  - Filter berdasarkan tingkat keparahan, rentang waktu (`6 Jam`, `24 Jam`, `7 Hari`), dan status surut, serta tombol **Salin Info** banjir siap bagikan.
- **Lapor Banjir**:
  - Lokasi otomatis dari GPS dan dapat digeser manual di peta.
  - Pilihan ketinggian air via slider maupun preset cepat kondisi darurat (*Mata kaki*, *Lutut*, *Pinggang*, *Dada*).
  - Unggah 1–3 foto (kamera/galeri) dengan kompresi otomatis (`flutter_image_compress`).
  - Kedaluwarsa otomatis setelah **24 jam** tanpa konfirmasi terbaru.
- **Konfirmasi & Verifikasi Warga**:
  - Tombol **Masih banjir** (memperpanjang masa aktif laporan) atau **Sudah surut** (otomatis menandai surut jika `recedeCount >= 3` dan `recedeCount > confirmCount`).
  - Dibatasi **1 konfirmasi per pengguna per laporan** melalui transaksi Firestore dan Security Rules (`flood_reports/{id}/confirmations/{userId}`).
- **Notifikasi Push (FCM) Berbasis Area**: Pengaturan langganan notifikasi banjir berat (`flood_alerts_<geohash4>`) beserta contoh Cloud Function di `functions/index.js`.
- **Daftar Laporan, Riwayat Saya, & Pengaturan**:
  - Daftar laporan dengan pencarian kata kunci, ringkasan status aktif/berat, urutan *Terbaru* / *Terdekat*, *pull-to-refresh*, *loading skeleton*, dan cache offline laporan terakhir.
  - Riwayat Saya untuk mengedit tinggi air/deskripsi, menandai laporan sudah surut, atau menghapus laporan milik sendiri.
  - Tema Terang / Gelap / Sistem serta penautan akun anonim ke email.

---

## Cara Setup Firebase

> **Catatan Mode Demo:** Jika Anda baru meng-clone repositori ini tanpa proyek Firebase, salin `lib/firebase_options.example.dart` menjadi `lib/firebase_options.dart`:
> ```bash
> cp lib/firebase_options.example.dart lib/firebase_options.dart
> ```
> Aplikasi otomatis mendeteksi `apiKey` kosong pada `lib/firebase_options.dart` dan berjalan dalam **Mode Demo Lokal** (dapat juga dipaksa dengan `--dart-define=USE_MOCK=true`).

1. Buat proyek baru di [Firebase Console](https://console.firebase.google.com/).
2. Aktifkan layanan berikut **(100% gratis pada paket Spark)**:
   - **Authentication** → *Sign-in method*: aktifkan **Anonymous** dan **Email/Password**.
   - **Cloud Firestore** → buat database (pilih region terdekat, mis. `asia-southeast2` Jakarta).
   - *(Opsional)* **Firebase Storage** hanya diperlukan jika Anda menjalankan aplikasi dengan `--dart-define=USE_FIREBASE_STORAGE=true`. Secara default, foto dikompresi otomatis dan disimpan aman di dokumen Firestore sehingga tetap **100% gratis tanpa kartu kredit**.
3. Pasang **FlutterFire CLI** dan generate konfigurasi tanpa meng-hardcode key secara manual:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Perintah ini otomatis menghasilkan `lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleServiceInfo.plist`, serta menautkan plugin Google Services. Aplikasi otomatis berpindah ke Firebase begitu `firebase_options.dart` terisi.
4. Deploy **Firestore Rules** dan **Composite Index** dari root proyek:
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes
   ```
   File aturan tersedia di `firestore.rules` dan `firestore.indexes.json` (`storage.rules` juga tersedia bila suatu saat mengaktifkan Firebase Storage).
5. *(Opsional)* Deploy **Cloud Function Notifikasi Banjir Berat (FCM)** di folder `functions/` (memerlukan paket Firebase Blaze):
   ```bash
   cd functions && npm install && cd ..
   firebase deploy --only functions
   ```

### Opsi Migrasi ke Supabase

Seluruh kontrak backend berada di layer `domain/`:
- `lib/features/auth/domain/auth_repository.dart`
- `lib/features/map/domain/flood_report_repository.dart` (`FloodReportRepository` & `MediaStorageRepository`)

Untuk berpindah ke Supabase, cukup buat implementasi baru pada layer `data/` (mis. `SupabaseFloodReportRepository`) dan ganti binding provider pada `lib/features/map/data/map_repository_providers.dart` dan `lib/features/auth/presentation/auth_providers.dart`.

---

## Konfigurasi Izin Android & iOS

Izin sudah dikonfigurasi di proyek ini:

- **Android** (`android/app/src/main/AndroidManifest.xml`):
  - `android.permission.INTERNET`
  - `android.permission.ACCESS_FINE_LOCATION`
  - `android.permission.ACCESS_COARSE_LOCATION`
  - `android.permission.CAMERA`
  - `android.permission.POST_NOTIFICATIONS`
- **iOS** (`ios/Runner/Info.plist`):
  - `NSLocationWhenInUseUsageDescription`
  - `NSCameraUsageDescription`
  - `NSPhotoLibraryUsageDescription`

---

## Cara Menjalankan & Build APK

1. Instal dependensi:
   ```bash
   flutter pub get
   ```
2. Jalankan analisis statis dan seluruh pengujian:
   ```bash
   flutter analyze
   flutter test
   ```
3. Jalankan di emulator/perangkat (Mode Demo tanpa Firebase):
   ```bash
   flutter run --dart-define=USE_MOCK=true
   ```
4. Jalankan terhubung ke Firebase (setelah `flutterfire configure`):
   ```bash
   flutter run
   ```
5. Build APK rilis Android:
   ```bash
   flutter build apk --release
   ```
   Output APK berada di `build/app/outputs/flutter-apk/app-release.apk`.
