# RipeCheck — Smart Fruit AI Scanner

**RipeCheck** adalah aplikasi mobile berbasis Flutter untuk mendeteksi jenis buah dan tingkat kematangannya secara otomatis melalui kamera atau galeri menggunakan AI (*Roboflow Serverless API*) serta menyimpan riwayat pemindaian per akun pengguna menggunakan *Firebase Authentication* dan *Cloud Firestore*.

---

## ✨ Daftar Fitur

- **Deteksi Buah & Kematangan Otomatis:** Mengenali jenis buah secara otomatis (`fruit-a0qoy/7`) lalu mengklasifikasikan tingkat kematangannya untuk **Mangga**, **Pisang**, dan **Apel** (*Mentah*, *Setengah Matang*, *Matang*, *Terlalu Matang*, *Busuk*).
- **Pindai Kamera & Galeri:** Mendukung pengambilan foto langsung dari kamera maupun pemilihan gambar dari galeri.
- **Saran Penyajian, Penyimpanan & Masa Simpan:** Memberikan rekomendasi tindakan, cara penyimpanan, dan perkiraan masa simpan yang disesuaikan dengan jenis buah dan tingkat kematangannya.
- **Autentikasi Pengguna:** Fitur daftar akun dan masuk menggunakan **Firebase Authentication** (Email & Password).
- **Riwayat Pemindaian Per Akun:** Menyimpan hasil pemindaian beserta thumbnail foto (terkompresi Base64) ke **Cloud Firestore** secara terisolasi per pengguna.
- **Panduan Buah:** Katalog informasi karakteristik kematangan buah.

---

## 🛠️ Teknologi yang Digunakan

- **Framework & Bahasa:** Flutter & Dart
- **AI / Machine Learning:** Roboflow Serverless Hosted API (`fruit-a0qoy/7`, `mango-classification-iwurb/4`, `banana-banana-svcdo/1`, `apple-type/1`)
- **Backend & Database:** Firebase Authentication & Cloud Firestore
- **Package Utama:** `http`, `image_picker`, `image`, `shared_preferences`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_fonts`

---

## 📌 Versi Flutter & Dart

- **Flutter:** `3.47.6` (Channel stable)
- **Dart SDK:** `^3.13.5`

---

## 🚀 Cara Instalasi & Menjalankan

1. **Clone repository:**
   ```bash
   git clone https://github.com/suryoh764-lgtm/RipeCheck.git
   cd RipeCheck
   ```

2. **Install dependensi Flutter:**
   ```bash
   flutter pub get
   ```

3. **Konfigurasi Firebase:**
   - Pastikan file `android/app/google-services.json` sudah tersedia untuk Android (atau `GoogleService-Info.plist` untuk iOS).
   - Aktifkan **Authentication (Email/Password)** dan **Cloud Firestore** di Firebase Console.

4. **Jalankan aplikasi:**
   ```bash
   flutter run
   ```

---

## 🧪 Akun Uji (Demo)

Anda dapat menggunakan akun demo berikut untuk langsung masuk dan mencoba fitur riwayat (atau mendaftar akun baru langsung dari aplikasi):

- **Email:** `suryoh764@gmail.com`
- **Password:** `123456` *(atau sesuai kata sandi yang didaftarkan di Firebase Authentication)*
