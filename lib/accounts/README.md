# Modul Login/Register dan Profil & Settings

PIC: Noe Andrew JM. Silalahi

Aplikasi dibuka di halaman Login (`auth_gate.dart`) dengan tampilan yang sama seperti halaman masuk web: latar, logo, tagline, font Plus Jakarta Sans, dan tombol hijau. Google tersedia sebagai pilihan di Login dan Register. Login dengan username/password langsung masuk ke halaman utama (revisi dosen). Akun baru, yaitu setelah register atau saat pertama kali masuk dengan Google, mengisi **Lengkapi Profil** dulu (`screens/complete_profile_page.dart`), sama seperti `complete_profile.html` di web: username, lokasi dari dropdown BogorTech, dan kategori barang pilihan, lalu **Simpan & Lanjutkan** atau **Lewati Dulu**. Halaman utama memakai navbar bawah bersama (`lib/shared/repair_navbar.dart` dan `lib/shared/main_shell.dart`) dengan tab Home, Cart, Posts, dan Settings, sama seperti navbar mobile web. Tab **Settings** membuka Profil & Settings (`accounts_module.dart`); tab lainnya masih berisi placeholder sampai modul lain memasang halamannya. Flutter mengirim formulir ke aplikasi `accounts` di proyek Django Re&Pair. Django menyimpan akun dan profil di database yang juga dipakai situs web.

## Terminal 1 — Django

Buka PowerShell di folder proyek **web** (`re&pair`, yang berisi `manage.py`). API ada di `accounts/api_views.py`, `accounts/api_serializers.py`, dan `accounts/api_urls.py`, dibangun dengan Django REST Framework.

```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe manage.py migrate
.\.venv\Scripts\python.exe manage.py runserver 0.0.0.0:8000
```

Dropdown lokasi memakai API BogorTech lewat Django, jadi `.env` perlu `BOGORTECH_API_KEY`. Jika Python di Windows gagal memeriksa sertifikat BogorTech (`CERTIFICATE_VERIFY_FAILED`, terlihat sebagai "Daftar kota sementara tidak tersedia"), jalankan `python manage.py export_bogortech_ca` lalu isi `BOGORTECH_CA_BUNDLE` di `.env` dengan path yang dicetaknya.

`0.0.0.0` diperlukan agar Android Emulator dapat menjangkau server melalui `10.0.2.2`. API login/register tidak bergantung pada `GOOGLE_ONLY_AUTH`, jadi akun Google yang sudah membuat username dan password RePair juga bisa login dari aplikasi. Untuk memeriksa API dari laptop, buka `http://localhost:8000/api/accounts/csrf/`. Respons JSON memuat field `csrfToken`.

## Terminal 2 — Flutter

Buka terminal di folder **mobile** yang berisi `pubspec.yaml`. Untuk mencoba dengan Chrome di laptop:

```powershell
flutter pub get
flutter run -d chrome --web-hostname=localhost --web-port=7357
```

Gunakan `http://localhost:7357` untuk Flutter Web agar origin sesuai dengan konfigurasi pengembangan Django dan cookie dikirim ke `http://localhost:8000`. Jika memakai Edge pada Windows, ganti `-d chrome` dengan `-d edge`.

Untuk Android Emulator, nyalakan emulator, jalankan `flutter devices`, lalu `flutter run -d ID_EMULATOR` dengan ID yang ditampilkan. Flutter memakai `http://10.0.2.2:8000` untuk menjangkau Django di laptop. Untuk backend lain, tentukan alamatnya dengan `--dart-define=API_BASE_URL=https://alamat-backend`.

## Mencoba alur akun

1. Di halaman Login, tekan **Belum punya akun? Register**, lalu isi username, email, dan password. Aplikasi membuka **Lengkapi Profil**: ubah username bila perlu, pilih lokasi dari dropdown (atau ketik sendiri), pilih kategori, lalu tekan **Simpan & Lanjutkan**. Akun situs yang memakai username dan password juga bisa langsung login.
2. Buka tab **Settings** di navbar bawah, lengkapi nama, domisili, dan kontak media sosial, lalu tekan **Simpan Profil**.
3. Buka **Edit Profil**, ubah domisili, lalu simpan.
4. Tekan **Logout**. Aplikasi kembali ke halaman Login. Masuk kembali dengan akun yang sama dan periksa domisili. Untuk membandingkan hasilnya, login ke situs Django dengan akun tersebut.

## Endpoint

Semua endpoint berada di bawah `/api/accounts/`.

| Metode | Path | CRUD | Fungsi |
| --- | --- | --- | --- |
| GET | `csrf/` | - | Mengambil token CSRF untuk permintaan POST/PUT/PATCH. |
| POST | `google/` | Create | Memverifikasi `id_token` Google (Android) atau menukar `code` dari popup Google (web) lalu membuat sesi. Akun Google baru mendapat username dari email; email milik akun username/password ditolak (409). |
| POST | `register/` | Create | Membuat akun dengan `username`, `email`, dan `password`, lalu langsung membuat sesi; mengembalikan `csrfToken` baru dan `profile`. |
| POST | `login/` | Create | Membuat sesi dengan `username` (atau email) dan `password`; mengembalikan `csrfToken` baru dan `profile`. |
| GET | `profile/` | Read | Membaca profil pengguna yang sedang login, termasuk `domicile_code` dan `preferred_categories`. `401` berarti belum login. |
| GET | `regions/?q=` | Read | Mencari kota/kabupaten BogorTech untuk dropdown lokasi; `q` kosong memberi daftar awal. |
| POST | `profile/complete/` | Update | Lengkapi Profil: menyimpan `username`, `domicile`, `domicile_code`, dan `preferred_categories` dengan aturan form web, lalu menandai profil selesai. |
| POST | `profile/skip/` | Update | Lewati Dulu: menandai profil selesai tanpa menyimpan isian. |
| PUT/PATCH | `profile/` | Update | Menyimpan `full_name`, `domicile`, dan `social_contact` (Lengkapi Profil dan Settings). |
| POST | `logout/` | Delete | Menghapus sesi Django. |

Contoh `profile`:

```json
{"username": "noe", "email": "noe@example.com", "full_name": "Noe Andrew",
 "domicile": "Depok", "social_contact": "@noe", "is_complete": true}
```

Klien memakai cookie sesi Django dan mengirim token melalui header `X-CSRFToken`. Di Android/iOS, `AccountApiService` menyimpan cookie sendiri; di Flutter Web, browser yang menyimpannya (CORS untuk `http://localhost:7357` sudah diizinkan saat `DEBUG`). Modul lain dapat memakai `AccountApiService.sessionCookies` sebagai `cookieProvider` agar request mereka ikut terautentikasi. Kode HTTP ada di `services/account_api_service.dart`. Alur Login/Register ada di `auth_gate.dart`; Lengkapi Profil dan Settings ada di `accounts_module.dart`; tampilan formulir ada di `screens/`.

## Syarat & Ketentuan dan Kebijakan Privasi

Teks persetujuan di Login dan Register membuka halaman S&K di app (`screens/legal_page.dart`). Isinya diambil dari `GET /api/legal/terms/` dan `GET /api/legal/privacy/` di Django, yang merender template yang sama dengan halaman `/terms/` dan `/privacy/` web (`core/templates/core/partials/`), jadi teks di web dan app selalu sama.

## Login Google

Semua platform memakai tombol hijau RePair yang sama. Android mengirim ID token dari pemilih akun; di Chrome tombol membuka popup Google yang memberi kode, lalu Django menukarnya dengan `GOOGLE_CLIENT_SECRET`. Django memverifikasi hasilnya dengan `GOOGLE_CLIENT_ID` (client OAuth **Web** yang sama dengan situs). Client ID itu juga dipakai app (`services/google_sign_in_client.dart`); ganti dengan `--dart-define=GOOGLE_CLIENT_ID=...` bila perlu. Di Google Cloud Console:

1. Pada client **Web application** yang sudah dipakai situs, tambahkan `http://localhost:7357` di *Authorized JavaScript origins* (untuk Chrome).
2. Buat client baru bertipe **Android** dengan package `com.example.repair_mobile` dan SHA-1 debug keystore.
3. Jika OAuth consent screen masih *Testing*, tambahkan akun Google penguji di *Test users*.

Alamat server: build debug memakai `http://localhost:8000` (atau `http://10.0.2.2:8000` di Android), build release memakai `https://noe-andrew-repair.pws.cs.ui.ac.id`. Ganti dengan `--dart-define=API_BASE_URL=...`.

## Verifikasi Flutter

```sh
flutter analyze
flutter test
```
